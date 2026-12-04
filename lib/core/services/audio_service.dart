import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class AudioService with WidgetsBindingObserver {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();

  bool _initialized = false;
  bool _safariUnlocked = false;
  bool _isAdMuted = false;
  bool _isInBackground = false;

  bool musicEnabled = true;
  bool soundEnabled = true;
  double musicVolume = 0.6;
  double soundVolume = 0.85;

  Future<void> init({
    required bool music,
    required bool sound,
    double musicVol = 0.6,
    double soundVol = 0.85,
  }) async {
    if (_initialized) return;
    _initialized = true;
    musicEnabled = music;
    soundEnabled = sound;
    musicVolume = musicVol.clamp(0.0, 1.0);
    soundVolume = soundVol.clamp(0.0, 1.0);

    WidgetsBinding.instance.addObserver(this);
    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgmPlayer.setVolume(musicVolume * 0.5);
    await _sfxPlayer.setReleaseMode(ReleaseMode.stop);
    await _sfxPlayer.setVolume(soundVolume);

    if (!kIsWeb) {
      _safariUnlocked = true;
      if (musicEnabled && musicVolume > 0.01) await _startBgm();
    }
  }

  /// Разблокировка звука в iOS Safari и VK WebView по первому тапу пользователя
  Future<void> unlockOnFirstTap() async {
    if (_safariUnlocked) return;
    _safariUnlocked = true;
    if (musicEnabled && musicVolume > 0.01 && !_isAdMuted && !_isInBackground) {
      await _startBgm();
    }
  }

  Future<void> _startBgm() async {
    try {
      await _bgmPlayer.setVolume(musicVolume * 0.5);
      await _bgmPlayer.play(AssetSource('audio/bgm_night_transition.mp3'));
    } catch (_) {
      _safariUnlocked = false;
    }
  }

  Future<void> playClick() => playSfx('sfx_card_flip.mp3');

  Future<void> playSfx(String fileName) async {
    if (!soundEnabled || soundVolume <= 0.01 || _isAdMuted || _isInBackground) {
      return;
    }
    if (kIsWeb && !_safariUnlocked) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.setVolume(soundVolume);
      await _sfxPlayer.play(AssetSource('audio/$fileName'));
    } catch (_) {}
  }

  Future<void> pauseForAd() async {
    _isAdMuted = true;
    try {
      await _bgmPlayer.pause();
      await _sfxPlayer.stop();
    } catch (_) {}
  }

  Future<void> resumeAfterAd() async {
    _isAdMuted = false;
    if (musicEnabled &&
        musicVolume > 0.01 &&
        !_isInBackground &&
        _safariUnlocked) {
      try {
        await _bgmPlayer.resume();
      } catch (_) {
        await _startBgm();
      }
    }
  }

  Future<void> setMusicVolume(double volume) async {
    musicVolume = volume.clamp(0.0, 1.0);
    musicEnabled = musicVolume > 0.01;
    try {
      await _bgmPlayer.setVolume(musicVolume * 0.5);
      if (!musicEnabled) {
        await _bgmPlayer.pause();
      } else if (!_isAdMuted && !_isInBackground && _safariUnlocked) {
        await _bgmPlayer.resume();
      }
    } catch (_) {}
  }

  Future<void> setSoundVolume(double volume) async {
    soundVolume = volume.clamp(0.0, 1.0);
    soundEnabled = soundVolume > 0.01;
    try {
      await _sfxPlayer.setVolume(soundVolume);
      if (!soundEnabled) {
        await _sfxPlayer.stop();
      }
    } catch (_) {}
  }

  Future<void> setMusicEnabled(bool value) async {
    musicEnabled = value;
    if (!value) {
      await _bgmPlayer.pause();
    } else if (!_isAdMuted && !_isInBackground) {
      _safariUnlocked = true;
      await _startBgm();
    }
  }

  void setSoundEnabled(bool value) {
    soundEnabled = value;
    if (!value) _sfxPlayer.stop();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _isInBackground = true;
      _bgmPlayer.pause();
      _sfxPlayer.stop();
    } else if (state == AppLifecycleState.resumed) {
      _isInBackground = false;
      if (musicEnabled &&
          musicVolume > 0.01 &&
          !_isAdMuted &&
          _safariUnlocked) {
        _bgmPlayer.resume();
      }
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bgmPlayer.dispose();
    _sfxPlayer.dispose();
  }
}
