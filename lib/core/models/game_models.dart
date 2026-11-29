enum AppPlatform { vk, rustore, yandex }

enum RouteAction { negotiate, fight, run }

enum BoosterType { flashlight, garlic, tarhun }

enum PerkType { sneakers, nerves, fist, speech }

class EncounterCard {
  final String id;
  final int locationIndex; // 1..5
  final String name;
  final String emoji;
  final String assetPath;
  final String replica;
  final String negotiateText;
  final String fightText;
  final String runText;
  final bool isBoss;
  final String? solveArtifactId; // Артефакт, решающий встречу автоматически

  const EncounterCard({
    required this.id,
    required this.locationIndex,
    required this.name,
    required this.emoji,
    required this.assetPath,
    required this.replica,
    required this.negotiateText,
    required this.fightText,
    required this.runText,
    this.isBoss = false,
    this.solveArtifactId,
  });
}

class PocketArtifact {
  final String id;
  final String name;
  final String emoji;
  final String assetPath; // Путь к .webp (например: assets/images/items/art_shawarma.webp)
  final String desc;

  const PocketArtifact({
    required this.id,
    required this.name,
    required this.emoji,
    required this.assetPath,
    required this.desc,
  });
}

class BoosterItem {
  final BoosterType type;
  final String id;
  final String name;
  final String emoji;
  final String assetPath; // Путь к .webp (например: assets/images/items/booster_garlic.webp)
  final String desc;
  final int priceTokens;
  final int priceVkVoices;
  final int priceRub;
  final int priceYans;

  const BoosterItem({
    required this.type,
    required this.id,
    required this.name,
    required this.emoji,
    required this.assetPath,
    required this.desc,
    required this.priceTokens,
    required this.priceVkVoices,
    required this.priceRub,
    required this.priceYans,
  });
}

class ShopBundle {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final String assetPath; // Путь к .webp иконке набора
  final int priceVkVoices;
  final int priceRub;
  final int priceYans;
  final int rewardTokens;
  final Map<BoosterType, int> rewardBoosters;
  final bool unlocksTracksuit;
  final bool unlocksBlackCat;

  const ShopBundle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.assetPath,
    required this.priceVkVoices,
    required this.priceRub,
    required this.priceYans,
    this.rewardTokens = 0,
    this.rewardBoosters = const {},
    this.unlocksTracksuit = false,
    this.unlocksBlackCat = false,
  });
}

class AchievementItem {
  final String id;
  final String title;
  final String desc;
  final int target;
  final int rewardTokens;
  final bool isHidden;

  const AchievementItem({
    required this.id,
    required this.title,
    required this.desc,
    required this.target,
    required this.rewardTokens,
    this.isHidden = false,
  });
}
