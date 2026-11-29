import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/platform_store.dart';
import '../../core/services/vk_social_service.dart';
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

/// 1. ПОДМЕНЮ ПАУЗЫ
class PauseSubmenuDialog extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback onExitToMenu;

  const PauseSubmenuDialog({super.key, required this.onRestart, required this.onExitToMenu});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    return AdaptiveDialogBox(
      title: '⏸ Шаг ${state.currentLevel} • Передышка',
      onClose: () => Navigator.of(context).pop(),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _switchRow('Музыка перехода', state.musicEnabled, state.toggleMusic),
          _switchRow('Звуки шагов и потасовок', state.soundEnabled, state.toggleSound),
          const SizedBox(height: 10),
          _compactBtn('▶ Продолжить маршрут', const Color(0xFF2E6F40), () => Navigator.of(context).pop()),
          const SizedBox(height: 6),
          _compactBtn('🔄 Заново', const Color(0xFFD9822B), () {
            Navigator.of(context).pop();
            onRestart();
          }),
          const SizedBox(height: 6),
          _compactBtn('🏠 Назад в меню', const Color(0xFFC94A4A), () {
            Navigator.of(context).pop();
            onExitToMenu();
          }),
        ],
      ),
    );
  }
}

/// 2. ПОДМЕНЮ ПОБЕДЫ
class VictorySubmenuDialog extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onExitToMenu;

  const VictorySubmenuDialog({super.key, required this.onNext, required this.onExitToMenu});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final stars = state.calculateStars();
    final nextLvl = state.currentLevel + 1;
    final isVk = VkSocialService().isVkPlatform;

    return AdaptiveDialogBox(
      title: state.currentLevel == 100 ? '🏆 Вы дошли до дома!' : '🎉 Этап пройден (Шаг ${state.currentLevel})!',
      onClose: onExitToMenu,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('★' * stars + '☆' * (3 - stars), style: const TextStyle(fontSize: 26, color: Color(0xFFFFD54F), height: 1.1)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAssetIcon('assets/images/ui/currency_coins.webp', '🪙', 16),
              const SizedBox(width: 4),
              Text('Добыто в карманах: ${state.runEarnedCoins} Мелочи',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
            ],
          ),
          Text('Нервы: ${state.sanity}% • Силы: ${state.stamina}%',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFB0BEC5))),
          const SizedBox(height: 10),
          if (state.runEarnedCoins > 0) ...[
            _compactBtn('🎬 Порыться в карманах (x2 Мелочи)', const Color(0xFFD9822B), () => state.doubleCoinsWithAd()),
            const SizedBox(height: 6),
          ],
          if (isVk) ...[
            _compactBtn(
              state.sharedInCurrentRun ? '✅ Опубликовано в ВК' : '📢 Поделиться на стене ВК (+1 Жетон)',
              state.sharedInCurrentRun ? Colors.grey : const Color(0xFF4A76A8),
              state.sharedInCurrentRun ? null : () => state.shareVictoryToVkWall(),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                flex: 4,
                child: _compactBtn('🏠 В меню', const Color(0xFF455A64), () {
                  Navigator.of(context).pop();
                  onExitToMenu();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: _compactBtn(nextLvl == 101 ? '∞ Ночной дозор' : '▶ Дальше (Шаг $nextLvl)', const Color(0xFF2E6F40), () {
                  Navigator.of(context).pop();
                  onNext();
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 3. ПОДМЕНЮ ПОРАЖЕНИЯ
class DefeatSubmenuDialog extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback onExitToMenu;

  const DefeatSubmenuDialog({super.key, required this.onRestart, required this.onExitToMenu});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final isVk = VkSocialService().isVkPlatform;

    return AdaptiveDialogBox(
      title: '💀 Маршрут прерван (Шаг ${state.currentLevel})',
      onClose: onExitToMenu,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAssetIcon(
                state.sanity <= 0 ? 'assets/images/ui/icon_sanity.webp' : 'assets/images/ui/icon_stamina.webp',
                state.sanity <= 0 ? '🧠' : '👟',
                18,
              ),
              const SizedBox(width: 6),
              Text(
                state.sanity <= 0 ? 'Рассудок покинул чат!' : 'Ноги подкосились!',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFFFF8A80)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF141A20),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF37474F)),
            ),
            child: Text(
              state.defeatReason,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFCFD8DC), height: 1.25),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 10),
          if (!state.usedSecondChance) ...[
            _compactBtn('🎬 Очнуться на лавочке (+50% шкал)', const Color(0xFF2B6CB0), () async {
              final ok = await state.reviveOnBenchWithAd();
              if (ok && context.mounted) Navigator.of(context).pop();
            }),
            const SizedBox(height: 6),
          ],
          if (isVk) ...[
            _compactBtn(
              state.sharedInCurrentRun ? '✅ Некролог опубликован в ВК' : '📢 Поделиться байкой в ВК (+1 Жетон)',
              state.sharedInCurrentRun ? Colors.grey : const Color(0xFF4A76A8),
              state.sharedInCurrentRun ? null : () => state.shareDefeatToVkWall(),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: _compactBtn('🏠 Назад в меню', const Color(0xFF455A64), () {
                  Navigator.of(context).pop();
                  onExitToMenu();
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _compactBtn('🔄 Заново', const Color(0xFFD9822B), () {
                  Navigator.of(context).pop();
                  onRestart();
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 4. НАСТРОЙКИ И ПРИВЯЗКА К VK ID
class SettingsSubmenuDialog extends StatelessWidget {
  const SettingsSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final isVk = VkSocialService().isVkPlatform;

    return AdaptiveDialogBox(
      title: '⚙ Настройки',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isVk) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF141A20),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF4A76A8)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_circle, color: Color(0xFF64B5F6), size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.vkProfile != null ? 'VK ID: ${state.vkProfile!.displayName}' : 'Вход не выполнен',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                                                const Text(
                          'Прогресс и покупки привязаны к ВК',
                          style: TextStyle(fontSize: 10.5, color: Color(0xFF90A4AE)),
                        ),
                      ],
                    ),
                  ),
                  if (state.vkProfile == null)
                    SizedBox(
                      height: 28,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4A76A8), padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: () => state.loginWithVk(),
                        child: const Text('Войти ВК', style: TextStyle(fontSize: 11, color: Colors.white)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
                    ],
          _switchRow('Музыка перехода', state.musicEnabled, state.toggleMusic),
          _switchRow('Звуковые эффекты', state.soundEnabled, state.toggleSound),
          _switchRow('Вибрация', state.vibrationEnabled, state.toggleVibration),
        ],
      ),
    );
  }
}

/// 5. МАГАЗИН («ЛАВКА ПЕРЕКУПА» — в ВК покупки строго в голосах, с .webp иконками)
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
                _chipWithAsset('assets/images/ui/currency_coins.webp', '🪙', '${state.coins} Мел.'),
                const SizedBox(width: 8),
                _chipWithAsset('assets/images/ui/currency_token.webp', '🚇', '${state.tokens} Жет.'),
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
                  ListView.separated(
                    itemCount: GameCatalog.boosters.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      if (idx == GameCatalog.boosters.length) {
                        return _compactBtn('🎬 Посмотреть ролик (+2 Жетона на метро)', const Color(0xFF2B6CB0), () => state.earnTokenWithAd());
                      }
                      final b = GameCatalog.boosters[idx];
                      final count = state.boosterInventory[b.type] ?? 0;
                      final platformPrice = PlatformStoreService.formatBoosterPrice(b);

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
                                  Text('${b.name} (в запасе: $count)',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                  Text(b.desc, style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5))),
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
                                    onPressed: () => state.useOrBuyBooster(b),
                                    child: Text(platformPrice, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  ListView.separated(
                    itemCount: GameCatalog.bundles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final bundle = GameCatalog.bundles[idx];
                      final isOwned = (bundle.unlocksTracksuit && state.hasTracksuit && bundle.rewardTokens == 0) ||
                          (bundle.unlocksBlackCat && state.hasBlackCat);
                      final priceText = PlatformStoreService.formatBundlePrice(bundle);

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
                                  Text(bundle.title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                  Text(bundle.subtitle, style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5))),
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
                                onPressed: isOwned ? null : () => state.buyShopBundle(bundle),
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

    Widget _chipWithAsset(String assetPath, String fallbackEmoji, String text) => Container(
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

/// 6. АРСЕНАЛ (Постоянная прокачка перков за Мелочь, с .webp иконками)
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
                      Text('${item.$4} (Ур. $lvl/20)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text(item.$5, style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5))),
                    ],
                  ),
                ),
                SizedBox(
                  height: 28,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD9822B), padding: const EdgeInsets.symmetric(horizontal: 8)),
                    onPressed: (lvl < 20 && state.coins >= cost) ? () => state.upgradePerk(item.$1) : null,
                    child: Text(lvl >= 20 ? 'МАКС' : '$cost Мел.', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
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

/// 7. АЛЬБОМ ДОСТИЖЕНИЙ (15 основных + 7 скрытых)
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
                      Text(hiddenLock ? 'Тайная байка района' : ach.title,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text(hiddenLock ? 'Выполните секретное условие в темноте...' : ach.desc,
                          style: const TextStyle(fontSize: 10.5, color: Color(0xFFB0BEC5))),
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
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD9822B), padding: const EdgeInsets.symmetric(horizontal: 8)),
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

Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
  return SizedBox(
    height: 32,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
        Transform.scale(
          scale: 0.78,
          child: Switch(value: value, activeThumbColor: const Color(0xFF69F0AE), onChanged: onChanged),
        ),
      ],
    ),
  );
}

Widget _compactBtn(String label, Color color, VoidCallback? onTap) {
  return SizedBox(
    width: double.infinity,
    height: 36,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onTap,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1.1),
          maxLines: 1,
        ),
      ),
    ),
  );
}
