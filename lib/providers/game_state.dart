import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/data/game_catalog.dart';
import '../core/economy/rayon_economy.dart';
import '../core/models/game_models.dart';
import '../core/services/ads_service.dart';
import '../core/services/audio_service.dart';
import '../core/services/platform_store.dart';
import '../core/services/vk_bridge_interop.dart';
import '../core/services/vk_social_service.dart';


class GameState extends ChangeNotifier {
  final PlatformStoreService _store = PlatformStoreService();
  final AdsService _ads = AdsService();
  final VkSocialService _vk = VkSocialService();
  final Random _rnd = Random();

  static const String _cloudSaveKey = 'rayon90_progress_v1';
  static const String vkGroupUrl = 'https://vk.com/asyl_games';

  VkUserProfile? vkProfile;

  // Валюты и прогресс
  int coins = 100; // Мелочь
  int tokens = 8; // Жетоны на метро
  int maxUnlockedLevel = 1;
  Map<int, int> levelStars = {};
  bool tutorialCompleted = false;

  // Бесконечный режим (уровень 101)
  bool isEndlessMode = false;
  int endlessWave = 1;
  int bestEndlessWave = 0;

  // Постоянные перки в Арсенале
  Map<PerkType, int> perkLevels = {
    PerkType.sneakers: 0,
    PerkType.nerves: 0,
    PerkType.fist: 0,
    PerkType.speech: 0,
  };

  bool hasTracksuit = false;
  bool hasBlackCat = false;

  // Запас тактических бустеров
  Map<BoosterType, int> boosterInventory = {
    BoosterType.flashlight: 1,
    BoosterType.garlic: 1,
    BoosterType.tarhun: 1,
  };

  // Достижения
  Map<String, int> achProgress = {};
  Set<String> achClaimed = {};

  // Ежедневный бонус (Ночной таксофон)
  bool dailyBonusAvailable = true;
  int dailyStreak = 1;
  String _lastDailyDate = '';

  // Настройки звука и вибрации
  bool musicEnabled = true;
  bool soundEnabled = true;
  double musicVolume = 0.6;
  double soundVolume = 0.85;
  bool vibrationEnabled = true;

  // Состояние активного забега
  int currentLevel = 1;
  int sanity = 100;
  int stamina = 100;
  int runEarnedCoins = 0;
  bool isRunDefeat = false;
  bool isStageVictory = false;
  bool usedSecondChance = false;
  bool sharedInCurrentRun = false;
    bool flashlightActiveOnCard = false;
  bool isActionLocked = false;
  String? purchasingProductId;
  String defeatReason = '';

  EncounterCard? currentCard;
  List<PocketArtifact> pocketArtifacts = [];

  // Обратная связь после каждого хода игрока
  String? lastActionFeedback;
  bool lastActionSuccess = true;


  String get _prefix =>
      vkProfile != null ? 'rayon_vk_${vkProfile!.id}_' : 'rayon_guest_';

  int get activeLocationIndex =>
      isEndlessMode ? ((endlessWave - 1) ~/ 5) % 5 : ((currentLevel - 1) ~/ 20).clamp(0, 4);

  int get _effectiveDifficultyLevel =>
      isEndlessMode ? (80 + endlessWave * 2) : currentLevel;

      Future<void> init() async {
    try {
      vkProfile = await _vk
          .initAndAuthVk()
          .timeout(const Duration(milliseconds: 800));
    } catch (_) {
      vkProfile = null;
    }

    await _loadAll();

    // Инициализируем аудио с мягкой громкостью по умолчанию (35% музыка, 55% звуки)
    await AudioService().init(
      music: musicEnabled,
      sound: soundEnabled,
      musicVol: musicVolume,
      soundVol: soundVolume,
    );

    // Глушим музыку на время обучения при первом запуске
    await AudioService().setTutorialMute(!tutorialCompleted);

    notifyListeners();
  }


  Future<void> loginWithVk() async {
    try {
      vkProfile = await _vk
          .initAndAuthVk()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      vkProfile = null;
    }
        await _loadAll();

    await AudioService().init(
      music: musicEnabled,
      sound: soundEnabled,
      musicVol: musicVolume,
      soundVol: soundVolume,
    );
    await AudioService().setMusicVolume(musicVolume);
    await AudioService().setSoundVolume(soundVolume);
    await AudioService().setTutorialMute(!tutorialCompleted);

    notifyListeners();
  }

  Future<void> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();

    String? cloudJson;
    try {
      cloudJson = await _vk
          .loadCloudData(_cloudSaveKey)
          .timeout(const Duration(milliseconds: 800));
    } catch (_) {}

    if (cloudJson != null && _restoreFromJson(cloudJson)) {
      await _saveToLocalPrefs(prefs);
      if (DateTime.now().hour == 0) _incAch('hidden_midnight', 1);
      return;
    }


    coins = prefs.getInt('${_prefix}coins') ?? 100;
    tokens = prefs.getInt('${_prefix}tokens') ?? 8;
    maxUnlockedLevel = prefs.getInt('${_prefix}max_lvl') ?? 1;
    bestEndlessWave = prefs.getInt('${_prefix}best_endless') ?? 0;
    tutorialCompleted = prefs.getBool('${_prefix}tutorial_done') ?? false;
    hasTracksuit = prefs.getBool('${_prefix}tracksuit') ?? false;
    hasBlackCat = prefs.getBool('${_prefix}black_cat') ?? false;
    musicEnabled = prefs.getBool('${_prefix}music') ?? true;
    soundEnabled = prefs.getBool('${_prefix}sound') ?? true;
    musicVolume = prefs.getDouble('${_prefix}music_vol') ?? 0.35;
    soundVolume = prefs.getDouble('${_prefix}sound_vol') ?? 0.55;
    vibrationEnabled = prefs.getBool('${_prefix}vibro') ?? true;

    for (final p in PerkType.values) {
      perkLevels[p] = prefs.getInt('${_prefix}perk_${p.name}') ?? 0;
    }
    for (final b in BoosterType.values) {
      boosterInventory[b] = prefs.getInt('${_prefix}booster_${b.name}') ?? 1;
    }

    levelStars.clear();
    for (int i = 1; i <= 100; i++) {
      final s = prefs.getInt('${_prefix}stars_$i');
      if (s != null) levelStars[i] = s;
    }

    achProgress.clear();
    achClaimed.clear();
    for (final a in GameCatalog.achievements) {
      achProgress[a.id] = prefs.getInt('${_prefix}ach_p_${a.id}') ?? 0;
      if (prefs.getBool('${_prefix}ach_c_${a.id}') ?? false) {
        achClaimed.add(a.id);
      }
    }

    final today = DateTime.now().toIso8601String().substring(0, 10);
    _lastDailyDate = prefs.getString('${_prefix}daily_date') ?? '';
    dailyStreak = prefs.getInt('${_prefix}daily_streak') ?? 1;
    dailyBonusAvailable = _lastDailyDate != today;

    if (DateTime.now().hour == 0) _incAch('hidden_midnight', 1);
  }

  bool _restoreFromJson(String jsonStr) {
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      coins = (map['coins'] as num?)?.toInt() ?? 100;
      tokens = (map['tokens'] as num?)?.toInt() ?? 8;
      maxUnlockedLevel = (map['max_lvl'] as num?)?.toInt() ?? 1;
      bestEndlessWave = (map['best_endless'] as num?)?.toInt() ?? 0;
      tutorialCompleted = (map['tutorial_done'] as bool?) ?? false;
      hasTracksuit = (map['tracksuit'] as bool?) ?? false;
      hasBlackCat = (map['black_cat'] as bool?) ?? false;
      musicEnabled = (map['music'] as bool?) ?? true;
      soundEnabled = (map['sound'] as bool?) ?? true;
      musicVolume = (map['music_vol'] as num?)?.toDouble() ?? 0.6;
      soundVolume = (map['sound_vol'] as num?)?.toDouble() ?? 0.85;
      vibrationEnabled = (map['vibro'] as bool?) ?? true;

      final perksMap = map['perks'] as Map<String, dynamic>? ?? {};
      for (final p in PerkType.values) {
        perkLevels[p] = (perksMap[p.name] as num?)?.toInt() ?? 0;
      }

      final boostersMap = map['boosters'] as Map<String, dynamic>? ?? {};
      for (final b in BoosterType.values) {
        boosterInventory[b] = (boostersMap[b.name] as num?)?.toInt() ?? 1;
      }

      levelStars.clear();
      final starsMap = map['stars'] as Map<String, dynamic>? ?? {};
      starsMap.forEach((k, v) {
        final lvl = int.tryParse(k);
        if (lvl != null && v is num) levelStars[lvl] = v.toInt();
      });

      achProgress.clear();
      final achProgMap = map['ach_p'] as Map<String, dynamic>? ?? {};
      for (final a in GameCatalog.achievements) {
        achProgress[a.id] = (achProgMap[a.id] as num?)?.toInt() ?? 0;
      }

      achClaimed.clear();
      final claimedList = map['ach_c'] as List<dynamic>? ?? [];
      for (final id in claimedList) {
        if (id is String) achClaimed.add(id);
      }

      final today = DateTime.now().toIso8601String().substring(0, 10);
      _lastDailyDate = (map['daily_date'] as String?) ?? '';
      dailyStreak = (map['daily_streak'] as num?)?.toInt() ?? 1;
      dailyBonusAvailable = _lastDailyDate != today;
      return true;
    } catch (e) {
      debugPrint('[GameState] Ошибка чтения облака ВК: $e');
      return false;
    }
  }

  String _encodeToJson() {
    final starsStrMap = <String, int>{};
    final recentKeys = levelStars.keys.toList()..sort();
    final trimmedKeys = recentKeys.length > 100
        ? recentKeys.sublist(recentKeys.length - 100)
        : recentKeys;
    for (final k in trimmedKeys) {
      starsStrMap[k.toString()] = levelStars[k]!;
    }

    final perksMap = <String, int>{};
    perkLevels.forEach((k, v) => perksMap[k.name] = v);

    final boostersMap = <String, int>{};
    boosterInventory.forEach((k, v) => boostersMap[k.name] = v);

    return jsonEncode({
      'coins': coins,
      'tokens': tokens,
      'max_lvl': maxUnlockedLevel,
      'best_endless': bestEndlessWave,
      'tutorial_done': tutorialCompleted,
      'tracksuit': hasTracksuit,
      'black_cat': hasBlackCat,
      'music': musicEnabled,
      'sound': soundEnabled,
      'music_vol': musicVolume,
      'sound_vol': soundVolume,
      'vibro': vibrationEnabled,
      'perks': perksMap,
      'boosters': boostersMap,
      'stars': starsStrMap,
      'ach_p': achProgress,
      'ach_c': achClaimed.toList(),
      'daily_date': _lastDailyDate,
      'daily_streak': dailyStreak,
    });
  }

    Future<void> _saveToLocalPrefs(SharedPreferences prefs) async {
    await prefs.setInt('${_prefix}coins', coins);
    await prefs.setInt('${_prefix}tokens', tokens);
    await prefs.setInt('${_prefix}max_lvl', maxUnlockedLevel);
    await prefs.setInt('${_prefix}best_endless', bestEndlessWave);
    await prefs.setBool('${_prefix}tutorial_done', tutorialCompleted);
    await prefs.setBool('${_prefix}tracksuit', hasTracksuit);
    await prefs.setBool('${_prefix}black_cat', hasBlackCat);
    await prefs.setBool('${_prefix}music', musicEnabled);
    await prefs.setBool('${_prefix}sound', soundEnabled);
    await prefs.setDouble('${_prefix}music_vol', musicVolume);
    await prefs.setDouble('${_prefix}sound_vol', soundVolume);
    await prefs.setBool('${_prefix}vibro', vibrationEnabled);
    await prefs.setString('${_prefix}daily_date', _lastDailyDate);
    await prefs.setInt('${_prefix}daily_streak', dailyStreak);

    for (final p in PerkType.values) {
      await prefs.setInt('${_prefix}perk_${p.name}', perkLevels[p] ?? 0);
    }
    for (final b in BoosterType.values) {
      await prefs.setInt('${_prefix}booster_${b.name}', boosterInventory[b] ?? 0);
    }
    for (final entry in levelStars.entries) {
      await prefs.setInt('${_prefix}stars_${entry.key}', entry.value);
    }
    for (final a in GameCatalog.achievements) {
      await prefs.setInt('${_prefix}ach_p_${a.id}', achProgress[a.id] ?? 0);
      await prefs.setBool('${_prefix}ach_c_${a.id}', achClaimed.contains(a.id));
    }
  }

  Future<void> _saveAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _saveToLocalPrefs(prefs);
      await _vk
          .saveCloudData(_cloudSaveKey, _encodeToJson())
          .timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

    void completeTutorial() {
    if (!tutorialCompleted) {
      tutorialCompleted = true;
      AudioService().setTutorialMute(false);
      _saveAll();
      notifyListeners();
    }
  }


  void activateTutorialFlashlight() {
    flashlightActiveOnCard = true;
    AudioService().playSfx('sfx_flashlight.mp3');
    notifyListeners();
  }

  /// Забрать ежедневный бонус с Ночного таксофона
  Future<void> claimDailyPayphone() async {
    if (!dailyBonusAvailable) return;
    _lastDailyDate = DateTime.now().toIso8601String().substring(0, 10);

    coins += 50 * dailyStreak;
    tokens += 2;
    dailyBonusAvailable = false;
    dailyStreak = (dailyStreak % 7) + 1;

    _incAch('payphone_5', 1);
    AudioService().playSfx('sfx_coins.mp3');
    await _saveAll();
    notifyListeners();
  }

  /// Старт забега с выбранного уровня (или бесконечного режима 101)
  void startRunAtLevel(int level) {
    if (level >= 101) {
      isEndlessMode = true;
      currentLevel = 101;
      endlessWave = 1;
    } else {
      isEndlessMode = false;
      currentLevel = level;
      endlessWave = 1;
    }

    final maxSanityBonus = (perkLevels[PerkType.nerves] ?? 0) * 3;
    sanity = min(100, 85 + maxSanityBonus);
    stamina = 100;
    runEarnedCoins = 0;
    isRunDefeat = false;
    isStageVictory = false;
    usedSecondChance = false;
    sharedInCurrentRun = false;
    flashlightActiveOnCard = false;
    isActionLocked = false;
    pocketArtifacts.clear();
    lastActionFeedback = null;

    _drawCardForLevel(currentLevel);
    AudioService().playSfx('sfx_card_flip.mp3');
    notifyListeners();
  }

  void _drawCardForLevel(int level) {
    flashlightActiveOnCard = false;
    if (isEndlessMode) {
      final isBoss = endlessWave % 5 == 0;
      if (isBoss) {
        final bosses = GameCatalog.encounters.where((c) => c.isBoss).toList();
        currentCard = bosses[_rnd.nextInt(bosses.length)];
      } else {
        final pool = GameCatalog.encounters.where((c) => !c.isBoss).toList();
        EncounterCard next = pool[_rnd.nextInt(pool.length)];
        if (currentCard != null && pool.length > 1 && next.id == currentCard!.id) {
          next = pool[(pool.indexOf(next) + 1) % pool.length];
        }
        currentCard = next;
      }
      return;
    }

    final locIdx = RayonEconomy.getLocationIndex(level);
    final isBoss = RayonEconomy.isBossLevel(level);

    if (isBoss) {
      currentCard = GameCatalog.encounters
          .firstWhere((c) => c.locationIndex == locIdx && c.isBoss);
    } else {
      final pool = GameCatalog.encounters
          .where((c) => c.locationIndex == locIdx && !c.isBoss)
          .toList();
      EncounterCard next = pool[_rnd.nextInt(pool.length)];
      if (currentCard != null && pool.length > 1 && next.id == currentCard!.id) {
        next = pool[(pool.indexOf(next) + 1) % pool.length];
      }
      currentCard = next;
    }
  }

  /// Выполнение одного из 3 действий: Договориться / Втащить / Убежать
    Future<void> performAction(RouteAction action) async {
    if (isActionLocked || isRunDefeat || isStageVictory || currentCard == null) {
      return;
    }
    isActionLocked = true;
    notifyListeners();

    try {
      _vibrate();
      final perkType = action == RouteAction.negotiate
          ? PerkType.speech
          : (action == RouteAction.fight ? PerkType.fist : PerkType.sneakers);

      final chance = RayonEconomy.calculateSuccessChance(
        level: _effectiveDifficultyLevel,
        action: action,
        perkLevel: perkLevels[perkType] ?? 0,
        sanity: sanity,
        stamina: stamina,
        hasTracksuit: hasTracksuit,
        cardId: currentCard!.id,
        isBoss: currentCard!.isBoss,
      );

      final success =
          !tutorialCompleted ? true : (_rnd.nextDouble() <= chance);

      if (action == RouteAction.negotiate) {
        AudioService().playSfx('sfx_talk_mumble.mp3');
      } else if (action == RouteAction.fight) {
        AudioService().playSfx('sfx_fight_bonk.mp3');
      } else {
        AudioService().playSfx('sfx_run_away.mp3');
      }

      await Future.delayed(const Duration(milliseconds: 220));

      if (success) {
        lastActionSuccess = true;
        final baseReward = RayonEconomy.getCoinsReward(
          level: _effectiveDifficultyLevel,
          action: action,
          hasBlackCat: hasBlackCat,
        );
        final reward = isEndlessMode ? (baseReward * 1.25).round() : baseReward;
        coins += reward;
        runEarnedCoins += reward;

        if (action == RouteAction.run) {
          stamina = max(0, stamina - 9);
          lastActionFeedback = 'Убежали! (-9% Сил, +$reward Мел.)';
          _incAch('run_30', 1);
          if (stamina <= 0) {
            await _triggerDefeat();
            return;
          }
        } else if (action == RouteAction.negotiate) {
          lastActionFeedback = 'Договорились! (+$reward Мел.)';
          _incAch('talk_25', 1);
        } else {
          lastActionFeedback = 'Дали отпор! (+$reward Мел.)';
          _incAch('fight_25', 1);
        }

        if (pocketArtifacts.length < 3 && _rnd.nextDouble() < 0.25) {
          final art = GameCatalog
              .artifacts[_rnd.nextInt(GameCatalog.artifacts.length)];
          if (!pocketArtifacts.any((a) => a.id == art.id)) {
            pocketArtifacts.add(art);
            lastActionFeedback = '$lastActionFeedback • Найдено: ${art.name}';
          }
        }

        _incAch('first_step', 1);
        _incAch('coins_500', reward);
        _incAch('coins_5000', reward);
        await _advanceAfterSuccess();
      } else {
        lastActionSuccess = false;
        final diffLvl = _effectiveDifficultyLevel;
        if (action == RouteAction.negotiate) {
          final dmg = 18 + diffLvl ~/ 12;
          sanity = max(0, sanity - dmg);
          lastActionFeedback = 'Не удалось заболтать (-$dmg% Рассудка)';
        } else if (action == RouteAction.fight) {
          final dmg = 20 + diffLvl ~/ 10;
          stamina = max(0, stamina - dmg);
          lastActionFeedback = 'Получили отпор (-$dmg% Сил)';
        } else {
          final dmg = 15 + diffLvl ~/ 12;
          stamina = max(0, stamina - dmg);
          lastActionFeedback = 'Еле унесли ноги (-$dmg% Сил)';
        }

        if (sanity <= 0 || stamina <= 0) {
          await _triggerDefeat();
        } else {
          _drawCardForLevel(currentLevel);
        }
      }
    } finally {
      isActionLocked = false;
      notifyListeners();
    }


    _saveAll();
  }

  /// Применение карманного артефакта забега
  Future<void> usePocketArtifact(PocketArtifact art) async {
    if (isActionLocked || currentCard == null) return;
    isActionLocked = true;
    notifyListeners();

    try {
      pocketArtifacts.removeWhere((a) => a.id == art.id);
      lastActionSuccess = true;

      if (art.id == 'art_shawarma') {
        stamina = min(100, stamina + 25);
        lastActionFeedback = 'Использован: ${art.name} (+25% Сил)';
      } else if (art.id == 'art_valerian') {
        sanity = min(100, sanity + 25);
        lastActionFeedback = 'Использован: ${art.name} (+25% Рассудка)';
      } else {
        lastActionFeedback = 'Применён артефакт: ${art.name}';
      }

      if (currentCard!.isBoss && currentCard!.solveArtifactId == art.id) {
        _incAch('hidden_artifact', 1);
      }

      AudioService().playSfx('sfx_coins.mp3');
      await _advanceAfterSuccess();
    } finally {
      isActionLocked = false;
      notifyListeners();
    }

    _saveAll();
  }

  Future<void> _advanceAfterSuccess() async {
    if (isEndlessMode) {
      if (endlessWave > bestEndlessWave) {
        bestEndlessWave = endlessWave;
      }
      if (endlessWave % 5 == 0) {
        tokens += 2;
        if (endlessWave >= 10) _incAch('hidden_endless_110', 110);
        try {
          await _ads.onRunOrStageFinished().timeout(const Duration(seconds: 2));
        } catch (_) {}
      }
      endlessWave++;
      _drawCardForLevel(101);
      AudioService().playSfx('sfx_card_flip.mp3');
      return;
    }

    final stars = calculateStars();
    final prevStars = levelStars[currentLevel] ?? 0;
    if (stars > prevStars) levelStars[currentLevel] = stars;

    if (currentLevel >= maxUnlockedLevel && currentLevel < 101) {
      maxUnlockedLevel = min(101, currentLevel + 1);
    }

    if (RayonEconomy.isBossLevel(currentLevel)) {
      tokens += 3;
      if (currentLevel == 20) _incAch('boss_1', 1);
      if (currentLevel == 40) _incAch('boss_2', 1);
      if (currentLevel == 60) _incAch('boss_3', 1);
      if (currentLevel == 80) _incAch('boss_4', 1);
      if (currentLevel == 100) _incAch('boss_5', 1);
      if (sanity >= 100) _incAch('hidden_iron_nerves', 1);

      isStageVictory = true;
      AudioService().playSfx('sfx_win.mp3');
      try {
        await _ads.onRunOrStageFinished().timeout(const Duration(seconds: 2));
      } catch (_) {}
    } else {
      currentLevel++;
      _drawCardForLevel(currentLevel);
      AudioService().playSfx('sfx_card_flip.mp3');
    }
  }

  Future<void> _triggerDefeat() async {
    isRunDefeat = true;
    final loc = activeLocationIndex + 1;
    if (sanity <= 0) {
      if (loc == 4) _incAch('hidden_enot', 1);
            defeatReason = loc == 4
          ? 'Клоун у чёртова колеса переиграл вас в наперстки, и вы ушли жить в лес к енотам!'
          : 'Теневой перекуп так качественно заболтал вас, что вы купили три банки вчерашнего воздуха и устроились к нему стажёром!';
    } else {
      if (loc == 2) _incAch('hidden_sneakers', 1);
      defeatReason =
          'Вы так резво убегали по району 90-х, что устали, уснули на лавочке и проснулись без кроссовок Абибас!';
    }
    AudioService().playSfx('sfx_lose.mp3');
    try {
      await _ads.onRunOrStageFinished().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  int calculateStars() {
    final avg = (sanity + stamina) / 2;
    if (avg >= 75) return 3;
    if (avg >= 45) return 2;
    return 1;
  }

  /// Использование или мгновенная покупка тактического бустера
  Future<void> useOrBuyBooster(BoosterItem booster) async {
    if (isActionLocked || isRunDefeat || isStageVictory) return;

    final stock = boosterInventory[booster.type] ?? 0;
    if (stock > 0) {
      boosterInventory[booster.type] = stock - 1;
      await _applyBooster(booster.type);
      _saveAll();
      notifyListeners();
      return;
    }

    purchasingProductId = booster.id;
    notifyListeners();

    bool ok = false;
    try {
      ok = await _store
          .purchaseProduct(booster.id)
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
    } catch (_) {
      ok = false;
    } finally {
      purchasingProductId = null;
    }

    if (ok) {
      await _applyBooster(booster.type);
      _saveAll();
    }
    notifyListeners();
  }

  Future<void> _applyBooster(BoosterType type) async {
    switch (type) {
      case BoosterType.flashlight:
        flashlightActiveOnCard = true;
        AudioService().playSfx('sfx_flashlight.mp3');
        break;
      case BoosterType.garlic:
        _incAch('garlic_10', 1);
        AudioService().playSfx('sfx_garlic.mp3');
        await _advanceAfterSuccess();
        break;
      case BoosterType.tarhun:
        sanity = min(100, sanity + 40);
        stamina = min(100, stamina + 40);
        _incAch('tarhun_10', 1);
        AudioService().playSfx('sfx_tarhun.mp3');
        break;
    }
  }

  Future<bool> buyBoosterWithTokens(BoosterItem booster) async {
    if (tokens < booster.priceTokens) return false;
    tokens -= booster.priceTokens;
    boosterInventory[booster.type] = (boosterInventory[booster.type] ?? 0) + 1;
    _saveAll();
    notifyListeners();
    return true;
  }

  Future<bool> buyShopBundle(ShopBundle bundle) async {
    purchasingProductId = bundle.id;
    notifyListeners();

    bool ok = false;
    try {
      ok = await _store
          .purchaseProduct(bundle.id)
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
    } catch (_) {
      ok = false;
    } finally {
      purchasingProductId = null;
    }

    if (ok) {
      tokens += bundle.rewardTokens;
      bundle.rewardBoosters.forEach((k, v) {
        boosterInventory[k] = (boosterInventory[k] ?? 0) + v;
      });
      if (bundle.unlocksTracksuit) hasTracksuit = true;
      if (bundle.unlocksBlackCat) hasBlackCat = true;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      _saveAll();
    }
    notifyListeners();
    return ok;
  }

  Future<void> upgradePerk(PerkType perk) async {
    final currentLvl = perkLevels[perk] ?? 0;
    if (currentLvl >= 20) return;
    final cost = RayonEconomy.getPerkUpgradeCost(currentLvl);
    if (coins < cost) return;

    coins -= cost;
    perkLevels[perk] = currentLvl + 1;
    _incAch('perks_10', 1);
    AudioService().playSfx('sfx_coins.mp3');
    _saveAll();
    notifyListeners();
  }

    Future<bool> reviveOnBenchWithAd() async {
    if (usedSecondChance) return false;
    final ok = await _ads.showRewarded('revive_bench_$currentLevel');
    if (ok) {
      usedSecondChance = true;
      isRunDefeat = false;
      sanity = max(50, sanity);
      stamina = max(50, stamina);
      lastActionSuccess = true;
      lastActionFeedback = 'Очнулись на лавочке! Шкалы восстановлены до 50%';
      _drawCardForLevel(currentLevel);
      notifyListeners();
      _saveAll();
    }
    return ok;
  }


  Future<void> doubleCoinsWithAd() async {
    final ok = await _ads.showRewarded('double_coins_$currentLevel');
    if (ok) {
      coins += runEarnedCoins;
      runEarnedCoins *= 2;
      _saveAll();
      notifyListeners();
    }
  }

  Future<void> earnTokenWithAd() async {
    final ok = await _ads.showRewarded('free_token_shop');
    if (ok) {
      tokens += 2;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      _saveAll();
      notifyListeners();
    }
  }

  Future<bool> shareVictoryToVkWall() async {
    if (sharedInCurrentRun) return false;
    final ok = await _vk.shareOnWall(
        level: currentLevel, isVictory: true, coins: runEarnedCoins);
    if (ok) {
      sharedInCurrentRun = true;
      tokens += 1;
      _saveAll();
      notifyListeners();
    }
    return ok;
  }

  Future<bool> shareDefeatToVkWall() async {
    if (sharedInCurrentRun) return false;
    final ok = await _vk.shareOnWall(
      level: currentLevel,
      isVictory: false,
      coins: runEarnedCoins,
      defeatReason: defeatReason,
    );
    if (ok) {
      sharedInCurrentRun = true;
      tokens += 1;
      _saveAll();
      notifyListeners();
    }
    return ok;
  }

  void _incAch(String id, int delta) {
    final ach = GameCatalog.achievements.firstWhere((a) => a.id == id);
    final cur = achProgress[id] ?? 0;
    if (cur < ach.target) {
      achProgress[id] = min(ach.target, cur + delta);
    }
  }

  Future<void> claimAchievement(AchievementItem ach) async {
    if ((achProgress[ach.id] ?? 0) >= ach.target &&
        !achClaimed.contains(ach.id)) {
      achClaimed.add(ach.id);
      tokens += ach.rewardTokens;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      _saveAll();
      notifyListeners();
    }
  }

  int get unclaimedAchievementsCount => GameCatalog.achievements
      .where((a) =>
          (achProgress[a.id] ?? 0) >= a.target && !achClaimed.contains(a.id))
      .length;

  void setMusicVolume(double v) {
    musicVolume = v.clamp(0.0, 1.0);
    musicEnabled = musicVolume > 0.01;
    AudioService().setMusicVolume(musicVolume);
    _saveAll();
    notifyListeners();
  }

  void setSoundVolume(double v) {
    soundVolume = v.clamp(0.0, 1.0);
    soundEnabled = soundVolume > 0.01;
    AudioService().setSoundVolume(soundVolume);
    _saveAll();
    notifyListeners();
  }

  void toggleMusic(bool v) {
    musicEnabled = v;
    AudioService().setMusicEnabled(v);
    _saveAll();
    notifyListeners();
  }

  void toggleSound(bool v) {
    soundEnabled = v;
    AudioService().setSoundEnabled(v);
    _saveAll();
    notifyListeners();
  }

  void toggleVibration(bool v) {
    vibrationEnabled = v;
    _saveAll();
    notifyListeners();
  }

  void _vibrate() {
    if (!vibrationEnabled) return;
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  void openVkGroup() {
  if (kIsWeb) {
    openVkGroupUrl(vkGroupUrl);
    return;
  }
  final uri = Uri.parse(vkGroupUrl);
  launchUrl(uri, mode: LaunchMode.externalApplication);
}


  Future<void> openPrivacyPolicy() async {
    final uri = Uri.parse(vkGroupUrl);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
