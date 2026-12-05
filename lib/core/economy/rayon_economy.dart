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

  /// Определяет профильный (выгодный) и слабый (опасный) подход для персонажа по его ID
  static ({RouteAction best, RouteAction worst}) getCardTactics(String cardId) {
    // 1. Торговцы, призраки и болтуны: лучше Договориться, бесполезно Втащить
    const talkTargets = {
      'ent_time_seller',
      'ent_soul_shadow',
      'ent_air_jar',
      'boss_1_dealer',
      'ent_suitcase_man',
      'ent_prophet_cat',
      'ent_three_eyed_passenger',
      'ent_bench_leshy',
      'boss_4_clown',
      'boss_5_babushka',
    };

    // 2. Хулиганы, техника и назойливые типы: лучше Втащить, бесполезно Договориться
    const fightTargets = {
      'ent_cassette_faceless',
      'ent_gop_ghost',
      'ent_skeleton_abibas',
      'ent_turnstile_monster',
      'ent_umbrella_vendor',
      'ent_fog_cotton_candy',
      'ent_pioneer_statue',
      'ent_crazy_elevator',
      'ent_drill_neighbor',
    };

    // 3. Опасные толпы и духи: лучше Убежать, опасно лезть в драку
    const runTargets = {
      'boss_2_trio',
      'boss_3_conductor',
      'ent_dark_shopper',
    };

    if (talkTargets.contains(cardId)) {
      return (best: RouteAction.negotiate, worst: RouteAction.fight);
    }
    if (fightTargets.contains(cardId)) {
      return (best: RouteAction.fight, worst: RouteAction.negotiate);
    }
    if (runTargets.contains(cardId)) {
      return (best: RouteAction.run, worst: RouteAction.fight);
    }
    return (best: RouteAction.negotiate, worst: RouteAction.fight);
  }

  /// Расчёт шанса успеха (0.10 .. 0.92) с учётом тактики персонажа и сложности
  static double calculateSuccessChance({
    required int level,
    required RouteAction action,
    required int perkLevel,
    required int sanity,
    required int stamina,
    required bool hasTracksuit,
    String? cardId,
    bool isBoss = false,
  }) {
    // Плавный рост сложности до -44% на высоких уровнях
    final difficultyPenalty = min(0.44, (level - 1) * 0.0042);

    // Бонус от прокачки перков в Арсенале (+2.3% за уровень)
    final perkBonus = perkLevel * 0.023;

    // Бонус Олимпийки Абибас на разговор и побег
    final tracksuitBonus = (hasTracksuit &&
            (action == RouteAction.negotiate || action == RouteAction.run))
        ? 0.14
        : 0.0;

    // Тактический модификатор от архетипа персонажа (+16% за верный выбор, -24% за неверный)
    double tacticMod = 0.0;
    if (cardId != null) {
      final tactics = getCardTactics(cardId);
      if (action == tactics.best) {
        tacticMod = 0.16;
      } else if (action == tactics.worst) {
        tacticMod = -0.24;
      }
    }

    // Дополнительная сложность на Боссах
    final bossPenalty = isBoss ? 0.12 : 0.0;

    // Влияние текущего состояния героя (уставший или напуганный ошибается чаще)
    double stateMod = 0.0;
    if (action == RouteAction.negotiate) {
      stateMod = (sanity - 50) * 0.0025;
    } else {
      stateMod = (stamina - 50) * 0.0025;
    }

    // Базовый шанс: побег надёжнее (68%), разговор (56%), драка самая рискованная (52%)
    final baseChance = action == RouteAction.run
        ? 0.68
        : (action == RouteAction.negotiate ? 0.56 : 0.52);

    return (baseChance -
            difficultyPenalty +
            perkBonus +
            tracksuitBonus +
            tacticMod -
            bossPenalty +
            stateMod)
        .clamp(0.10, 0.92);
  }

  /// Награда Мелочью за успешный шаг (с учётом множителя босса и Чёрного кота)
  static int getCoinsReward({
    required int level,
    required RouteAction action,
    required bool hasBlackCat,
  }) {
    final bossMult = isBossLevel(level) ? 2.5 : 1.0;
    final actionMult = action == RouteAction.fight
        ? 1.55
        : (action == RouteAction.negotiate ? 1.15 : 0.70);
    final catMult = hasBlackCat ? 1.2 : 1.0;
    return max(
        5, ((12 + level * 1.8) * bossMult * actionMult * catMult).round());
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
