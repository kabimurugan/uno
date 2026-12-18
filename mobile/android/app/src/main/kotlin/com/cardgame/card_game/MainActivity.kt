package com.cardgame.card_game

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
  private val channelName = "com.cardgame.card_game/audio"
  private var soundPool: SoundPool? = null
  private val soundIds = HashMap<String, Int>()
  private var bgmPlayer: MediaPlayer? = null
  private var bgmLoaded = false

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "preload" -> {
            val map = call.argument<Map<String, ByteArray>>("sounds")
            if (map != null) {
              preloadSounds(map)
            }
            result.success(null)
          }
          "playSfx" -> {
            val name = call.argument<String>("name")
            val vol = (call.argument<Double>("volume") ?: 0.85).toFloat().coerceIn(0f, 1f)
            val id = if (name != null) soundIds[name] else null
            if (id != null) {
              soundPool?.play(id, vol, vol, 1, 0, 1.0f)
            }
            result.success(null)
          }
          "startBgm" -> {
            val data = call.argument<ByteArray>("data")
            val vol = (call.argument<Double>("volume") ?: 0.45).toFloat().coerceIn(0f, 1f)
            startOrUpdateBgm(data, vol)
            result.success(null)
          }
          "stopBgm" -> {
            stopBgm()
            result.success(null)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun ensureSoundPool(): SoundPool {
    val existing = soundPool
    if (existing != null) return existing
    val attrs = AudioAttributes.Builder()
      .setUsage(AudioAttributes.USAGE_GAME)
      .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
      .build()
    val pool = SoundPool.Builder()
      .setMaxStreams(8)
      .setAudioAttributes(attrs)
      .build()
    soundPool = pool
    return pool
  }

  private fun preloadSounds(map: Map<String, ByteArray>) {
    val pool = ensureSoundPool()
    val dir = File(cacheDir, "volt_sfx").apply { mkdirs() }
    for ((name, bytes) in map) {
      if (soundIds.containsKey(name)) continue
      val file = File(dir, "$name.wav")
      file.writeBytes(bytes)
      soundIds[name] = pool.load(file.absolutePath, 1)
    }
  }

  private fun startOrUpdateBgm(data: ByteArray?, volume: Float) {
    val existing = bgmPlayer
    if (existing != null && bgmLoaded) {
      existing.setVolume(volume, volume)
      if (!existing.isPlaying) {
        existing.start()
      }
      return
    }
    if (data == null) return
    val dir = File(cacheDir, "volt_sfx").apply { mkdirs() }
    val file = File(dir, "bgm_loop.wav")
    file.writeBytes(data)

    bgmPlayer?.release()
    val mp = MediaPlayer().apply {
      setAudioAttributes(
        AudioAttributes.Builder()
          .setUsage(AudioAttributes.USAGE_GAME)
          .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
          .build()
      )
      setDataSource(file.absolutePath)
      isLooping = true
      setVolume(volume, volume)
      prepare()
      start()
    }
    bgmPlayer = mp
    bgmLoaded = true
  }

  private fun stopBgm() {
    bgmPlayer?.let {
      if (it.isPlaying) it.pause()
    }
  }

  override fun onPause() {
    super.onPause()
    bgmPlayer?.let {
      if (it.isPlaying) it.pause()
    }
  }

  override fun onDestroy() {
    bgmPlayer?.release()
    bgmPlayer = null
    bgmLoaded = false
    soundPool?.release()
    soundPool = null
    soundIds.clear()
    super.onDestroy()
  }
}
