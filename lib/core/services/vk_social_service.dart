import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/game_models.dart';
import 'platform_store.dart';
import 'vk_bridge_interop.dart';

class VkUserProfile {
  final int id;
  final String firstName;
  final String lastName;

  const VkUserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
  });

  String get displayName => '$firstName $lastName'.trim();
}

class VkSocialService {
  static final VkSocialService _instance = VkSocialService._internal();
  factory VkSocialService() => _instance;
  VkSocialService._internal();

  /// Реальный цифровой ID вашего приложения из кабинета VK для разработчиков
  static const int vkAppId = 54927488;

  static final Random _rnd = Random();
  VkUserProfile? currentUser;

  bool get isVkPlatform => PlatformStoreService.currentPlatform == AppPlatform.vk;

  /// Получение реального ID и имени пользователя ВКонтакте
  Future<VkUserProfile?> initAndAuthVk() async {
    if (!isVkPlatform) return null;
    try {
      await sendVkBridgeMethod('VKWebAppInit');
      final data = await sendVkBridgeMethod('VKWebAppGetUserInfo');
      currentUser = VkUserProfile(
        id: (data['id'] as num?)?.toInt() ?? 0,
        firstName: (data['first_name'] as String?) ?? 'Игрок',
        lastName: (data['last_name'] as String?) ?? '',
      );
      return currentUser;
    } catch (e) {
      debugPrint('[VK] Локальный тест без контейнера ВК: $e');
      return null;
    }
  }

  /// Сохранение JSON-строки прогресса в облако ВКонтакте (VK Storage, лимит 4096 байт)
  Future<void> saveCloudData(String key, String jsonValue) async {
    if (!isVkPlatform) return;
    if (jsonValue.length > 4000) {
      debugPrint('[VK Storage] Превышен лимит 4096 байт (${jsonValue.length}), пропуск облака');
      return;
    }
    try {
      await sendVkBridgeMethod('VKWebAppStorageSet', {
        'key': key,
        'value': jsonValue,
      });
    } catch (e) {
      debugPrint('[VK Storage] Ошибка сохранения в облако: $e');
    }
  }

  /// Загрузка прогресса из облака ВКонтакте (сохраняется даже после очистки кэша)
  Future<String?> loadCloudData(String key) async {
    if (!isVkPlatform) return null;
    try {
      final res = await sendVkBridgeMethod('VKWebAppStorageGet', {
        'keys': [key],
      });
      final keysList = res['keys'] as List<dynamic>?;
      if (keysList != null && keysList.isNotEmpty) {
        final first = keysList.first;
        if (first is Map && first['value'] is String) {
          final val = first['value'] as String;
          if (val.isNotEmpty) return val;
        }
      }
    } catch (e) {
      debugPrint('[VK Storage] Ошибка загрузки из облака: $e');
    }
    return null;
  }

  /// Репост результата на стену ВК через нативное окно VKWebAppShowWallPostBox
  Future<bool> shareOnWall({
    required int level,
    required bool isVictory,
    required int coins,
    String? defeatReason,
    String? achievementTitle,
  }) async {
    if (!isVkPlatform) return false;

    final String text;
    if (achievementTitle != null) {
      text = 'Открыл редкое достижение «$achievementTitle» в игре «Район 90-х: Дойди до дома»! '
          'Попробуй пройти ночной переход и подъезд без потери рассудка 👇';
    } else if (isVictory) {
      final winTemplates = [
        'Я прошёл Переход, Тёмную арку и одолел Бабку-вахтершу на $level-м шаге в игре «Район 90-х: Дойди до дома»! '
            'Добыл $coins Мелочи и добрался до квартиры 👇',
        'Победа! Этап №$level в игре «Район 90-х: Дойди до дома» пройден, в карманах +$coins Мелочи! '
            'А ты сможешь договориться с призраками из 90-х? 👇',
      ];
      text = winTemplates[_rnd.nextInt(winTemplates.length)];
    } else {
      text = 'Я дошёл до $level-го шага в игре «Район 90-х: Дойди до дома», но: '
          '«${defeatReason ?? "нервы сдали в переходе"}»! Попробуй добраться до подъезда 👇';
    }

    try {
      final res = await sendVkBridgeMethod('VKWebAppShowWallPostBox', {
        'message': text,
        'attachments': 'https://vk.com',
      });
      return res['post_id'] != null;
    } catch (e) {
      debugPrint('[VK] Репост отменён или недоступен: $e');
      if (kDebugMode) {
        debugPrint('[Debug] Тестовый репост в ВК одобрен:\n$text');
        return true;
      }
      return false;
    }
  }
}
