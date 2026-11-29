import 'package:flutter/foundation.dart';
import '../models/game_models.dart';
import 'audio_service.dart';
import 'platform_store.dart';
import 'vk_bridge_interop.dart';

class AdsService {
  static final AdsService _instance = AdsService._internal();
  factory AdsService() => _instance;
  AdsService._internal();

  int _runsSinceLastInterstitial = 0;
  DateTime _lastInterstitialTime = DateTime.now();
  bool _isAdShowing = false;

  static const int interstitialRunsThreshold = 3;
  static const Duration interstitialTimeThreshold = Duration(minutes: 10);

  bool get isAdShowing => _isAdShowing;

  /// Межстраничная реклама: без отключения, срабатывает раз в 3 забега/этапа ИЛИ раз в 10 минут
  Future<void> onRunOrStageFinished() async {
    _runsSinceLastInterstitial++;
    final elapsed = DateTime.now().difference(_lastInterstitialTime);

    if (_runsSinceLastInterstitial >= interstitialRunsThreshold || elapsed >= interstitialTimeThreshold) {
      await showInterstitial();
    }
  }

  Future<void> showInterstitial() async {
    if (_isAdShowing) return;
    _isAdShowing = true;
    await AudioService().pauseForAd();

    try {
      final platform = PlatformStoreService.currentPlatform;
      debugPrint('[$platform] Показ Interstitial (забегов: $_runsSinceLastInterstitial)');

      if (platform == AppPlatform.vk) {
        await sendVkBridgeMethod('VKWebAppShowNativeAds', {
          'ad_format': 'interstitial',
        });
      } else {
        await Future.delayed(const Duration(seconds: 1));
      }

      _runsSinceLastInterstitial = 0;
      _lastInterstitialTime = DateTime.now();
    } catch (e) {
      debugPrint('[AdsService] Ошибка или отмена Interstitial: $e');
      // Сбрасываем таймер/счётчик даже если реклама не подобралась, чтобы не спамить запросами
      _runsSinceLastInterstitial = 0;
      _lastInterstitialTime = DateTime.now();
    } finally {
      _isAdShowing = false;
      await AudioService().resumeAfterAd();
    }
  }

  Future<bool> showRewarded(String placement) async {
    if (_isAdShowing) return false;
    _isAdShowing = true;
    await AudioService().pauseForAd();

    try {
      final platform = PlatformStoreService.currentPlatform;
      debugPrint('[$platform] Показ Rewarded: $placement');

      if (platform == AppPlatform.vk) {
        final res = await sendVkBridgeMethod('VKWebAppShowNativeAds', {
          'ad_format': 'reward',
        });
        return res['result'] == true;
      }

      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (e) {
      debugPrint('[AdsService] Ошибка или отмена Rewarded ($placement): $e');
      // В режиме локальной отладки в обычном Chrome без окна ВК выдаём награду для проверки
      if (kDebugMode) {
        debugPrint('[Debug] Тестовая награда за рекламу ($placement) одобрена');
        return true;
      }
      return false;
    } finally {
      _isAdShowing = false;
      await AudioService().resumeAfterAd();
    }
  }
}
