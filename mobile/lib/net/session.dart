import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'config.dart';

typedef Json = Map<String, dynamic>;

class SessionError implements Exception {
  SessionError(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => message;
}

/// Central Socket.IO session for rooms + gameplay.
class GameSession extends ChangeNotifier with WidgetsBindingObserver {
  GameSession({String? serverUrl}) : serverUrl = serverUrl ?? kServerUrl;

  final String serverUrl;
  io.Socket? _socket;

  bool connected = false;
  String? connectionError;
  String? playerId;
  String? resumeToken;
  Json? room;
  Json? gameState;
  Json? result;
  bool actionPending = false;
  String? lastReject;
  double? lastServerMs;
  double? lastRttMs;
  String? statusBanner;

  final List<void Function()> _disposers = [];
  bool _observingLifecycle = false;

  bool get isHost =>
      room != null && playerId != null && room!['hostId'] == playerId;

  bool get canStart {
    if (!isHost || room == null) return false;
    if (room!['status'] != 'lobby') return false;
    final players = room!['players'];
    if (players is! List) return false;
    return players.length >= 2;
  }

  bool get canRematch =>
      isHost && room != null && room!['status'] == 'finished';

  void attachLifecycle() {
    if (_observingLifecycle) return;
    WidgetsBinding.instance.addObserver(this);
    _observingLifecycle = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!connected) {
        unawaited(connect());
      } else if (resumeToken != null) {
        unawaited(_resumeSilent());
      }
    }
  }

  Future<void> connect() async {
    await disconnect(notify: false);
    connectionError = null;
    attachLifecycle();

    final socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(8)
          .setTimeout(8000)
          .build(),
    );
    _socket = socket;

    void onConnect(_) {
      connected = true;
      connectionError = null;
      statusBanner = null;
      notifyListeners();
      if (resumeToken != null) {
        unawaited(_resumeSilent());
      }
    }

    void onDisconnect(_) {
      connected = false;
      statusBanner = 'Connection lost';
      notifyListeners();
    }

    void onError(dynamic e) {
      connectionError = friendlyConnectError(serverUrl, e);
      connected = false;
      statusBanner = 'Server unreachable';
      notifyListeners();
    }

    // Surface a clear timeout if the socket never connects.
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (!identical(_socket, socket) || connected) return;
      connectionError ??=
          'Timed out reaching $serverUrl — start the server and check Wi‑Fi.';
      notifyListeners();
    });

    void onRoom(dynamic data) {
      room = _asJson(data);
      notifyListeners();
    }

    void onGame(dynamic data) {
      final next = _asJson(data);
      _updateBannerFromState(gameState, next);
      gameState = next;
      // A fresh authoritative state supersedes a prior result (e.g. rematch).
      if (next['status'] == 'playing') {
        result = null;
        if (room != null) room = {...room!, 'status': 'playing'};
      }
      notifyListeners();
    }

    void onResult(dynamic data) {
      result = _asJson(data);
      if (room != null) {
        room = {...room!, 'status': 'finished'};
      }
      final type = result?['type'];
      statusBanner = type == 'abandoned' ? 'Match abandoned' : 'Match finished';
      notifyListeners();
    }

    void onConn(dynamic data) {
      final json = _asJson(data);
      if (json['pausedFor'] != null) {
        statusBanner = 'Paused — waiting for reconnect';
      }
      notifyListeners();
    }

    socket.on('connect', onConnect);
    socket.on('disconnect', onDisconnect);
    socket.on('connect_error', onError);
    socket.on('room:update', onRoom);
    socket.on('game:state', onGame);
    socket.on('game:result', onResult);
    socket.on('conn:status', onConn);

    _disposers.addAll([
      () => socket.off('connect', onConnect),
      () => socket.off('disconnect', onDisconnect),
      () => socket.off('connect_error', onError),
      () => socket.off('room:update', onRoom),
      () => socket.off('game:state', onGame),
      () => socket.off('game:result', onResult),
      () => socket.off('conn:status', onConn),
    ]);

    socket.connect();
  }

  Future<void> disconnect({bool notify = true}) async {
    for (final d in _disposers) {
      d();
    }
    _disposers.clear();
    _socket?.dispose();
    _socket = null;
    connected = false;
    if (notify) notifyListeners();
  }

  Future<Json> createRoom({
    required String name,
    required int maxPlayers,
  }) async {
    final res = await _emit('room:create', {
      'name': name,
      'maxPlayers': maxPlayers,
    });
    playerId = res['playerId'] as String?;
    resumeToken = res['resumeToken'] as String?;
    room = _asJson(res['room']);
    gameState = null;
    result = null;
    statusBanner = null;
    notifyListeners();
    return res;
  }

  Future<Json> joinRoom({required String code, required String name}) async {
    final res = await _emit('room:join', {'code': code, 'name': name});
    playerId = res['playerId'] as String?;
    resumeToken = res['resumeToken'] as String?;
    room = _asJson(res['room']);
    gameState = null;
    result = null;
    statusBanner = null;
    notifyListeners();
    return res;
  }

  Future<void> leaveRoom() async {
    try {
      await _emit('room:leave', {});
    } catch (_) {}
    room = null;
    gameState = null;
    result = null;
    playerId = null;
    resumeToken = null;
    statusBanner = null;
    notifyListeners();
  }

  Future<void> startGame() async {
    result = null;
    await _emit('room:start', {});
  }

  Future<void> rematch() async {
    result = null;
    gameState = null;
    statusBanner = null;
    await _emit('room:rematch', {});
  }

  Future<Json> sendAction(Json action, {required int expectedVersion}) async {
    if (actionPending) {
      throw SessionError('busy', 'Action already in progress');
    }
    actionPending = true;
    lastReject = null;
    notifyListeners();
    final actionId =
        '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 20)}';
    final payload = <String, dynamic>{
      'actionId': actionId,
      'action': action,
      'expectedVersion': expectedVersion,
    };
    final t0 = DateTime.now();
    try {
      final res = await _emit('game:action', payload);
      lastRttMs = DateTime.now().difference(t0).inMicroseconds / 1000.0;
      final serverMs = res['serverMs'];
      if (serverMs is num) lastServerMs = serverMs.toDouble();
      return res;
    } on SessionError catch (e) {
      lastReject = e.message;
      if (e.code == 'stale_state') {
        statusBanner = 'State updated — try again';
      }
      rethrow;
    } finally {
      actionPending = false;
      notifyListeners();
    }
  }

  Future<void> _resumeSilent() async {
    if (resumeToken == null) return;
    statusBanner = 'Reconnecting…';
    notifyListeners();
    try {
      final res = await _emit('session:resume', {'resumeToken': resumeToken});
      playerId = res['playerId'] as String?;
      resumeToken = res['resumeToken'] as String? ?? resumeToken;
      room = _asJson(res['room']);
      if (res['game'] is Map) {
        gameState = _asJson(res['game']);
      }
      if (res['result'] is Map) {
        result = _asJson(res['result']);
      }
      statusBanner = null;
      notifyListeners();
    } catch (_) {
      statusBanner = 'Resume failed';
      notifyListeners();
    }
  }

  void _updateBannerFromState(Json? prev, Json next) {
    if (prev == null) {
      statusBanner = next['currentPlayerId'] == playerId
          ? 'Your turn'
          : 'Waiting for another player';
      return;
    }
    final messages = <String>[];
    if (prev['direction'] != next['direction']) {
      messages.add('Direction reversed');
    }
    if (prev['currentColor'] != next['currentColor']) {
      messages.add('Colour → ${next['currentColor']}');
    }
    final prevPending = prev['pending'];
    final nextPending = next['pending'];
    if (prevPending is Map &&
        prevPending['type'] == 'challengeWd4' &&
        nextPending == null) {
      messages.add('Challenge resolved');
    }
    if (prev['unoCatchablePlayerId'] != null &&
        next['unoCatchablePlayerId'] == null &&
        (next['players'] is List)) {
      // Catch window closed — may be penalty or foreign action.
    }
    if (next['pausedFor'] != null) {
      messages.add('Paused — waiting for reconnect');
    } else if (next['currentPlayerId'] == playerId && next['pending'] == null) {
      messages.add('Your turn');
    } else if (next['pending'] is Map &&
        (next['pending'] as Map)['playerId'] == playerId) {
      final t = (next['pending'] as Map)['type'];
      messages.add(t == 'chooseColor' ? 'Choose a colour' : 'Respond to WD4');
    } else {
      messages.add('Waiting for another player');
    }
    statusBanner = messages.isEmpty ? statusBanner : messages.last;
  }

  Future<Json> _emit(String event, Json payload) async {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      throw SessionError('offline', 'Not connected to server');
    }
    final completer = Completer<Json>();
    socket.emitWithAck(
      event,
      payload,
      ack: (dynamic raw) {
        final res = _asJson(raw);
        if (res['ok'] == true) {
          completer.complete(res);
        } else {
          final err = res['error'];
          if (err is Map) {
            completer.completeError(
              SessionError('${err['code']}', '${err['message']}'),
            );
          } else {
            completer.completeError(SessionError('error', 'Request failed'));
          }
        }
      },
    );
    return completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => throw SessionError('timeout', 'Server did not respond'),
    );
  }

  Json _asJson(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  @override
  void dispose() {
    if (_observingLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
      _observingLifecycle = false;
    }
    unawaited(disconnect(notify: false));
    super.dispose();
  }
}

/// Human-readable Socket.IO connect failures for the home status chip.
String friendlyConnectError(String serverUrl, dynamic error) {
  final raw = error?.toString() ?? '';
  final lower = raw.toLowerCase();
  if (lower.contains('timeout') || lower.contains('timed out')) {
    return 'Timed out reaching $serverUrl — is the PC server running?';
  }
  if (lower.contains('refused') || lower.contains('connection error')) {
    return 'Cannot reach $serverUrl — check Wi‑Fi, firewall, and SERVER_URL.';
  }
  if (lower.contains('failed host lookup') || lower.contains('nxdomain')) {
    return 'Invalid server host in $serverUrl';
  }
  if (raw.isEmpty) {
    return 'Cannot connect to $serverUrl';
  }
  return 'Cannot connect to $serverUrl ($raw)';
}
