import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/platform_store.dart';
import '../../providers/game_state.dart';
import '../widgets/currency_bar.dart';
import '../widgets/submenus_dialogs.dart';
import 'game_screen.dart';

class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({super.key});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  final ScrollController _scrollController = ScrollController();

  static const List<String> _zoneBackgrounds = [
    'assets/images/backgrounds/map_1_transition.webp',
    'assets/images/backgrounds/map_2_arch.webp',
    'assets/images/backgrounds/map_3_metro.webp',
    'assets/images/backgrounds/map_4_park.webp',
    'assets/images/backgrounds/map_5_entrance.webp',
  ];

  static const double _zoneHeight = 1480.0;
  static const double _topPadding = 175.0;
  static const double _bottomPadding = 140.0;

  double get _totalMapHeight =>
      (_zoneBackgrounds.length * _zoneHeight) + _topPadding + _bottomPadding;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrentStep());
  }

  void _scrollToCurrentStep() {
    if (!_scrollController.hasClients) return;
    final state = context.read<GameState>();
    final currentStep = state.maxUnlockedLevel.clamp(1, 101);
    final screenWidth = math.min(MediaQuery.of(context).size.width, 460.0);
    final screenHeight = MediaQuery.of(context).size.height;

    final nodeY = _getNodePosition(currentStep, screenWidth).dy;
    final targetOffset = (nodeY - screenHeight * 0.55)
        .clamp(0.0, _scrollController.position.maxScrollExtent);

    _scrollController.jumpTo(targetOffset);
  }

  Offset _getNodePosition(int step, double mapWidth) {
    final centerX = mapWidth / 2;
    final amplitude = math.min(mapWidth * 0.24, 105.0);

    if (step >= 101) {
      return Offset(centerX, _topPadding * 0.62);
    }

    final usableHeight = _zoneBackgrounds.length * _zoneHeight;
    final stepSpacing = usableHeight / 100;
    final y = _totalMapHeight - _bottomPadding - ((step - 1) * stepSpacing);
    final xOffset = math.sin((step - 1) * 0.56) * amplitude;

    return Offset(centerX + xOffset, y);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final unlockedStep = state.maxUnlockedLevel;
    final mq = MediaQuery.of(context);
    final isVkWeb =
        kIsWeb && PlatformStoreService.currentPlatform == AppPlatform.vk;

    // Отступ сверху под Dynamic Island iPhone + нативную капсулу кнопок ВК [•••|×]
    final topSafePadding = isVkWeb
        ? math.max(mq.padding.top + 36.0, 44.0)
        : mq.padding.top;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1218),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mapWidth = constraints.maxWidth;
              final nodePositions = List.generate(
                101,
                (index) => _getNodePosition(index + 1, mapWidth),
              );

              return Stack(
                children: [
                  // 1. Бесшовная скроллируемая карта из 5 локаций
                  SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: mapWidth,
                      height: _totalMapHeight,
                      child: Stack(
                        children: [
                          for (int i = 0; i < _zoneBackgrounds.length; i++)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: _bottomPadding + (i * _zoneHeight),
                              height: _zoneHeight,
                              child: _ZoneBackgroundTile(
                                imagePath: _zoneBackgrounds[i],
                                isFirst: i == 0,
                                isLast: i == _zoneBackgrounds.length - 1,
                              ),
                            ),

                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MapPathPainter(
                                points: nodePositions,
                                unlockedStep: unlockedStep,
                              ),
                            ),
                          ),

                          // Плашки названий 5 разделов без пересечения с узлами
                          for (int i = 0; i < 5; i++)
                            Builder(
                              builder: (context) {
                                final anchorNode =
                                    _getNodePosition(i * 20 + 1, mapWidth);
                                if (i == 0) {
                                  return Positioned(
                                    left: 0,
                                    right: 0,
                                    top: anchorNode.dy + 36,
                                    child: Center(
                                      child: _ZoneBanner(
                                        title:
                                            RayonEconomy.getLocationName(1),
                                      ),
                                    ),
                                  );
                                }
                                final isNodeOnLeft =
                                    anchorNode.dx < mapWidth / 2;
                                return Positioned(
                                  left: isNodeOnLeft ? anchorNode.dx + 34 : 14,
                                  right: isNodeOnLeft
                                      ? 14
                                      : (mapWidth - anchorNode.dx + 34),
                                  top: anchorNode.dy - 14,
                                  child: Align(
                                    alignment: isNodeOnLeft
                                        ? Alignment.centerLeft
                                        : Alignment.centerRight,
                                    child: _ZoneBanner(
                                      title: RayonEconomy.getLocationName(
                                          i * 20 + 1),
                                    ),
                                  ),
                                );
                              },
                            ),

                          // Плашка 101-го бесконечного режима наверху
                          Positioned(
                            left: 0,
                            right: 0,
                            top: _getNodePosition(101, mapWidth).dy + 42,
                            child: Center(
                              child: _ZoneBanner(
                                title: state.bestEndlessWave > 0
                                    ? '∞ НОЧНОЙ ДОЗОР • РЕКОРД: ${state.bestEndlessWave}'
                                    : '∞ НОЧНОЙ ДОЗОР (БЕСКОНЕЧНЫЙ)',
                                isEndless: true,
                              ),
                            ),
                          ),

                          // Узлы уровней 1..100 + 101 Бесконечный
                          for (int step = 1; step <= 101; step++)
                            Positioned(
                              left: nodePositions[step - 1].dx -
                                  (step == 101 ? 36 : 27),
                              top: nodePositions[step - 1].dy -
                                  (step == 101 ? 36 : 27),
                              child: _LevelNodeButton(
                                step: step,
                                isUnlocked: step <= unlockedStep,
                                isCurrent: step == unlockedStep,
                                isBoss: step <= 100 &&
                                    RayonEconomy.isBossLevel(step),
                                isEndless: step == 101,
                                stars: step <= 100
                                    ? (state.levelStars[step] ?? 0)
                                    : 0,
                                onTap: () {
                                  if (step > unlockedStep) return;
                                  AudioService().playClick();
                                  state.startRunAtLevel(step);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const GameScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                                    // 2. Верхняя панель: Меню | Валюта с плюсиками | Настройки (с отступом от кнопок ВК)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                          14, topSafePadding + 8, 14, 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              AudioService().playClick();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141923)
                                    .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: const Color(0xFF333D4F), width: 1.5),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_back_ios_new_rounded,
                                      color: Colors.white, size: 13),
                                  SizedBox(width: 4),
                                  Text(
                                    'Меню',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          CurrencyBar(
                            showPlus: true,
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
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              AudioService().playClick();
                              showDialog(
                                context: context,
                                builder: (_) => const SettingsSubmenuDialog(),
                              );
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF141923)
                                    .withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: const Color(0xFF333D4F), width: 1.5),
                              ),
                              child: const Icon(Icons.settings_rounded,
                                  color: Color(0xFFFBBF24), size: 19),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 3. Нижняя панель (Арсенал, Альбом, Лавка)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            const Color(0xFF0E1218),
                            const Color(0xFF0E1218).withValues(alpha: 0.92),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: _MapBottomButton(
                                  icon: Icons.fitness_center_rounded,
                                  label: 'Арсенал',
                                  onTap: () {
                                    AudioService().playClick();
                                    showDialog(
                                      context: context,
                                      builder: (_) =>
                                          const ArsenalSubmenuDialog(),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MapBottomButton(
                                  icon: Icons.auto_stories_rounded,
                                  label: 'Альбом',
                                  badge: state.unclaimedAchievementsCount,
                                  onTap: () {
                                    AudioService().playClick();
                                    showDialog(
                                      context: context,
                                      builder: (_) =>
                                          const AlbumSubmenuDialog(),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _MapBottomButton(
                                  icon: Icons.storefront_rounded,
                                  label: 'Лавка',
                                  isGold: true,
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
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ZoneBackgroundTile extends StatelessWidget {
  final String imagePath;
  final bool isFirst;
  final bool isLast;

  const _ZoneBackgroundTile({
    required this.imagePath,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          imagePath,
          fit: BoxFit.cover,
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.08, 0.92, 1.0],
              colors: [
                isLast
                    ? const Color(0xFF0E1218)
                    : const Color(0xFF0E1218).withValues(alpha: 0.92),
                Colors.black.withValues(alpha: 0.22),
                Colors.black.withValues(alpha: 0.22),
                isFirst
                    ? const Color(0xFF0E1218)
                    : const Color(0xFF0E1218).withValues(alpha: 0.92),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MapPathPainter extends CustomPainter {
  final List<Offset> points;
  final int unlockedStep;

  _MapPathPainter({
    required this.points,
    required this.unlockedStep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final lockedPaint = Paint()
      ..color = const Color(0xFF64748B).withValues(alpha: 0.45)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final unlockedPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < points.length - 1; i++) {
      final isUnlockedSegment = (i + 1) < unlockedStep;
      _drawDashedLine(
        canvas,
        points[i],
        points[i + 1],
        isUnlockedSegment ? unlockedPaint : lockedPaint,
      );
    }
  }

    void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Paint paint) {
    const dashWidth = 6.0;
    const dashSpace = 6.0;
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance == 0) return;

    final unitX = dx / distance;
    final unitY = dy / distance;
    double progress = 0.0;

    while (progress < distance) {
      final start = Offset(p1.dx + unitX * progress, p1.dy + unitY * progress);
      final endProgress = math.min(progress + dashWidth, distance);
      final end =
          Offset(p1.dx + unitX * endProgress, p1.dy + unitY * endProgress);
      canvas.drawLine(start, end, paint);
      progress += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _MapPathPainter oldDelegate) =>
      oldDelegate.unlockedStep != unlockedStep;
}

class _ZoneBanner extends StatelessWidget {
  final String title;
  final bool isEndless;

  const _ZoneBanner({required this.title, this.isEndless = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isEndless
            ? const Color(0xFF2E1065).withValues(alpha: 0.94)
            : const Color(0xFF141923).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isEndless
              ? const Color(0xFFFBBF24)
              : const Color(0xFFD99B26).withValues(alpha: 0.7),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        title,
        style: TextStyle(
          color: isEndless ? Colors.white : const Color(0xFFFBBF24),
          fontWeight: FontWeight.w800,
          fontSize: 12,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _LevelNodeButton extends StatelessWidget {
  final int step;
  final bool isUnlocked;
  final bool isCurrent;
  final bool isBoss;
  final bool isEndless;
  final int stars;
  final VoidCallback onTap;

  const _LevelNodeButton({
    required this.step,
    required this.isUnlocked,
    required this.isCurrent,
    required this.isBoss,
    required this.isEndless,
    required this.stars,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = isEndless ? 72.0 : (isBoss ? 60.0 : 54.0);

    List<Color> bgGradient;
    Color borderColor;
    if (!isUnlocked) {
      bgGradient = [const Color(0xFF1E2430), const Color(0xFF141923)];
      borderColor = const Color(0xFF333D4F);
    } else if (isEndless) {
      bgGradient = [const Color(0xFF7C3AED), const Color(0xFF4C1D95)];
      borderColor = const Color(0xFFFBBF24);
    } else if (isBoss) {
      bgGradient = [const Color(0xFFDC2626), const Color(0xFF7F1D1D)];
      borderColor = const Color(0xFFFBBF24);
    } else if (isCurrent) {
      bgGradient = [const Color(0xFFFBBF24), const Color(0xFFD97706)];
      borderColor = const Color(0xFFFEF3C7);
    } else {
      bgGradient = [const Color(0xFF232C3D), const Color(0xFF161C27)];
      borderColor = const Color(0xFFD99B26);
    }

    return GestureDetector(
      onTap: isUnlocked ? onTap : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bgGradient,
          ),
          border: Border.all(
            color: borderColor,
            width: isCurrent || isBoss || isEndless ? 2.5 : 1.5,
          ),
          boxShadow: [
            if (isCurrent || isEndless)
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.45),
                blurRadius: 14,
                spreadRadius: 2,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Center(
          child: !isUnlocked
              ? Icon(
                  isEndless ? Icons.all_inclusive_rounded : Icons.lock_rounded,
                  color: const Color(0xFF64748B),
                  size: isEndless ? 26 : 18,
                )
              : isEndless
                  ? const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.all_inclusive_rounded,
                            color: Color(0xFFFBBF24), size: 26),
                        Text(
                          '101',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isBoss)
                          const Icon(Icons.local_fire_department_rounded,
                              color: Color(0xFFFBBF24), size: 14),
                        Text(
                          '$step',
                          style: TextStyle(
                            color: isCurrent
                                ? const Color(0xFF141923)
                                : const Color(0xFFF8FAFC),
                            fontWeight: FontWeight.w900,
                            fontSize: isBoss ? 14 : 15,
                            height: 1.0,
                          ),
                        ),
                        if (!isBoss && stars > 0) ...[
                          const SizedBox(height: 2),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              3,
                              (idx) => Icon(
                                Icons.star_rounded,
                                size: 9,
                                color: idx < stars
                                    ? (isCurrent
                                        ? const Color(0xFF141923)
                                        : const Color(0xFFFBBF24))
                                    : Colors.white24,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
        ),
      ),
    );
  }
}

class _MapBottomButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isGold;
  final int badge;
  final VoidCallback onTap;

  const _MapBottomButton({
    required this.icon,
    required this.label,
    this.isGold = false,
    this.badge = 0,
    required this.onTap,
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
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              gradient: isGold
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                    )
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1E2634), Color(0xFF141923)],
                    ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isGold
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFF333D4F),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isGold
                      ? const Color(0xFF141923)
                      : const Color(0xFFFBBF24),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: isGold
                        ? const Color(0xFF141923)
                        : const Color(0xFFF8FAFC),
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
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
