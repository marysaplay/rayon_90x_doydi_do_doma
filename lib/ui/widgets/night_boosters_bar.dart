import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/models/game_models.dart';
import '../../core/services/platform_store.dart';
import '../../providers/game_state.dart';

class NightBoostersBar extends StatelessWidget {
  final GlobalKey? firstBoosterKey;
  final VoidCallback? onFirstBoosterUsed;

  const NightBoostersBar({
    super.key,
    this.firstBoosterKey,
    this.onFirstBoosterUsed,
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
    final state = context.watch<GameState>();

    return Row(
      children: List.generate(GameCatalog.boosters.length, (idx) {
        final booster = GameCatalog.boosters[idx];
        final stock = state.boosterInventory[booster.type] ?? 0;
        final explicitPrice = PlatformStoreService.formatBoosterPrice(booster);
        final isBuying = state.purchasingProductId == booster.id;
        final hasStock = stock > 0;
        final accent = _colorForType(booster.type);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: idx == 0 ? 0 : 4,
              right: idx == GameCatalog.boosters.length - 1 ? 0 : 4,
            ),
            child: Stack(
              key: idx == 0 ? firstBoosterKey : null,
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: isBuying
                      ? null
                      : () async {
                          await state.useOrBuyBooster(booster);
                          if (idx == 0) {
                            onFirstBoosterUsed?.call();
                          }
                        },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 6,
                    ),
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
                                      : const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  hasStock ? 'Применить' : explicitPrice,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: hasStock
                                        ? accent
                                        : const Color(0xFFFBBF24),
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
            ),
          ),
        );
      }),
    );
  }
}
