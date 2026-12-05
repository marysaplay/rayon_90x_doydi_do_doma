import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/platform_store.dart';
import '../../core/services/vk_social_service.dart';
import '../../providers/game_state.dart';
import 'currency_bar.dart';
import '../../core/services/ads_service.dart';

class _StyledSubmenuShell extends StatelessWidget {
  final IconData headerIcon;
  final String title;
  final VoidCallback? onClose;
  final Widget child;
  final double maxHeightFactor;

  const _StyledSubmenuShell({
    required this.headerIcon,
    required this.title,
    this.onClose,
    required this.child,
    this.maxHeightFactor = 0.78,
  });

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: screenH * maxHeightFactor,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF141923).withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFD99B26).withValues(alpha: 0.75),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.75),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(headerIcon,
                          color: const Color(0xFFFBBF24), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFFBBF24),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        AudioService().playClick();
                        if (onClose != null) {
                          onClose!();
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2634),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF333D4F)),
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: Color(0xFF94A3B8), size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 1. ПОДМЕНЮ ПАУЗЫ
class PauseSubmenuDialog extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback onExitToMenu;

  const PauseSubmenuDialog({
    super.key,
    required this.onRestart,
    required this.onExitToMenu,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    return _StyledSubmenuShell(
      headerIcon: Icons.pause_circle_filled_rounded,
      title: state.isEndlessMode
          ? 'Волна ${state.endlessWave} • Пауза'
          : 'Шаг ${state.currentLevel} • Пауза',
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _VolumeSliderRow(
            icon: Icons.music_note_rounded,
            label: 'Музыка',
            value: state.musicVolume,
            onChanged: state.setMusicVolume,
          ),
          const SizedBox(height: 6),
          _VolumeSliderRow(
            icon: Icons.volume_up_rounded,
            label: 'Звуки',
            value: state.soundVolume,
            onChanged: state.setSoundVolume,
          ),
          const SizedBox(height: 14),
          _DialogActionButton(
            icon: Icons.play_arrow_rounded,
            label: 'Продолжить путь',
            isGold: true,
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 8),
          _DialogActionButton(
            icon: Icons.refresh_rounded,
            label: 'Начать заново',
            onTap: () {
              Navigator.of(context).pop();
              onRestart();
            },
          ),
          const SizedBox(height: 8),
          _DialogActionButton(
            icon: Icons.home_rounded,
            label: 'В главное меню',
            isDanger: true,
            onTap: () {
              Navigator.of(context).pop();
              onExitToMenu();
            },
          ),
        ],
      ),
    );
  }
}

/// 2. ПОДМЕНЮ ПОБЕДЫ
class VictorySubmenuDialog extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onExitToMenu;

  const VictorySubmenuDialog({
    super.key,
    required this.onNext,
    required this.onExitToMenu,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final stars = state.calculateStars();
    final nextLvl = state.currentLevel + 1;
    final isVk = VkSocialService().isVkPlatform;

    return _StyledSubmenuShell(
      headerIcon: Icons.emoji_events_rounded,
      title: state.currentLevel == 100
          ? 'Вы дошли до дома!'
          : 'Этап пройден (Шаг ${state.currentLevel})',
      onClose: onExitToMenu,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Icon(
                Icons.star_rounded,
                size: 32,
                color: i < stars
                    ? const Color(0xFFFBBF24)
                    : const Color(0xFF333D4F),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2634),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF333D4F)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monetization_on_rounded,
                        color: Color(0xFFFBBF24), size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Добыто: +${state.runEarnedCoins} Мелочи и +3 Жетона',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Рассудок: ${state.sanity}% • Силы: ${state.stamina}%',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (state.runEarnedCoins > 0) ...[
            _DialogActionButton(
              icon: Icons.play_circle_fill_rounded,
              label: 'Удвоить Мелочь за ролик (x2)',
              accentColor: const Color(0xFF38BDF8),
              onTap: () => state.doubleCoinsWithAd(),
            ),
            const SizedBox(height: 8),
          ],
          if (isVk) ...[
            _DialogActionButton(
              icon: state.sharedInCurrentRun
                  ? Icons.check_circle_rounded
                  : Icons.share_rounded,
                            label: state.sharedInCurrentRun
                  ? 'Опубликовано в ВК'
                  : 'Поделиться в ВК (+1 Жетон)',
              accentColor: const Color(0xFF60A5FA),
              onTap: state.sharedInCurrentRun
                  ? null
                  : () => state.shareVictoryToVkWall(),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                flex: 4,
                child: _DialogActionButton(
                  icon: Icons.home_rounded,
                  label: 'Меню',
                  onTap: () {
                    Navigator.of(context).pop();
                    onExitToMenu();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: _DialogActionButton(
                  icon: Icons.arrow_forward_rounded,
                  label: nextLvl == 101 ? 'Ночной дозор' : 'Шаг $nextLvl',
                  isGold: true,
                  onTap: () {
                    Navigator.of(context).pop();
                    onNext();
                  },
                ),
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

  const DefeatSubmenuDialog({
    super.key,
    required this.onRestart,
    required this.onExitToMenu,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final isVk = VkSocialService().isVkPlatform;

    return _StyledSubmenuShell(
      headerIcon: Icons.heart_broken_rounded,
      title: state.isEndlessMode
          ? 'Дозор окончен • Волна ${state.endlessWave}'
          : 'Маршрут прерван • Шаг ${state.currentLevel}',
      onClose: onExitToMenu,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2634),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFF87171).withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  state.sanity <= 0
                      ? Icons.psychology_rounded
                      : Icons.bolt_rounded,
                  color: const Color(0xFFF87171),
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  state.sanity <= 0
                      ? 'Рассудок не выдержал!'
                      : 'Силы на исходе!',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF87171),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!state.usedSecondChance) ...[
            StatefulBuilder(
              builder: (context, setLocalState) {
                final isAdLoading = AdsService().isAdShowing;
                final errMsg = AdsService().lastErrorMessage;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DialogActionButton(
                      icon: Icons.play_circle_fill_rounded,
                      label: isAdLoading
                          ? 'Загрузка рекламы...'
                          : 'Очнуться на лавочке (+50%)',
                      accentColor: const Color(0xFF38BDF8),
                      onTap: isAdLoading
                          ? null
                          : () async {
                              setLocalState(() {});
                              final ok = await state.reviveOnBenchWithAd();
                              if (!context.mounted) return;
                              if (ok) {
                                Navigator.of(context).pop();
                              } else {
                                setLocalState(() {});
                              }
                            },
                    ),
                    if (errMsg != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        errMsg,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFFFBBF24),
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
          ],

          if (isVk) ...[
            _DialogActionButton(

              icon: state.sharedInCurrentRun
                  ? Icons.check_circle_rounded
                  : Icons.share_rounded,
              label: state.sharedInCurrentRun
                  ? 'Опубликовано в ВК'
                  : 'Поделиться результатом (+1 Жетон)',
              accentColor: const Color(0xFF60A5FA),
              onTap: state.sharedInCurrentRun
                  ? null
                  : () => state.shareDefeatToVkWall(),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: _DialogActionButton(
                  icon: Icons.home_rounded,
                  label: 'В меню',
                  onTap: () {
                    Navigator.of(context).pop();
                    onExitToMenu();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _DialogActionButton(
                  icon: Icons.refresh_rounded,
                  label: 'Заново',
                  isGold: true,
                  onTap: () {
                    Navigator.of(context).pop();
                    onRestart();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}



/// 4. НАСТРОЙКИ
class SettingsSubmenuDialog extends StatelessWidget {
  const SettingsSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final isVk = VkSocialService().isVkPlatform;

    return _StyledSubmenuShell(
      headerIcon: Icons.settings_rounded,
      title: 'Настройки',
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isVk) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E2634),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF60A5FA).withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_circle_rounded,
                        color: Color(0xFF60A5FA), size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.vkProfile != null
                                ? state.vkProfile!.displayName
                                : 'Гостевой вход',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const Text(
                            'Прогресс сохранён в облаке ВК',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.vkProfile == null)
                      GestureDetector(
                        onTap: () => state.loginWithVk(),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2563EB),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Войти',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            _VolumeSliderRow(
              icon: Icons.music_note_rounded,
              label: 'Музыка',
              value: state.musicVolume,
              onChanged: state.setMusicVolume,
            ),
                        const SizedBox(height: 8),
            _VolumeSliderRow(
              icon: Icons.volume_up_rounded,
              label: 'Звуки эффектов',
              value: state.soundVolume,
              onChanged: state.setSoundVolume,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2634),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.vibration_rounded,
                          color: Color(0xFFFBBF24), size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Вибрация',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  Switch(
                    value: state.vibrationEnabled,
                    activeThumbColor: const Color(0xFFFBBF24),
                    onChanged: state.toggleVibration,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _DialogActionButton(
              icon: Icons.groups_rounded,
              label: 'НАША ГРУППА ВК',
              isGold: true,
              onTap: () => state.openVkGroup(),
            ),
          ],
        ),
      ),
    );
  }
}

/// 5. ЛАВКА ПЕРЕКУПА (с initialTab)
class ShopSubmenuDialog extends StatelessWidget {
  final int initialTab;

  const ShopSubmenuDialog({super.key, this.initialTab = 0});

  IconData _boosterIcon(BoosterType type) {
    switch (type) {
      case BoosterType.flashlight:
        return Icons.flashlight_on_rounded;
      case BoosterType.garlic:
        return Icons.shield_rounded;
      case BoosterType.tarhun:
        return Icons.local_drink_rounded;
    }
  }

  Color _boosterColor(BoosterType type) {
    switch (type) {
      case BoosterType.flashlight:
        return const Color(0xFFFBBF24);
      case BoosterType.garlic:
        return const Color(0xFFF87171);
      case BoosterType.tarhun:
        return const Color(0xFF34D399);
    }
  }

  IconData _bundleIcon(ShopBundle bundle) {
    if (bundle.unlocksTracksuit) return Icons.checkroom_rounded;
    if (bundle.unlocksBlackCat) return Icons.pets_rounded;
    return Icons.inventory_2_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();

    return _StyledSubmenuShell(
      headerIcon: Icons.storefront_rounded,
      title: 'Лавка перекупа',
      child: DefaultTabController(
        length: 2,
        initialIndex: initialTab.clamp(0, 1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CurrencyBar(showPlus: false),
            const SizedBox(height: 10),
            Container(
              height: 36,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF333D4F)),
              ),
              child: TabBar(
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
                labelColor: const Color(0xFF141923),
                unselectedLabelColor: const Color(0xFF94A3B8),
                labelStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
                tabs: const [
                  Tab(text: 'Бустеры'),
                  Tab(text: 'Наборы'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: TabBarView(
                children: [
                  // Вкладка 1: Бустеры
                  ListView.separated(
                    itemCount: GameCatalog.boosters.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      if (idx == GameCatalog.boosters.length) {
                        return _DialogActionButton(
                          icon: Icons.play_circle_fill_rounded,
                          label: 'Ролик за +2 Жетона на метро',
                          accentColor: const Color(0xFF38BDF8),
                          onTap: () => state.earnTokenWithAd(),
                        );
                      }

                      final b = GameCatalog.boosters[idx];
                      final count = state.boosterInventory[b.type] ?? 0;
                      final platformPrice =
                          PlatformStoreService.formatBoosterPrice(b);
                      final isBuying = state.purchasingProductId == b.id;
                      final accent = _boosterColor(b.type);

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2634),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF333D4F)),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: accent.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Icon(_boosterIcon(b.type),
                                      color: accent, size: 22),
                                ),
                                Positioned(
                                  right: -4,
                                  top: -5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0D1117),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: accent),
                                    ),
                                    child: Text(
                                      'x$count',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        color: accent,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    b.name,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    b.desc,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                                                        Column(
                              children: [
                                GestureDetector(
                                  onTap: state.tokens >= b.priceTokens
                                      ? () => state.buyBoosterWithTokens(b)
                                      : null,
                                  child: Container(
                                    width: 78,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    decoration: BoxDecoration(
                                      color: state.tokens >= b.priceTokens
                                          ? const Color(0xFF141923)
                                          : const Color(0xFF141923)
                                              .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: state.tokens >= b.priceTokens
                                            ? const Color(0xFF38BDF8)
                                            : const Color(0xFF333D4F),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.toll_rounded,
                                          size: 13,
                                          color: state.tokens >= b.priceTokens
                                              ? const Color(0xFF38BDF8)
                                              : const Color(0xFF64748B),
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          '${b.priceTokens}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: state.tokens >= b.priceTokens
                                                ? Colors.white
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                GestureDetector(
                                  onTap: isBuying
                                      ? null
                                      : () => state.useOrBuyBooster(b),
                                  child: Container(
                                    width: 78,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFFBBF24),
                                          Color(0xFFD97706),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        isBuying ? '...' : platformPrice,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF141923),
                                        ),
                                      ),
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

                  // Вкладка 2: Наборы
                  ListView.separated(
                    itemCount: GameCatalog.bundles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final bundle = GameCatalog.bundles[idx];
                      final isOwned = (bundle.unlocksTracksuit &&
                              state.hasTracksuit &&
                              bundle.rewardTokens == 0) ||
                          (bundle.unlocksBlackCat && state.hasBlackCat);
                      final priceText =
                          PlatformStoreService.formatBundlePrice(bundle);
                      final isBuying = state.purchasingProductId == bundle.id;

                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E2634),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isOwned
                                ? const Color(0xFF34D399)
                                    .withValues(alpha: 0.5)
                                : const Color(0xFF333D4F),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFD99B26)
                                      .withValues(alpha: 0.5),
                                ),
                              ),
                              child: Icon(_bundleIcon(bundle),
                                  color: const Color(0xFFFBBF24), size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bundle.title,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    bundle.subtitle,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF94A3B8),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: (isOwned || isBuying)
                                  ? null
                                  : () => state.buyShopBundle(bundle),
                              child: Container(
                                width: 82,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: isOwned
                                      ? const Color(0xFF141923)
                                      : null,
                                  gradient: isOwned
                                      ? null
                                      : const LinearGradient(
                                          colors: [
                                            Color(0xFFFBBF24),
                                            Color(0xFFD97706),
                                          ],
                                        ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: isOwned
                                      ? Border.all(
                                          color: const Color(0xFF34D399))
                                      : null,
                                ),
                                child: Center(
                                  child: Text(
                                                                        isOwned
                                        ? 'Куплено'
                                        : (isBuying ? '...' : priceText),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: isOwned
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFF141923),
                                    ),
                                  ),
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
}

/// 6. АРСЕНАЛ
class ArsenalSubmenuDialog extends StatelessWidget {
  const ArsenalSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    const perksMeta = [
      (
        PerkType.sneakers,
        Icons.directions_run_rounded,
        Color(0xFF34D399),
        'Кроссовки Абибас',
        '+2.5% к шансу убежать'
      ),
      (
        PerkType.nerves,
        Icons.psychology_rounded,
        Color(0xFF38BDF8),
        'Железные нервы',
        '+3 к стартовому Рассудку'
      ),
      (
        PerkType.fist,
        Icons.sports_mma_rounded,
        Color(0xFFF87171),
        'Кулак из 90-х',
        '+2.5% к шансу втащить'
      ),
      (
        PerkType.speech,
        Icons.record_voice_over_rounded,
        Color(0xFFFBBF24),
        'Подвешенный язык',
        '+2.5% к шансу договориться'
      ),
    ];

    return _StyledSubmenuShell(
      headerIcon: Icons.fitness_center_rounded,
      title: 'Арсенал',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CurrencyBar(showPlus: false),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: perksMeta.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = perksMeta[idx];
                final lvl = state.perkLevels[item.$1] ?? 0;
                final cost = RayonEconomy.getPerkUpgradeCost(lvl);
                final canUpgrade = lvl < 20 && state.coins >= cost;
                final accent = item.$3;

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2634),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF333D4F)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: accent.withValues(alpha: 0.5)),
                        ),
                        child: Icon(item.$2, color: accent, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.$4,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  'Ур. $lvl/20',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.$5,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (lvl / 20).clamp(0.0, 1.0),
                                minHeight: 4,
                                backgroundColor: const Color(0xFF0D1117),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(accent),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: canUpgrade
                            ? () => state.upgradePerk(item.$1)
                            : null,
                        child: Container(
                          width: 78,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: canUpgrade
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFFBBF24),
                                      Color(0xFFD97706),
                                    ],
                                  )
                                : null,
                            color:
                                canUpgrade ? null : const Color(0xFF141923),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: canUpgrade
                                  ? const Color(0xFFFEF3C7)
                                  : const Color(0xFF333D4F),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              lvl >= 20 ? 'МАКС' : '$cost',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: canUpgrade
                                    ? const Color(0xFF141923)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 7. АЛЬБОМ ДОСТИЖЕНИЙ
class AlbumSubmenuDialog extends StatelessWidget {
  const AlbumSubmenuDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final doneCount = GameCatalog.achievements
        .where((a) => (state.achProgress[a.id] ?? 0) >= a.target)
        .length;

        return _StyledSubmenuShell(
      headerIcon: Icons.auto_stories_rounded,
      title: 'Альбом ($doneCount/${GameCatalog.achievements.length})',
      child: ListView.separated(
        itemCount: GameCatalog.achievements.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, idx) {
          final ach = GameCatalog.achievements[idx];
          final prog = state.achProgress[ach.id] ?? 0;
          final completed = prog >= ach.target;
          final claimed = state.achClaimed.contains(ach.id);
          final hiddenLock = ach.isHidden && !completed;

          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: claimed
                  ? const Color(0xFF162420)
                  : const Color(0xFF1E2634),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: completed
                    ? const Color(0xFF34D399).withValues(alpha: 0.6)
                    : const Color(0xFF333D4F),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: hiddenLock
                        ? const Color(0xFF141923)
                        : (completed
                            ? const Color(0xFF34D399).withValues(alpha: 0.16)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.14)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    hiddenLock
                        ? Icons.help_outline_rounded
                        : (completed
                            ? Icons.emoji_events_rounded
                            : Icons.bookmark_border_rounded),
                    color: hiddenLock
                        ? const Color(0xFF64748B)
                        : (completed
                            ? const Color(0xFF34D399)
                            : const Color(0xFFFBBF24)),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hiddenLock ? 'Тайная байка района' : ach.title,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hiddenLock
                            ? 'Выполните секретное условие в темноте...'
                            : ach.desc,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      if (!hiddenLock && !completed && ach.target > 1) ...[
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (prog / ach.target).clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: const Color(0xFF0D1117),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFFFBBF24)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (claimed)
                  const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF34D399), size: 22)
                else if (completed)
                  GestureDetector(
                    onTap: () => state.claimAchievement(ach),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '+${ach.rewardTokens}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF141923),
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.toll_rounded,
                          size: 13, color: Color(0xFF64748B)),
                      const SizedBox(width: 2),
                      Text(
                        '+${ach.rewardTokens}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VolumeSliderRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  const _VolumeSliderRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2634),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFFFBBF24), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${(value * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFBBF24),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              activeTrackColor: const Color(0xFFFBBF24),
              inactiveTrackColor: const Color(0xFF0D1117),
              thumbColor: const Color(0xFFFBBF24),
            ),
            child: Slider(
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isGold;
  final bool isDanger;
  final Color? accentColor;

  const _DialogActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.isGold = false,
    this.isDanger = false,
    this.accentColor,
  });

    @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final fgColor = isGold
        ? const Color(0xFF141923)
        : (isDanger
            ? const Color(0xFFF87171)
            : (accentColor ?? Colors.white));

    return GestureDetector(
      onTap: disabled
          ? null
          : () {
              AudioService().playClick();
              onTap!();
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
        decoration: BoxDecoration(
          gradient: isGold && !disabled
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                )
              : null,
          color: isGold && !disabled
              ? null
              : const Color(0xFF1E2634).withValues(alpha: disabled ? 0.5 : 1.0),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isGold
                ? const Color(0xFFFEF3C7)
                : (isDanger
                    ? const Color(0xFFF87171).withValues(alpha: 0.5)
                    : (accentColor?.withValues(alpha: 0.6) ??
                        const Color(0xFF333D4F))),
            width: 1.3,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 18,
                color: disabled ? const Color(0xFF64748B) : fgColor),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: disabled ? const Color(0xFF64748B) : fgColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
