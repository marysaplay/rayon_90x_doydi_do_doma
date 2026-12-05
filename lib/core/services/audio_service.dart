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
  bool _bgmPlaying = false;
  bool _bgmStartedOnce = false;
  bool _isAdMuted = false;
  bool _isTutorialMuted = false;
  bool _isInBackground = false;

  bool musicEnabled = true;
  bool soundEnabled = true;
  double musicVolume = 0.35;
  double soundVolume = 0.55;

  Future<void> init({
    required bool music,
    required bool sound,
    double musicVol = 0.35,
    double soundVol = 0.55,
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

    _bgmPlayer.onPlayerStateChanged.listen((state) {
      _bgmPlaying = state == PlayerState.playing;
      if (_bgmPlaying) _bgmStartedOnce = true;
    });

    // В Web (особенно iOS Safari) не дёргаем play() до первого тапа, чтобы не ловить NotAllowedError
    if (!kIsWeb && musicEnabled && musicVolume > 0.01 && !_isTutorialMuted) {
      await _startBgm();
    }
  }

  /// Временное приглушение фоновой музыки на время первого обучения
  Future<void> setTutorialMute(bool muted) async {
    _isTutorialMuted = muted;
    if (muted) {
      try {
        await _bgmPlayer.pause();
      } catch (_) {}
    } else if (musicEnabled &&
        musicVolume > 0.01 &&
        !_isAdMuted &&
        !_isInBackground) {
      if (_bgmStartedOnce) {
        try {
          await _bgmPlayer.resume();
          return;
        } catch (_) {}
      }
      await _startBgm();
    }
  }

  /// Запуск музыки по первому касанию экрана (разблокировка автоплея в Safari и VK Web)
  Future<void> unlockOnFirstTap() async {
    if (!musicEnabled ||
        musicVolume <= 0.01 ||
        _isAdMuted ||
        _isTutorialMuted ||
        _isInBackground) {
      return;
    }
    if (!_bgmPlaying) {
      if (_bgmStartedOnce) {
        try {
          await _bgmPlayer.resume();
          return;
        } catch (_) {}
      }
      await _startBgm();
    }
  }

  Future<void> _startBgm() async {
    try {
      await _bgmPlayer.setVolume(musicVolume * 0.5);
      await _bgmPlayer.play(AssetSource('audio/bgm_night_transition.mp3'));
      _bgmPlaying = true;
      _bgmStartedOnce = true;
    } catch (e) {
      _bgmPlaying = false;
      debugPrint('[AudioService] Ожидание первого клика для запуска музыки: $e');
    }
  }

  Future<void> playClick() => playSfx('sfx_card_flip.mp3');

  Future<void> playSfx(String fileName) async {
    if (!soundEnabled || soundVolume <= 0.01 || _isAdMuted || _isInBackground) {
      return;
    }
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
        !_isTutorialMuted &&
        !_isInBackground) {
      try {
        await _bgmPlayer.resume();
        // Страховка для Safari: если после закрытия рекламного оверлея resume не запустил плеер
        await Future.delayed(const Duration(milliseconds: 120));
        if (!_bgmPlaying &&
            !_isAdMuted &&
            !_isTutorialMuted &&
            !_isInBackground) {
          await _startBgm();
        }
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
      } else if (!_isAdMuted && !_isTutorialMuted && !_isInBackground) {
        if (_bgmStartedOnce) {
          await _bgmPlayer.resume();
        } else {
          await _startBgm();
        }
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
    } else if (!_isAdMuted && !_isTutorialMuted && !_isInBackground) {
      if (_bgmStartedOnce) {
        await _bgmPlayer.resume();
      } else {
        await _startBgm();
      }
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
          !_isTutorialMuted) {
        if (_bgmStartedOnce) {
          _bgmPlayer.resume();
        } else {
          _startBgm();
        }
      }
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _bgmPlayer.dispose();
    _sfxPlayer.dispose();
  }
}
