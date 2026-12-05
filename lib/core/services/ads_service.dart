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
  String? lastErrorMessage;

  static const int interstitialRunsThreshold = 3;
  static const Duration interstitialTimeThreshold = Duration(minutes: 10);

  bool get isAdShowing => _isAdShowing;

  /// Межстраничная реклама: без отключения, срабатывает раз в 3 забега/этапа ИЛИ раз в 10 минут
  Future<void> onRunOrStageFinished() async {
    _runsSinceLastInterstitial++;
    final elapsed = DateTime.now().difference(_lastInterstitialTime);

    if (_runsSinceLastInterstitial >= interstitialRunsThreshold ||
        elapsed >= interstitialTimeThreshold) {
      await showInterstitial();
    }
  }

  Future<void> showInterstitial() async {
    if (_isAdShowing) return;
    _isAdShowing = true;
    await AudioService().pauseForAd();

    try {
      final platform = PlatformStoreService.currentPlatform;
      debugPrint(
          '[$platform] Показ Interstitial (забегов: $_runsSinceLastInterstitial)');

      if (platform == AppPlatform.vk) {
        final check = await sendVkBridgeMethod('VKWebAppCheckNativeAds', {
          'ad_format': 'interstitial',
        }).timeout(const Duration(seconds: 4));

        if (check['result'] == true) {
          await sendVkBridgeMethod('VKWebAppShowNativeAds', {
            'ad_format': 'interstitial',
          }).timeout(const Duration(seconds: 45));
        }
      } else {
        await Future.delayed(const Duration(seconds: 1));
      }

      _runsSinceLastInterstitial = 0;
      _lastInterstitialTime = DateTime.now();
    } catch (e) {
      debugPrint('[AdsService] Ошибка или отмена Interstitial: $e');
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
    lastErrorMessage = null;
    await AudioService().pauseForAd();

    try {
      final platform = PlatformStoreService.currentPlatform;
      debugPrint('[$platform] Показ Rewarded: $placement');

      if (platform == AppPlatform.vk) {
        // 1. Пробуем официальную проверку и показ видео за вознаграждение (reward)
        try {
          final check = await sendVkBridgeMethod('VKWebAppCheckNativeAds', {
            'ad_format': 'reward',
          }).timeout(const Duration(seconds: 4));

          if (check['result'] == true) {
            final res = await sendVkBridgeMethod('VKWebAppShowNativeAds', {
              'ad_format': 'reward',
            }).timeout(const Duration(seconds: 60));

            if (res['result'] == true) {
              return true;
            }
          }
        } catch (e) {
          debugPrint(
              '[AdsService] Reward видео недоступно ($e), пробуем Interstitial фолбэк...');
        }

        // 2. Фолбэк для ПК и браузеров без видеорекламы: показываем полноэкранную рекламу (interstitial)
        try {
          final checkInter =
              await sendVkBridgeMethod('VKWebAppCheckNativeAds', {
            'ad_format': 'interstitial',
          }).timeout(const Duration(seconds: 4));

          if (checkInter['result'] == true) {
            final fallbackRes =
                await sendVkBridgeMethod('VKWebAppShowNativeAds', {
              'ad_format': 'interstitial',
            }).timeout(const Duration(seconds: 45));

            if (fallbackRes['result'] == true) {
              _runsSinceLastInterstitial = 0;
              _lastInterstitialTime = DateTime.now();
              return true;
            }
          }
        } catch (e) {
          debugPrint('[AdsService] Interstitial фолбэк тоже не сработал: $e');
        }

        lastErrorMessage =
            'Реклама временно недоступна (попробуйте с телефона в приложении ВК)';
        return false;
      }

      await Future.delayed(const Duration(seconds: 1));
      return true;
    } catch (e) {
      debugPrint('[AdsService] Ошибка или отмена Rewarded ($placement): $e');
      lastErrorMessage = 'Реклама временно недоступна в этом браузере';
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
