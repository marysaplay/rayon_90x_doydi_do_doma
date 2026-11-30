import 'dart:convert';
import 'dart:math';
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
import '../core/services/vk_social_service.dart';

class GameState extends ChangeNotifier {
  final PlatformStoreService _store = PlatformStoreService();
  final AdsService _ads = AdsService();
  final VkSocialService _vk = VkSocialService();
  final Random _rnd = Random();

  static const String _cloudSaveKey = 'rayon90_progress_v1';

  VkUserProfile? vkProfile;

  // Валюты и прогресс
  int coins = 100; // Мелочь
  int tokens = 8; // Жетоны на метро
  int maxUnlockedLevel = 1;
  Map<int, int> levelStars = {};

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

  // Настройки
  bool musicEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;

  // Состояние активного забега
  int currentLevel = 1;
  int sanity = 100; // 🧠 Рассудок (0..100)
  int stamina = 100; // 👟 Выносливость (0..100)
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

  String get _prefix => vkProfile != null ? 'rayon_vk_${vkProfile!.id}_' : 'rayon_guest_';

  Future<void> init() async {
    vkProfile = await _vk.initAndAuthVk();
    await _loadAll();
    await AudioService().init(music: musicEnabled, sound: soundEnabled);
    notifyListeners();
  }

  Future<void> loginWithVk() async {
    vkProfile = await _vk.initAndAuthVk();
    await _loadAll();
    notifyListeners();
  }

  Future<void> _loadAll() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Пробуем загрузить сохранение из облака ВКонтакте (не пропадает после очистки кэша)
    final cloudJson = await _vk.loadCloudData(_cloudSaveKey);
    if (cloudJson != null && _restoreFromJson(cloudJson)) {
      await _saveToLocalPrefs(prefs);
      if (DateTime.now().hour == 0) _incAch('hidden_midnight', 1);
      return;
    }

    // 2. Фолбэк на локальные сохранения (если первый запуск или тест вне ВК)
    coins = prefs.getInt('${_prefix}coins') ?? 100;
    tokens = prefs.getInt('${_prefix}tokens') ?? 8;
    maxUnlockedLevel = prefs.getInt('${_prefix}max_lvl') ?? 1;
    hasTracksuit = prefs.getBool('${_prefix}tracksuit') ?? false;
    hasBlackCat = prefs.getBool('${_prefix}black_cat') ?? false;
    musicEnabled = prefs.getBool('${_prefix}music') ?? true;
    soundEnabled = prefs.getBool('${_prefix}sound') ?? true;
    vibrationEnabled = prefs.getBool('${_prefix}vibro') ?? true;

    for (final p in PerkType.values) {
      perkLevels[p] = prefs.getInt('${_prefix}perk_${p.name}') ?? 0;
    }
    for (final b in BoosterType.values) {
      boosterInventory[b] = prefs.getInt('${_prefix}booster_${b.name}') ?? 1;
    }

    levelStars.clear();
    for (int i = 1; i <= 150; i++) {
      final s = prefs.getInt('${_prefix}stars_$i');
      if (s != null) levelStars[i] = s;
    }

    achProgress.clear();
    achClaimed.clear();
    for (final a in GameCatalog.achievements) {
      achProgress[a.id] = prefs.getInt('${_prefix}ach_p_${a.id}') ?? 0;
      if (prefs.getBool('${_prefix}ach_c_${a.id}') ?? false) achClaimed.add(a.id);
    }

    // Проверка ежедневного таксофона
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
      hasTracksuit = (map['tracksuit'] as bool?) ?? false;
      hasBlackCat = (map['black_cat'] as bool?) ?? false;
      musicEnabled = (map['music'] as bool?) ?? true;
      soundEnabled = (map['sound'] as bool?) ?? true;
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
    // Ограничиваем количество сохраняемых звёзд последними 150 уровнями,
    // чтобы строка гарантированно укладывалась в лимит VK Storage (4096 байт)
    final starsStrMap = <String, int>{};
    final recentKeys = levelStars.keys.toList()..sort();
    final trimmedKeys = recentKeys.length > 150 ? recentKeys.sublist(recentKeys.length - 150) : recentKeys;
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
      'tracksuit': hasTracksuit,
      'black_cat': hasBlackCat,
      'music': musicEnabled,
      'sound': soundEnabled,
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
    await prefs.setBool('${_prefix}tracksuit', hasTracksuit);
    await prefs.setBool('${_prefix}black_cat', hasBlackCat);
    await prefs.setBool('${_prefix}music', musicEnabled);
    await prefs.setBool('${_prefix}sound', soundEnabled);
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
    final prefs = await SharedPreferences.getInstance();
    await _saveToLocalPrefs(prefs);
    // Дублируем сохранение в облако ВКонтакте (VK Storage)
    await _vk.saveCloudData(_cloudSaveKey, _encodeToJson());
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
    AudioService().playSfx('sfx_payphone.mp3');
    await _saveAll();
    notifyListeners();
  }

    /// Старт забега с выбранного уровня
  void startRunAtLevel(int level) {
    currentLevel = level;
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

    _drawCardForLevel(level);
    AudioService().playSfx('sfx_card_flip.mp3');
    notifyListeners();
  }

  void _drawCardForLevel(int level) {
    flashlightActiveOnCard = false;
    final locIdx = RayonEconomy.getLocationIndex(level);
    final isBoss = RayonEconomy.isBossLevel(level);

    if (isBoss) {
      if (level <= 100) {
        currentCard = GameCatalog.encounters.firstWhere((c) => c.locationIndex == locIdx && c.isBoss);
      } else {
        final bosses = GameCatalog.encounters.where((c) => c.isBoss).toList();
        currentCard = bosses[_rnd.nextInt(bosses.length)];
      }
    } else {
      final pool = GameCatalog.encounters.where((c) => c.locationIndex == locIdx && !c.isBoss).toList();
      EncounterCard next = pool[_rnd.nextInt(pool.length)];
      if (currentCard != null && pool.length > 1 && next.id == currentCard!.id) {
        next = pool[(pool.indexOf(next) + 1) % pool.length];
      }
      currentCard = next;
    }
  }

  /// Выполнение одного из 3 действий: Договориться / Втащить / Убежать
  Future<void> performAction(RouteAction action) async {
    if (isActionLocked || isRunDefeat || isStageVictory || currentCard == null) return;
    isActionLocked = true;
    notifyListeners();

    _vibrate();
    final perkType = action == RouteAction.negotiate
        ? PerkType.speech
        : (action == RouteAction.fight ? PerkType.fist : PerkType.sneakers);

    final chance = RayonEconomy.calculateSuccessChance(
      level: currentLevel,
      action: action,
      perkLevel: perkLevels[perkType] ?? 0,
      sanity: sanity,
      stamina: stamina,
      hasTracksuit: hasTracksuit,
    );

    final success = _rnd.nextDouble() <= chance;

    if (action == RouteAction.negotiate) {
      AudioService().playSfx('sfx_talk_mumble.mp3');
    } else if (action == RouteAction.fight) {
      AudioService().playSfx('sfx_fight_bonk.mp3');
    } else {
      AudioService().playSfx('sfx_run_away.mp3');
    }

    await Future.delayed(const Duration(milliseconds: 280));

    if (success) {
      final reward = RayonEconomy.getCoinsReward(
        level: currentLevel,
        action: action,
        hasBlackCat: hasBlackCat,
      );
      coins += reward;
      runEarnedCoins += reward;

      if (action == RouteAction.run) {
        stamina = max(5, stamina - 7);
        _incAch('run_30', 1);
      } else if (action == RouteAction.negotiate) {
        _incAch('talk_25', 1);
      } else {
        _incAch('fight_25', 1);
      }

      // Шанс найти карманный артефакт (25%)
      if (pocketArtifacts.length < 3 && _rnd.nextDouble() < 0.25) {
        final art = GameCatalog.artifacts[_rnd.nextInt(GameCatalog.artifacts.length)];
        if (!pocketArtifacts.any((a) => a.id == art.id)) {
          pocketArtifacts.add(art);
        }
      }

      _incAch('first_step', 1);
      _incAch('coins_500', reward);
      _incAch('coins_5000', reward);
      await _advanceAfterSuccess();
    } else {
      // Провал проверки
      if (action == RouteAction.negotiate) {
        sanity = max(0, sanity - (18 + currentLevel ~/ 12));
      } else {
        stamina = max(0, stamina - (20 + currentLevel ~/ 10));
      }

      if (sanity <= 0 || stamina <= 0) {
        await _triggerDefeat();
      } else {
        _drawCardForLevel(currentLevel);
      }
    }

    isActionLocked = false;
    await _saveAll();
    notifyListeners();
  }

  /// Применение карманного артефакта забега
  Future<void> usePocketArtifact(PocketArtifact art) async {
    if (isActionLocked || currentCard == null) return;
    pocketArtifacts.removeWhere((a) => a.id == art.id);

    if (art.id == 'art_shawarma') {
      stamina = min(100, stamina + 25);
    } else if (art.id == 'art_valerian') {
      sanity = min(100, sanity + 25);
    }

    if (currentCard!.isBoss && currentCard!.solveArtifactId == art.id) {
      _incAch('hidden_artifact', 1);
    }

    AudioService().playSfx('sfx_coins.mp3');
    await _advanceAfterSuccess();
    await _saveAll();
    notifyListeners();
  }

  Future<void> _advanceAfterSuccess() async {
    final stars = calculateStars();
    final prevStars = levelStars[currentLevel] ?? 0;
    if (stars > prevStars) levelStars[currentLevel] = stars;

    if (currentLevel >= maxUnlockedLevel) {
      maxUnlockedLevel = currentLevel + 1;
    }

    // Отсчитываем каждый пройденный уровень: межстраничная реклама сработает ровно раз в 3 уровня (или раз в 10 мин)
    await _ads.onRunOrStageFinished();

    // Если победили Босса (20, 40, 60, 80, 100 или 110, 120...) — открываем подменю Победы
    if (RayonEconomy.isBossLevel(currentLevel)) {
      tokens += 3;
      if (currentLevel == 20) _incAch('boss_1', 1);
      if (currentLevel == 40) _incAch('boss_2', 1);
      if (currentLevel == 60) _incAch('boss_3', 1);
      if (currentLevel == 80) _incAch('boss_4', 1);
      if (currentLevel == 100) _incAch('boss_5', 1);
      if (currentLevel >= 110) _incAch('hidden_endless_110', currentLevel);
      if (sanity >= 100) _incAch('hidden_iron_nerves', 1);

      isStageVictory = true;
      AudioService().playSfx('sfx_win.mp3');
    } else {
      currentLevel++;
      _drawCardForLevel(currentLevel);
      AudioService().playSfx('sfx_card_flip.mp3');
    }
  }

  Future<void> _triggerDefeat() async {
    isRunDefeat = true;
    final loc = RayonEconomy.getLocationIndex(currentLevel);
    if (sanity <= 0) {
      if (loc == 4) _incAch('hidden_enot', 1);
      defeatReason = loc == 4
          ? 'Клоун у чёртова колеса переиграл вас в наперстки, и вы ушли жить в лес к енотам!'
          : 'Теневой перекуп так качественно заболтал вас, что вы купили три банки вчерашнего воздуха и устроились к нему стажёром!';
    } else {
      if (loc == 2) _incAch('hidden_sneakers', 1);
      defeatReason = 'Вы так резво убегали по району 90-х, что устали, уснули на лавочке и проснулись без кроссовок Абибас!';
    }
    AudioService().playSfx('sfx_lose.mp3');
    await _ads.onRunOrStageFinished();
  }

  int calculateStars() {
    final avg = (sanity + stamina) / 2;
    if (avg >= 75) return 3;
    if (avg >= 45) return 2;
    return 1;
  }

  /// Использование или мгновенная покупка тактического бустера (с ценой на кнопке)
  Future<void> useOrBuyBooster(BoosterItem booster) async {
    if (isActionLocked || isRunDefeat || isStageVictory) return;

    final stock = boosterInventory[booster.type] ?? 0;
    if (stock > 0) {
      boosterInventory[booster.type] = stock - 1;
      await _applyBooster(booster.type);
      await _saveAll();
      notifyListeners();
      return;
    }

    // Покупка через магазин платформы (VK голоса / Рубли / Яны)
    purchasingProductId = booster.id;
    notifyListeners();

    final ok = await _store.purchaseProduct(booster.id);
    purchasingProductId = null;

    if (ok) {
      await _applyBooster(booster.type);
      await _saveAll();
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
    await _saveAll();
    notifyListeners();
    return true;
  }

  Future<bool> buyShopBundle(ShopBundle bundle) async {
    purchasingProductId = bundle.id;
    notifyListeners();

    final ok = await _store.purchaseProduct(bundle.id);
    purchasingProductId = null;

    if (ok) {
      tokens += bundle.rewardTokens;
      bundle.rewardBoosters.forEach((k, v) {
        boosterInventory[k] = (boosterInventory[k] ?? 0) + v;
      });
      if (bundle.unlocksTracksuit) hasTracksuit = true;
      if (bundle.unlocksBlackCat) hasBlackCat = true;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      await _saveAll();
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
    await _saveAll();
    notifyListeners();
  }

    /// Второй шанс за Rewarded-рекламу при поражении
  Future<bool> reviveOnBenchWithAd() async {
    if (usedSecondChance) return false;
    final ok = await _ads.showRewarded('revive_bench_$currentLevel');
    if (ok) {
      usedSecondChance = true;
      isRunDefeat = false;
      sanity = max(50, sanity);
      stamina = max(50, stamina);
      _drawCardForLevel(currentLevel);
      notifyListeners();
    }
    return ok;
  }

  Future<void> doubleCoinsWithAd() async {
    final ok = await _ads.showRewarded('double_coins_$currentLevel');
    if (ok) {
      coins += runEarnedCoins;
      runEarnedCoins *= 2;
      await _saveAll();
      notifyListeners();
    }
  }

  Future<void> earnTokenWithAd() async {
    final ok = await _ads.showRewarded('free_token_shop');
    if (ok) {
      tokens += 2;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      await _saveAll();
      notifyListeners();
    }
  }

  Future<bool> shareVictoryToVkWall() async {
    if (sharedInCurrentRun) return false;
    final ok = await _vk.shareOnWall(level: currentLevel, isVictory: true, coins: runEarnedCoins);
    if (ok) {
      sharedInCurrentRun = true;
      tokens += 1;
      await _saveAll();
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
      await _saveAll();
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
    if ((achProgress[ach.id] ?? 0) >= ach.target && !achClaimed.contains(ach.id)) {
      achClaimed.add(ach.id);
      tokens += ach.rewardTokens;
      if (tokens >= 30) _incAch('hidden_rich_tokens', tokens);
      await _saveAll();
      notifyListeners();
    }
  }

  int get unclaimedAchievementsCount => GameCatalog.achievements
      .where((a) => (achProgress[a.id] ?? 0) >= a.target && !achClaimed.contains(a.id))
      .length;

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

  Future<void> openPrivacyPolicy() async {
    final uri = Uri.parse('https://vk.com');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}
