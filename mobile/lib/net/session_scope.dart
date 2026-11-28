import 'package:material_ui/material_ui.dart';

import 'session.dart';

class SessionScope extends InheritedNotifier<GameSession> {
  const SessionScope({
    super.key,
    required GameSession session,
    required super.child,
  }) : super(notifier: session);

  static GameSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope not found');
    return scope!.notifier!;
  }
}
