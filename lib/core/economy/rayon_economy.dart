import 'dart:math';
import '../models/game_models.dart';

class RayonEconomy {
  static const int campaignLevels = 100;

  /// Индекс локации 1..5 для уровня 1..100 (для 101+ циклическая ротация)
  static int getLocationIndex(int level) {
    if (level > 100) return ((level - 1) % 5) + 1;
    if (level <= 20) return 1;
    if (level <= 40) return 2;
    if (level <= 60) return 3;
    if (level <= 80) return 4;
    return 5;
  }

  /// Название локации
  static String getLocationName(int level) {
    if (level > 100) return 'Ночной дозор ∞ (Ур. $level)';
    switch (getLocationIndex(level)) {
      case 1:
        return '1. Подземный переход';
      case 2:
        return '2. Тёмная арка';
      case 3:
        return '3. Ночное метро';
      case 4:
        return '4. Заброшенный парк';
      default:
        return '5. Родной подъезд';
    }
  }

  /// Босс на каждом 20-м шаге в кампании и на каждом 10-м в бесконечном режиме
  static bool isBossLevel(int level) {
    if (level <= 100) return level % 20 == 0;
    return level % 10 == 0;
  }

  /// Расчёт шанса успеха (0.15 .. 0.95)
  static double calculateSuccessChance({
    required int level,
    required RouteAction action,
    required int perkLevel,
    required int sanity,
    required int stamina,
    required bool hasTracksuit,
  }) {
    final difficultyPenalty = min(0.55, level * 0.0045);
    final perkBonus = perkLevel * 0.025;
    final tracksuitBonus = (hasTracksuit && (action == RouteAction.negotiate || action == RouteAction.run)) ? 0.15 : 0.0;

    double stateMod = 0.0;
    if (action == RouteAction.negotiate) {
      stateMod = (sanity - 50) * 0.002;
    } else {
      stateMod = (stamina - 50) * 0.002;
    }

    final baseChance = action == RouteAction.run ? 0.72 : 0.62;
    return (baseChance - difficultyPenalty + perkBonus + tracksuitBonus + stateMod).clamp(0.15, 0.95);
  }

  /// Награда Мелочью за успешный шаг
  static int getCoinsReward({
    required int level,
    required RouteAction action,
    required bool hasBlackCat,
  }) {
    final bossMult = isBossLevel(level) ? 2.5 : 1.0;
    final actionMult = action == RouteAction.fight ? 1.5 : (action == RouteAction.negotiate ? 1.15 : 0.7);
    final catMult = hasBlackCat ? 1.2 : 1.0;
    return max(5, ((12 + level * 1.8) * bossMult * actionMult * catMult).round());
  }

  /// Стоимость прокачки перка в Арсенале (Мелочь)
  static int getPerkUpgradeCost(int currentLevel) {
    return (60 * pow(1.32, currentLevel)).round();
  }

  /// Модификатор ночи в бесконечном режиме (101+)
  static String getEndlessModifier(int level) {
    const mods = [
      '🌫️ Густой туман (шанс договориться -10%)',
      '🕳️ Дырявый карман (побег стоит больше сил)',
      '🌕 Полнолуние (перекупы давят на нервы сильнее)',
      '⚡ Ночной адреналин (шанс убежать повышен)',
      '💰 Щедрая ночь (добыча Мелочи ×1.5)',
    ];
    return mods[level % mods.length];
  }
}
