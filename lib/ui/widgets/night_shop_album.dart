import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/platform_store.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';

Widget _buildAssetIcon(String assetPath, String fallbackEmoji, double size) {
  return Image.asset(
    assetPath,
    width: size,
    height: size,
    fit: BoxFit.contain,
    errorBuilder: (_, __, ___) => Text(
      fallbackEmoji,
      style: TextStyle(fontSize: size * 0.8),
    ),
  );
}

/// 1. МАГАЗИН («ЛАВКА ПЕРЕКУПА» — в ВК покупки строго в голосах, с .webp иконками)
class ShopSubmenuDialog extends StatelessWidget {
  const ShopSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();

    return AdaptiveDialogBox(
      title: '🛒 Лавка перекупа',
      content: DefaultTabController(
        length: 2,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _currencyChip('assets/images/ui/currency_coins.webp', '🪙', '${state.coins} Мел.'),
                const SizedBox(width: 8),
                _currencyChip('assets/images/ui/currency_token.webp', '🚇', '${state.tokens} Жет.'),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 32,
              child: TabBar(
                indicator: BoxDecoration(color: const Color(0xFF2E6F40), borderRadius: BorderRadius.circular(8)),
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFFB0BEC5),
                labelStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                tabs: const [Tab(text: 'Бустеры'), Tab(text: 'Наборы')],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                children: [
                  // Вкладка 1: Разовые бустеры (за Жетоны на метро или за Голоса ВК / Рубли / Яны)
                  ListView.separated(
                    itemCount: GameCatalog.boosters.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      if (idx == GameCatalog.boosters.length) {
                        return SizedBox(
                          width: double.infinity,
                          height: 36,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B6CB0),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () => state.earnTokenWithAd(),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '🎬 Посмотреть ролик (+2 Жетона на метро)',
                                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ),
                        );
                      }

                      final b = GameCatalog.boosters[idx];
                      final count = state.boosterInventory[b.type] ?? 0;
                      final platformPrice = PlatformStoreService.formatBoosterPrice(b);
                      final isBuying = state.purchasingProductId == b.id;

                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141A20),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF2E3B47)),
                        ),
                        child: Row(
                          children: [
                            _buildAssetIcon(b.assetPath, b.emoji, 32),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${b.name} (в запасе: $count)',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                                  Text(
                                    b.desc,
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Column(
                              children: [
                                SizedBox(
                                  height: 25,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF455A64),
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: state.tokens >= b.priceTokens ? () => state.buyBoosterWithTokens(b) : null,
                                    child: Text('${b.priceTokens} Жет.', style: const TextStyle(fontSize: 10.5, color: Colors.white)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 25,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFD9822B),
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                    ),
                                    onPressed: isBuying ? null : () => state.useOrBuyBooster(b),
                                    child: Text(
                                      platformPrice,
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                                    // Вкладка 2: Пакеты и постоянные улучшения (в ВК строго в голосах)
                  ListView.separated(
                    itemCount: GameCatalog.bundles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final bundle = GameCatalog.bundles[idx];
                      final isOwned = (bundle.unlocksTracksuit && state.hasTracksuit && bundle.rewardTokens == 0) ||
                          (bundle.unlocksBlackCat && state.hasBlackCat);
                      final priceText = PlatformStoreService.formatBundlePrice(bundle);
                      final isBuying = state.purchasingProductId == bundle.id;

                      return Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF141A20),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF2E3B47)),
                        ),
                        child: Row(
                          children: [
                            _buildAssetIcon(bundle.assetPath, bundle.emoji, 34),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bundle.title,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                                  Text(
                                    bundle.subtitle,
                                    style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            SizedBox(
                              height: 30,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isOwned ? Colors.grey : const Color(0xFF2E6F40),
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                ),
                                onPressed: (isOwned || isBuying) ? null : () => state.buyShopBundle(bundle),
                                child: Text(
                                  isOwned ? 'Куплено' : priceText,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _currencyChip(String assetPath, String fallbackEmoji, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: const Color(0xFF141A20), borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAssetIcon(assetPath, fallbackEmoji, 15),
            const SizedBox(width: 4),
            Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F))),
          ],
        ),
      );
}

/// 2. АРСЕНАЛ (Постоянная прокачка 4 перков за Мелочь с .webp иконками)
class ArsenalSubmenuDialog extends StatelessWidget {
  const ArsenalSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    const perksMeta = [
      (PerkType.sneakers, 'assets/images/ui/perk_abibas.webp', '👟', 'Кроссовки Абибас', '+2.5% к шансу убежать'),
      (PerkType.nerves, 'assets/images/ui/icon_sanity.webp', '🧠', 'Железные нервы', '+3 к стартовому Рассудку'),
      (PerkType.fist, 'assets/images/ui/perk_fist.webp', '🥊', 'Кулак из 90-х', '+2.5% к шансу втащить'),
      (PerkType.speech, 'assets/images/ui/perk_speech.webp', '🗣️', 'Подвешенный язык', '+2.5% к шансу договориться'),
    ];

    return AdaptiveDialogBox(
      title: '👟 Арсенал (Мелочь: ${state.coins})',
      content: ListView.separated(
        shrinkWrap: true,
        itemCount: perksMeta.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, idx) {
          final item = perksMeta[idx];
          final lvl = state.perkLevels[item.$1] ?? 0;
          final cost = RayonEconomy.getPerkUpgradeCost(lvl);

          return Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF141A20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2E3B47)),
            ),
            child: Row(
              children: [
                _buildAssetIcon(item.$2, item.$3, 30),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.$4} (Ур. $lvl/20)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                      Text(
                        item.$5,
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5)),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD9822B),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: (lvl < 20 && state.coins >= cost) ? () => state.upgradePerk(item.$1) : null,
                    child: Text(
                      lvl >= 20 ? 'МАКС' : '$cost Мел.',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// 3. АЛЬБОМ ДОСТИЖЕНИЙ (15 основных + 7 скрытых с выдачей Жетонов на метро)
class AlbumSubmenuDialog extends StatelessWidget {
  const AlbumSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final doneCount = GameCatalog.achievements.where((a) => (state.achProgress[a.id] ?? 0) >= a.target).length;

    return AdaptiveDialogBox(
      title: '📖 Альбом района ($doneCount/${GameCatalog.achievements.length})',
      content: ListView.separated(
        itemCount: GameCatalog.achievements.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, idx) {
          final ach = GameCatalog.achievements[idx];
          final prog = state.achProgress[ach.id] ?? 0;
          final completed = prog >= ach.target;
          final claimed = state.achClaimed.contains(ach.id);
          final hiddenLock = ach.isHidden && !completed;

          return Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: claimed ? const Color(0xFF1B3B2B) : const Color(0xFF141A20),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: completed ? const Color(0xFF69F0AE) : const Color(0xFF2E3B47)),
            ),
            child: Row(
              children: [
                if (hiddenLock)
                  const Text('❓', style: TextStyle(fontSize: 20))
                else
                  _buildAssetIcon('assets/images/ui/album_book.webp', completed ? '🏅' : '📋', 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hiddenLock ? 'Тайная байка района' : ach.title,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                                            Text(
                        hiddenLock ? 'Выполните секретное условие в темноте...' : ach.desc,
                        style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                if (claimed)
                  const Text('ОК', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF69F0AE)))
                else if (completed)
                  SizedBox(
                    height: 26,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD9822B),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => state.claimAchievement(ach),
                      child: Text('+${ach.rewardTokens} Жет.', style: const TextStyle(fontSize: 10.5, color: Colors.white)),
                    ),
                  )
                else
                  Text('+${ach.rewardTokens} Жет.', style: const TextStyle(fontSize: 10.5, color: Color(0xFF90A4AE))),
              ],
            ),
          );
        },
      ),
    );
  }
}
