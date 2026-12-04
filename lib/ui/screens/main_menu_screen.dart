import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/vk_social_service.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';
import '../widgets/currency_bar.dart';
import '../widgets/submenus_dialogs.dart';
import 'game_screen.dart';
import 'level_map_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _payphonePulse;

  @override
  void initState() {
    super.initState();
    _payphonePulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      precacheImage(
        const AssetImage('assets/images/backgrounds/loc_1_transition.webp'),
        context,
      ).catchError((_) {});
    });
  }

  @override
  void dispose() {
    _payphonePulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final hasProgress = state.maxUnlockedLevel > 1;
    final isVk = VkSocialService().isVkPlatform;

    return GameSafeScaffold(
      backgroundColor: const Color(0xFF0E1218),
      backgroundAsset: 'assets/images/backgrounds/menu_transition.webp',
      child: Stack(
        children: [
          // Интерактивная зона таксофона на левой стене перехода
          Positioned(
            left: 14,
            top: MediaQuery.of(context).size.height * 0.36,
            child: GestureDetector(
              onTap: () {
                AudioService().playClick();
                if (state.dailyBonusAvailable) {
                  state.claimDailyPayphone();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Бонус дня из таксофона забран!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Таксофон молчит — возвращайся завтра за новым бонусом!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: AnimatedBuilder(
                animation: _payphonePulse,
                builder: (context, child) {
                  final scale = state.dailyBonusAvailable
                      ? 1.0 + (_payphonePulse.value * 0.06)
                      : 1.0;
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: state.dailyBonusAvailable
                        ? const LinearGradient(
                            colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                          )
                        : null,
                    color: state.dailyBonusAvailable
                        ? null
                        : const Color(0xFF141923).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: state.dailyBonusAvailable
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFF333D4F),
                      width: 1.4,
                    ),
                    boxShadow: [
                      if (state.dailyBonusAvailable)
                        BoxShadow(
                          color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                          blurRadius: 12,
                        ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        state.dailyBonusAvailable
                            ? Icons.phone_in_talk_rounded
                            : Icons.phone_disabled_rounded,
                        size: 16,
                        color: state.dailyBonusAvailable
                            ? const Color(0xFF141923)
                            : const Color(0xFF94A3B8),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        state.dailyBonusAvailable ? 'БОНУС!' : 'Завтра',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: state.dailyBonusAvailable
                              ? const Color(0xFF141923)
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Основная колонка интерфейса
          Column(
            children: [
              // 1. Верхняя панель: Настройки | Имя ВК | Валюта с плюсиками
              Row(
                children: [
                  _TopCircleButton(
                    icon: Icons.settings_rounded,
                    onTap: () {
                      AudioService().playClick();
                      showDialog(
                        context: context,
                        builder: (_) => const SettingsSubmenuDialog(),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  if (isVk && state.vkProfile != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141923).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF333D4F),
                          width: 1.3,
                        ),
                      ),
                      child: Text(
                        state.vkProfile!.firstName,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFE2E8F0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  const Spacer(),
                  CurrencyBar(
                    showPlus: true,
                    onCoinsTap: () => showDialog(
                      context: context,
                      builder: (_) => const ShopSubmenuDialog(initialTab: 1),
                    ),
                    onTokensTap: () => showDialog(
                      context: context,
                      builder: (_) => const ShopSubmenuDialog(initialTab: 0),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // 2. Вывеска игры в верхней свободной зоне
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF141923).withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFD99B26).withValues(alpha: 0.85),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.65),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Column(
                  children: [
                    Text(
                      'РАЙОН 90-х',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.4,
                        height: 1.1,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'ДОЙДИ ДО ДОМА',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFFBBF24),
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

                            // 3. Главные кнопки входа в игру
              if (hasProgress) ...[
                _MainGoldButton(
                  icon: Icons.play_arrow_rounded,
                  label: state.maxUnlockedLevel == 101
                      ? 'НОЧНОЙ ДОЗОР (∞)'
                      : 'ПРОДОЛЖИТЬ • ШАГ ${state.maxUnlockedLevel}',
                  onTap: () {
                    AudioService().playClick();
                    state.startRunAtLevel(state.maxUnlockedLevel);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const GameScreen()),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _MainSecondaryButton(
                  icon: Icons.map_rounded,
                  label: 'КАРТА МАРШРУТА',
                  onTap: () {
                    AudioService().playClick();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LevelMapScreen(),
                      ),
                    );
                  },
                ),
              ] else
                _MainGoldButton(
                  icon: Icons.directions_walk_rounded,
                  label: 'ВЫЙТИ В НОЧЬ',
                  onTap: () {
                    AudioService().playClick();
                    state.startRunAtLevel(1);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GameScreen(
                          isFirstTutorial: !state.tutorialCompleted,
                        ),
                      ),
                    );
                  },
                ),

              const SizedBox(height: 12),

              // 4. Нижний ряд навигации (Арсенал, Альбом, Лавка с векторными иконками)
              Row(
                children: [
                  Expanded(
                    child: _BottomMenuCard(
                      icon: Icons.fitness_center_rounded,
                      label: 'Арсенал',
                      onTap: () {
                        AudioService().playClick();
                        showDialog(
                          context: context,
                          builder: (_) => const ArsenalSubmenuDialog(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BottomMenuCard(
                      icon: Icons.auto_stories_rounded,
                      label: 'Альбом',
                      badge: state.unclaimedAchievementsCount,
                      onTap: () {
                        AudioService().playClick();
                        showDialog(
                          context: context,
                          builder: (_) => const AlbumSubmenuDialog(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BottomMenuCard(
                      icon: Icons.storefront_rounded,
                      label: 'Лавка',
                      onTap: () {
                        AudioService().playClick();
                        showDialog(
                          context: context,
                          builder: (_) => const ShopSubmenuDialog(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopCircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: const Color(0xFF141923).withValues(alpha: 0.92),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF333D4F), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFFFBBF24), size: 20),
      ),
    );
  }
}

class _MainGoldButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MainGoldButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFFEF3C7).withValues(alpha: 0.8),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF141923), size: 24),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF141923),
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MainSecondaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MainSecondaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 46,
        decoration: BoxDecoration(
          color: const Color(0xFF141923).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFD99B26).withValues(alpha: 0.65),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFFFBBF24), size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomMenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  const _BottomMenuCard({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF141923).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFF333D4F),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: const Color(0xFFFBBF24), size: 21),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF8FAFC),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (badge > 0)
          Positioned(
            right: -3,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF141923), width: 1.5),
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
