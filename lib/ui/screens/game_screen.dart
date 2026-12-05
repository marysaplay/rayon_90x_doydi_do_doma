import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/platform_store.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';
import '../widgets/currency_bar.dart';
import '../widgets/submenus_dialogs.dart';
import '../widgets/tutorial_overlay.dart';
import 'main_menu_screen.dart';

class GameScreen extends StatefulWidget {
  final bool isFirstTutorial;

  const GameScreen({
    super.key,
    this.isFirstTutorial = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _dialogOpened = false;

  late bool _showTutorial;
  int _tutorialStep = 0;

  final GlobalKey _statsBarKey = GlobalKey();
  final GlobalKey _firstActionKey = GlobalKey();
  final GlobalKey _firstBoosterKey = GlobalKey();
  final GlobalKey _secondBoosterKey = GlobalKey();
  final GlobalKey _thirdBoosterKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showTutorial = widget.isFirstTutorial;
  }

  String _getBgForLocation(int locIdx) {
    switch (locIdx) {
      case 1:
        return 'assets/images/backgrounds/loc_1_transition.webp';
      case 2:
        return 'assets/images/backgrounds/loc_2_arch.webp';
      case 3:
        return 'assets/images/backgrounds/loc_3_metro.webp';
      case 4:
        return 'assets/images/backgrounds/loc_4_park.webp';
      default:
        return 'assets/images/backgrounds/loc_5_entrance.webp';
    }
  }

  void _advanceTutorial() {
    if (!_showTutorial) return;
    if (_tutorialStep < 4) {
      setState(() => _tutorialStep++);
    } else {
      _finishTutorial();
    }
  }

  void _finishTutorial() {
    if (!_showTutorial) return;
    setState(() => _showTutorial = false);
    context.read<GameState>().completeTutorial();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final card = state.currentCard;

        if ((state.isStageVictory || state.isRunDefeat) && !_dialogOpened) {
      _dialogOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (state.isStageVictory) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => VictorySubmenuDialog(
              onNext: () {
                _dialogOpened = false;
                state.startRunAtLevel(state.currentLevel + 1);
              },
              onExitToMenu: () {
                _dialogOpened = false;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const MainMenuScreen()),
                  (r) => false,
                );
              },
            ),
          );
        } else if (state.isRunDefeat) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => DefeatSubmenuDialog(
              onRestart: () {
                _dialogOpened = false;
                state.startRunAtLevel(state.isEndlessMode ? 101 : 1);
              },
              onExitToMenu: () {
                _dialogOpened = false;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const MainMenuScreen()),
                  (r) => false,
                );
              },
            ),
          ).then((_) {
            if (mounted && !state.isRunDefeat) {
              _dialogOpened = false;
            }
          });
        }
      });
    }




    final locIdx = state.isEndlessMode
        ? (state.activeLocationIndex + 1)
        : RayonEconomy.getLocationIndex(state.currentLevel);

    final headerTitle = state.isEndlessMode
        ? 'Волна ${state.endlessWave}'
        : 'Шаг ${state.currentLevel} / 100';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openPause(context, state);
      },
      child: GameSafeScaffold(
        backgroundColor: const Color(0xFF0E1218),
        backgroundAsset: _getBgForLocation(locIdx),
        child: Stack(
          children: [
            // Мягкое размытие и затемнение фона, чтобы персонаж не сливался со стенами
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.25),
                ),
              ),
            ),

            // Основной игровой интерфейс с отступом снизу
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  // 1. Верхний HUD: Пауза | Короткий счётчик шага | Валюта с плюсиками
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          AudioService().playClick();
                          _openPause(context, state);
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF141923).withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF333D4F),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.pause_rounded,
                            color: Color(0xFFFBBF24),
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF141923).withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: state.isEndlessMode
                                  ? const Color(0xFF8B5CF6)
                                  : const Color(0xFF333D4F),
                              width: 1.4,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              headerTitle,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CurrencyBar(
                        showPlus: true,
                        compact: true,
                        onCoinsTap: () => showDialog(
                          context: context,
                          builder: (_) =>
                              const ShopSubmenuDialog(initialTab: 1),
                        ),
                        onTokensTap: () => showDialog(
                          context: context,
                          builder: (_) =>
                              const ShopSubmenuDialog(initialTab: 0),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                                    // 2. Шкалы выживания (Рассудок и Силы)
                  Container(
                    key: _statsBarKey,
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatBarCard(
                            icon: Icons.psychology_rounded,
                            label: 'Рассудок',
                            value: state.sanity,
                            accentColor: const Color(0xFF38BDF8),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _StatBarCard(
                            icon: Icons.bolt_rounded,
                            label: 'Силы',
                            value: state.stamina,
                            accentColor: const Color(0xFF34D399),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Плашка результата последнего хода (успех / потеря шкалы)
                  if (state.lastActionFeedback != null) ...[
                    const SizedBox(height: 5),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: (state.lastActionSuccess
                                ? const Color(0xFF064E3B)
                                : const Color(0xFF7F1D1D))
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: state.lastActionSuccess
                              ? const Color(0xFF34D399)
                              : const Color(0xFFF87171),
                        ),
                      ),
                      child: Text(
                        state.lastActionFeedback!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],

                  if (state.isEndlessMode && state.bestEndlessWave > 0) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E1065).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                        ),
                      ),
                                            child: Text(
                        'Личный рекорд: ${state.bestEndlessWave} волн',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 6),

                  // 3. Крупный персонаж + артефакты в углу + единый бабл (Имя + Реплика)
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: card == null
                          ? const SizedBox.shrink()
                          : Column(
                              key: ValueKey(
                                  '${card.id}_${state.currentLevel}_${state.endlessWave}'),
                              children: [
                                Expanded(
                                  child: Stack(
                                    alignment: Alignment.bottomCenter,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Image.asset(
                                          card.assetPath,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) => Center(
                                            child: Text(
                                              card.emoji,
                                              style:
                                                  const TextStyle(fontSize: 84),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (state.pocketArtifacts.isNotEmpty)
                                        Positioned(
                                          right: 0,
                                          top: 4,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: state.pocketArtifacts
                                                .map((art) {
                                              final isMatch =
                                                  card.solveArtifactId ==
                                                      art.id;
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 6),
                                                child: GestureDetector(
                                                  onTap: () => state
                                                      .usePocketArtifact(art),
                                                  child: Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 10,
                                                        vertical: 6),
                                                    decoration: BoxDecoration(
                                                      gradient: isMatch
                                                          ? const LinearGradient(
                                                              colors: [
                                                                Color(
                                                                    0xFFFBBF24),
                                                                Color(
                                                                    0xFFD97706),
                                                              ],
                                                            )
                                                          : null,
                                                      color: isMatch
                                                          ? null
                                                          : const Color(
                                                                  0xFF141923)
                                                              .withValues(
                                                                  alpha: 0.92),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      border: Border.all(
                                                        color: isMatch
                                                            ? const Color(
                                                                0xFFFEF3C7)
                                                            : const Color(
                                                                0xFFD99B26),
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .auto_awesome_rounded,
                                                          size: 14,
                                                          color: isMatch
                                                              ? const Color(
                                                                  0xFF141923)
                                                              : const Color(
                                                                  0xFFFBBF24),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          art.name,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: isMatch
                                                                ? const Color(
                                                                    0xFF141923)
                                                                : Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                                                // Единый бабл: Имя + реплика
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF141923)
                                        .withValues(alpha: 0.94),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: card.isBoss
                                          ? const Color(0xFFF87171)
                                          : const Color(0xFFD99B26)
                                              .withValues(alpha: 0.65),
                                      width: 1.3,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (card.isBoss) ...[
                                            const Icon(
                                              Icons
                                                  .local_fire_department_rounded,
                                              color: Color(0xFFF87171),
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                          ],
                                          Flexible(
                                            child: Text(
                                              card.name,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w900,
                                                color: card.isBoss
                                                    ? const Color(0xFFF87171)
                                                    : const Color(0xFFFBBF24),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        card.replica,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFFF8FAFC),
                                          height: 1.25,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // 4. Три компактные карточки выбора (Договориться / Втащить / Убежать)
                  if (card != null) ...[
                    Container(
                      key: _firstActionKey,
                      child: _ActionChoiceCard(
                        state: state,
                        action: RouteAction.negotiate,
                        icon: Icons.record_voice_over_rounded,
                        title: 'Договориться',
                        subtitle: card.negotiateText,
                        accentColor: const Color(0xFF38BDF8),
                        onAfterTap: () {
                          if (_showTutorial && _tutorialStep == 1) {
                            _advanceTutorial();
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 5),
                    _ActionChoiceCard(
                      state: state,
                      action: RouteAction.fight,
                      icon: Icons.sports_mma_rounded,
                      title: 'Втащить',
                      subtitle: card.fightText,
                      accentColor: const Color(0xFFF87171),
                    ),
                    const SizedBox(height: 5),
                    _ActionChoiceCard(
                      state: state,
                      action: RouteAction.run,
                      icon: Icons.directions_run_rounded,
                      title: 'Убежать',
                      subtitle: card.runText,
                      accentColor: const Color(0xFF34D399),
                    ),
                  ],

                  const SizedBox(height: 6),

                  // 5. Нижняя панель тактических бустеров
                  Row(
                    children: List.generate(GameCatalog.boosters.length, (idx) {
                      final b = GameCatalog.boosters[idx];
                      final stock = state.boosterInventory[b.type] ?? 0;
                      final priceLabel =
                          PlatformStoreService.formatBoosterPrice(b);
                      final isBuying = state.purchasingProductId == b.id;

                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: idx == 0 ? 0 : 4,
                            right: idx == GameCatalog.boosters.length - 1
                                ? 0
                                : 4,
                          ),
                          child: Container(
                            key: idx == 0
                                ? _firstBoosterKey
                                : (idx == 1
                                    ? _secondBoosterKey
                                    : _thirdBoosterKey),
                            child: _BoosterSlotCard(
                              booster: b,
                              stock: stock,
                              priceLabel: priceLabel,
                              isBuying: isBuying,
                              onTap: isBuying
                                  ? null
                                  : () async {
                                      await state.useOrBuyBooster(b);
                                    },
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),

            // 6. Пошаговый интерактивный туториал (5 шагов)
            if (_showTutorial)
              Positioned.fill(
                child: TutorialOverlay(
                  currentStepIndex: _tutorialStep,
                  onNextStep: _advanceTutorial,
                  onSkip: _finishTutorial,
                  steps: [
                    TutorialStepData(
                      targetKey: _statsBarKey,
                      title: 'Следи за нервами и силами',
                      description:
                          'Если Рассудок или Силы упадут до нуля — забег прервётся. Береги их в ночных встречах!',
                      icon: Icons.favorite_rounded,
                      requireTargetTap: false,
                    ),
                    TutorialStepData(
                      targetKey: _firstBoosterKey,
                      title: 'Подсвети шансы Фонариком',
                      description:
                          'Нажми на «Фонарик» внизу — он бесплатно покажет точный процент успеха для каждого варианта.',
                      icon: Icons.flashlight_on_rounded,
                      requireTargetTap: true,
                      onTargetTap: () => state.activateTutorialFlashlight(),
                    ),
                    TutorialStepData(
                      targetKey: _secondBoosterKey,
                      title: 'Чеснок — запасной выход',
                      description:
                          '«Чеснок» мгновенно отпугивает любого прохожего или босса без проверки шансов.',
                      icon: Icons.shield_rounded,
                      requireTargetTap: false,
                    ),
                    TutorialStepData(
                      targetKey: _thirdBoosterKey,
                      title: 'Тархун — глоток сил',
                      description:
                          '«Тархун» восстанавливает +40% Рассудка и Сил, если дела совсем плохи.',
                      icon: Icons.local_drink_rounded,
                      requireTargetTap: false,
                    ),
                    TutorialStepData(
                      targetKey: _firstActionKey,
                      title: 'Время сделать ход!',
                                            description:
                          'Теперь видны все шансы. Нажми «Договориться» (или выбери любой вариант), чтобы продолжить путь!',
                      icon: Icons.record_voice_over_rounded,
                      requireTargetTap: true,
                      onTargetTap: () =>
                          state.performAction(RouteAction.negotiate),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

    void _openPause(BuildContext context, GameState state) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => PauseSubmenuDialog(
        onRestart: () {
          _dialogOpened = false;
          state.startRunAtLevel(state.isEndlessMode ? 101 : 1);
        },
        onExitToMenu: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainMenuScreen()),
          (r) => false,
        ),
      ),
    );
  }

}

class _StatBarCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final Color accentColor;

  const _StatBarCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isLow = value <= 25;
    final activeColor = isLow ? const Color(0xFFF87171) : accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141923).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLow
              ? const Color(0xFFF87171).withValues(alpha: 0.7)
              : const Color(0xFF333D4F),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: activeColor, size: 15),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE2E8F0),
                  ),
                ),
              ),
              Text(
                '$value%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: activeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (value / 100).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: const Color(0xFF0D1117),
              valueColor: AlwaysStoppedAnimation<Color>(activeColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChoiceCard extends StatelessWidget {
  final GameState state;
  final RouteAction action;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final VoidCallback? onAfterTap;

  const _ActionChoiceCard({
    required this.state,
    required this.action,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    this.onAfterTap,
  });

  @override
  Widget build(BuildContext context) {
    final perkType = action == RouteAction.negotiate
        ? PerkType.speech
        : (action == RouteAction.fight ? PerkType.fist : PerkType.sneakers);

    final diffLvl = state.isEndlessMode
        ? (80 + state.endlessWave * 2)
        : state.currentLevel;

    final pct = (RayonEconomy.calculateSuccessChance(
              level: diffLvl,
              action: action,
              perkLevel: state.perkLevels[perkType] ?? 0,
              sanity: state.sanity,
              stamina: state.stamina,
              hasTracksuit: state.hasTracksuit,
              cardId: state.currentCard?.id,
              isBoss: state.currentCard?.isBoss ?? false,
            ) *
            100)
        .round();

    return GestureDetector(
      onTap: state.isActionLocked
          ? null
          : () async {
              await state.performAction(action);
              onAfterTap?.call();
            },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF141923).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.55),
            width: 1.4,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: accentColor, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: accentColor,
                        ),
                      ),
                      if (state.flashlightActiveOnCard) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24)
                                .withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: const Color(0xFFFBBF24),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            '$pct%',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFFBBF24),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFE2E8F0),
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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


class _BoosterSlotCard extends StatelessWidget {
  final BoosterItem booster;
  final int stock;
  final String priceLabel;
  final bool isBuying;
  final VoidCallback? onTap;

  const _BoosterSlotCard({
    required this.booster,
    required this.stock,
    required this.priceLabel,
    required this.isBuying,
    this.onTap,
  });

  IconData _iconForType(BoosterType type) {
    switch (type) {
      case BoosterType.flashlight:
        return Icons.flashlight_on_rounded;
      case BoosterType.garlic:
        return Icons.shield_rounded;
      case BoosterType.tarhun:
        return Icons.local_drink_rounded;
    }
  }

  Color _colorForType(BoosterType type) {
    switch (type) {
      case BoosterType.flashlight:
        return const Color(0xFFFBBF24);
      case BoosterType.garlic:
        return const Color(0xFFF87171);
      case BoosterType.tarhun:
        return const Color(0xFF34D399);
    }
  }

    @override
  Widget build(BuildContext context) {
    final hasStock = stock > 0;
    final accent = _colorForType(booster.type);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF141923).withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasStock
                    ? accent.withValues(alpha: 0.65)
                    : const Color(0xFFD99B26).withValues(alpha: 0.65),
                width: 1.4,
              ),
            ),
            child: isBuying
                ? const SizedBox(
                    height: 34,
                    child: Center(
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _iconForType(booster.type),
                            color: accent,
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              booster.name,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: hasStock
                              ? accent.withValues(alpha: 0.16)
                              : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          hasStock ? 'Применить • $priceLabel' : priceLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: hasStock ? accent : const Color(0xFFFBBF24),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        if (hasStock)
          Positioned(
            right: -3,
            top: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 1.5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: accent, width: 1.2),
              ),
              child: Text(
                'x$stock',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
