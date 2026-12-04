import 'package:flutter/material.dart';
import '../../core/services/audio_service.dart';

class TutorialStepData {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final bool requireTargetTap;
  final VoidCallback? onTargetTap;

  const TutorialStepData({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    this.requireTargetTap = false,
    this.onTargetTap,
  });
}

class TutorialOverlay extends StatefulWidget {
  final List<TutorialStepData> steps;
  final int currentStepIndex;
  final VoidCallback onNextStep;
  final VoidCallback onSkip;

  const TutorialOverlay({
    super.key,
    required this.steps,
    required this.currentStepIndex,
    required this.onNextStep,
    required this.onSkip,
  });

  @override
  State<TutorialOverlay> createState() => _TutorialOverlayState();
}

class _TutorialOverlayState extends State<TutorialOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Rect? _targetRect;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
  }

  @override
  void didUpdateWidget(covariant TutorialOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStepIndex != widget.currentStepIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measureTarget());
    }
  }

  void _measureTarget() {
    if (!mounted || widget.steps.isEmpty) return;
    final idx = widget.currentStepIndex.clamp(0, widget.steps.length - 1);
    final key = widget.steps[idx].targetKey;
    final targetCtx = key.currentContext;
    final overlayObj = context.findRenderObject();

    if (targetCtx != null && overlayObj is RenderBox) {
      final targetBox = targetCtx.findRenderObject();
      if (targetBox is RenderBox && targetBox.hasSize) {
        final topLeft =
            targetBox.localToGlobal(Offset.zero, ancestor: overlayObj);
        setState(() {
          _targetRect = (topLeft & targetBox.size).inflate(5);
        });
        return;
      }
    }
    setState(() => _targetRect = null);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTargetTap(TutorialStepData step) {
    AudioService().playClick();
    step.onTargetTap?.call();
    widget.onNextStep();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();
    final idx = widget.currentStepIndex.clamp(0, widget.steps.length - 1);
    final step = widget.steps[idx];

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenH = constraints.maxHeight;
        final rect = _targetRect;
        final showCardAtTop = rect != null && rect.center.dy > screenH * 0.48;

        return Stack(
          children: [
            // 1. Тёмная подложка с вырезом вокруг целевого элемента
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: step.requireTargetTap
                    ? null
                    : () {
                        AudioService().playClick();
                        widget.onNextStep();
                      },
                child: CustomPaint(
                  painter: _SpotlightHolePainter(holeRect: rect),
                ),
              ),
            ),

            // 2. Пульсирующая золотая рамка и кликабельная зона подсветки
            if (rect != null)
              Positioned.fromRect(
                rect: rect,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _handleTargetTap(step),
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, _) {
                      final glow = 0.45 + (_pulseController.value * 0.45);
                      return Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(0xFFFBBF24),
                            width: 2.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFBBF24)
                                  .withValues(alpha: glow),
                              blurRadius: 14,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

            // 3. Анимированный указатель пальца при необходимости нажатия
            if (rect != null && step.requireTargetTap)
              Positioned(
                left: rect.center.dx - 16,
                top: showCardAtTop ? rect.top - 34 : rect.bottom + 4,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final dy = (_pulseController.value - 0.5) * 8;
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: child,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBBF24),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.6),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.touch_app_rounded,
                        color: Color(0xFF141923),
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),

            // 4. Карточка подсказки
            Positioned(
              left: 16,
              right: 16,
              top: showCardAtTop ? 56 : null,
              bottom: showCardAtTop ? null : 24,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF141923).withValues(alpha: 0.97),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFFBBF24),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.75),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                step.icon,
                                color: const Color(0xFFFBBF24),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                step.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E2634),
                                borderRadius: BorderRadius.circular(10),
                              ),
                                                            child: Text(
                                '${idx + 1}/${widget.steps.length}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFFBBF24),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          step.description,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFFE2E8F0),
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () {
                                AudioService().playClick();
                                widget.onSkip();
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 6),
                                child: Text(
                                  'Пропустить',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ),
                            if (step.requireTargetTap)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF59E0B)
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFBBF24)
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: const Text(
                                  'Нажми на подсветку ↑',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFFBBF24),
                                  ),
                                ),
                              )
                            else
                              GestureDetector(
                                onTap: () {
                                  AudioService().playClick();
                                  widget.onNextStep();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 8),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFBBF24),
                                        Color(0xFFD97706),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Text(
                                    'Понятно',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF141923),
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
    );
  }
}

class _SpotlightHolePainter extends CustomPainter {
  final Rect? holeRect;

  const _SpotlightHolePainter({this.holeRect});

  @override
  void paint(Canvas canvas, Size size) {
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.72);

    final fullPath = Path()..addRect(Offset.zero & size);

    if (holeRect != null) {
      final holePath = Path()
        ..addRRect(
          RRect.fromRectAndRadius(holeRect!, const Radius.circular(14)),
        );
      final combined =
          Path.combine(PathOperation.difference, fullPath, holePath);
      canvas.drawPath(combined, overlayPaint);
    } else {
      canvas.drawPath(fullPath, overlayPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpotlightHolePainter oldDelegate) =>
      oldDelegate.holeRect != holeRect;
}
