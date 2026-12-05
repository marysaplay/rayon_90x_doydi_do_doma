import 'package:flutter/foundation.dart';
import '../models/game_models.dart';
import 'vk_bridge_interop.dart';

class PlatformStoreService {
  static bool _isPurchasing = false;

  static AppPlatform get currentPlatform {
    const env = String.fromEnvironment('PLATFORM', defaultValue: 'vk');
    switch (env.toLowerCase()) {
      case 'rustore':
        return AppPlatform.rustore;
      case 'yandex':
        return AppPlatform.yandex;
      case 'vk':
      default:
        return AppPlatform.vk;
    }
  }

  /// Цена бустера в валюте площадки (в ВК строго голоса со склонением)
  static String formatBoosterPrice(BoosterItem booster) {
    switch (currentPlatform) {
      case AppPlatform.vk:
        return formatVkVoices(booster.priceVkVoices);
      case AppPlatform.rustore:
        return '${booster.priceRub} ₽';
      case AppPlatform.yandex:
        return formatYandexYans(booster.priceYans);
    }
  }

  /// Цена набора в Магазине («Лавка перекупа»)
  static String formatBundlePrice(ShopBundle bundle) {
    switch (currentPlatform) {
      case AppPlatform.vk:
        return formatVkVoices(bundle.priceVkVoices);
      case AppPlatform.rustore:
        return '${bundle.priceRub} ₽';
      case AppPlatform.yandex:
        return formatYandexYans(bundle.priceYans);
    }
  }

  static String formatVkVoices(int count) {
    final mod100 = count % 100;
    final mod10 = count % 10;
    if (mod100 >= 11 && mod100 <= 19) return '$count голосов';
    if (mod10 == 1) return '$count голос';
    if (mod10 >= 2 && mod10 <= 4) return '$count голоса';
    return '$count голосов';
  }

  static String formatYandexYans(int count) {
    final mod100 = count % 100;
    final mod10 = count % 10;
    if (mod100 >= 11 && mod100 <= 19) return '$count Янов';
    if (mod10 == 1) return '$count Ян';
    if (mod10 >= 2 && mod10 <= 4) return '$count Яна';
    return '$count Янов';
  }

  Future<bool> purchaseProduct(String productId) async {
    if (_isPurchasing) return false;
    _isPurchasing = true;
    debugPrint('[$currentPlatform] Покупка товара: $productId');

    try {
      if (currentPlatform == AppPlatform.vk) {
        final res = await sendVkBridgeMethod('VKWebAppShowOrderBox', {
          'type': 'item',
          'item': productId,
        }).timeout(const Duration(seconds: 60));
        return res['success'] == true;
      }

      // Для RuStore и Яндекс Игр (или отладки)
      await Future.delayed(const Duration(milliseconds: 500));
      return true;
    } catch (e) {
      debugPrint('Ошибка оплаты $productId: $e');
      // При локальном запуске в обычном Chrome без окна ВК разрешаем тестовую покупку в debug-режиме
      if (kDebugMode) {
        debugPrint(
            '[Debug] Тестовая покупка $productId одобрена в режиме отладки');
        return true;
      }
      return false;
    } finally {
      _isPurchasing = false;
    }
  }
}
