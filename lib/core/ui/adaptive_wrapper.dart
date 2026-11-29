import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/game_models.dart';
import '../services/platform_store.dart';

class GameSafeScaffold extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final String? backgroundAsset;

  const GameSafeScaffold({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xFF12171D),
    this.backgroundAsset,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final isVkWeb = kIsWeb && PlatformStoreService.currentPlatform == AppPlatform.vk;
    final isIosWeb = kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    // 1. Системные вырезы iPhone 13, 16-18 (Dynamic Island / Notch) и Android
    double topInset = mq.padding.top;
    double bottomInset = mq.padding.bottom;

    // 2. В VK Web в правом верхнем углу висит капсула кнопок ВК [ ••• | × ]
    if (isVkWeb) {
      topInset = topInset < 44.0 ? 44.0 : topInset + 36.0;
    } else if (topInset == 0) {
      topInset = 10.0;
    }

    // 3. Буфер снизу для мобильного Safari на iPhone
    if (isIosWeb) {
      bottomInset = bottomInset < 16.0 ? 16.0 : bottomInset + 8.0;
    } else if (bottomInset == 0) {
      bottomInset = 10.0;
    }

    // 4. Ограничиваем системный масштаб текста на основных экранах
    final clampedScaler = mq.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.05);

    return MediaQuery(
      data: mq.copyWith(textScaler: clampedScaler),
      child: Scaffold(
        backgroundColor: backgroundColor,
        resizeToAvoidBottomInset: false,
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: backgroundColor,
            image: backgroundAsset != null
                ? DecorationImage(
                    image: AssetImage(backgroundAsset!),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.45), BlendMode.darken),
                  )
                : null,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: EdgeInsets.only(
                  top: topInset,
                  bottom: bottomInset,
                  left: 10,
                  right: 10,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Компактная обёртка для всех всплывающих окон, меню и подменю.
/// Жестко фиксирует масштаб шрифта (1.0 / 0.92), чтобы текст не раздувался на iPhone и Android.
class AdaptiveDialogBox extends StatelessWidget {
  final String title;
  final Widget content;
  final VoidCallback? onClose;

  const AdaptiveDialogBox({
    super.key,
    required this.title,
    required this.content,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final dialogScale = mq.size.width <= 360 ? 0.92 : 1.0;

    return MediaQuery(
      data: mq.copyWith(textScaler: TextScaler.linear(dialogScale)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 360,
            maxHeight: mq.size.height * 0.76,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1E262E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF69F0AE), width: 2),
              boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Компактная шапка подменю (15 px)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFF141A20),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                    border: Border(bottom: BorderSide(color: Color(0xFF2E3B47), width: 1.5)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.15,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onClose ?? () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC94A4A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
