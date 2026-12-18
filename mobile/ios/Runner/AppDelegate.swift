import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var sfxPlayers: [String: AVAudioPlayer] = [:]
  private var bgmPlayer: AVAudioPlayer?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.cardgame.card_game/audio",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handleAudioCall(call, result: result)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handleAudioCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "preload":
      if let map = args?["sounds"] as? [String: FlutterStandardTypedData] {
        for (name, typed) in map where sfxPlayers[name] == nil {
          if let player = try? AVAudioPlayer(data: typed.data) {
            player.prepareToPlay()
            sfxPlayers[name] = player
          }
        }
      }
      result(nil)
    case "playSfx":
      if let name = args?["name"] as? String, let player = sfxPlayers[name] {
        let vol = Float((args?["volume"] as? Double) ?? 0.85)
        player.volume = max(0, min(1, vol))
        player.currentTime = 0
        player.play()
      }
      result(nil)
    case "startBgm":
      let vol = Float((args?["volume"] as? Double) ?? 0.45)
      if let bgm = bgmPlayer {
        bgm.volume = max(0, min(1, vol))
        if !bgm.isPlaying { bgm.play() }
      } else if let typed = args?["data"] as? FlutterStandardTypedData,
                let bgm = try? AVAudioPlayer(data: typed.data) {
        bgm.numberOfLoops = -1
        bgm.volume = max(0, min(1, vol))
        bgm.prepareToPlay()
        bgm.play()
        bgmPlayer = bgm
      }
      result(nil)
    case "stopBgm":
      bgmPlayer?.pause()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
