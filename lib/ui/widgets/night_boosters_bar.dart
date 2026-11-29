import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/services/platform_store.dart';
import '../../providers/game_state.dart';

class NightBoostersBar extends StatelessWidget {
  const NightBoostersBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();

    return Row(
      children: GameCatalog.boosters.map((booster) {
        final stock = state.boosterInventory[booster.type] ?? 0;
        // Формируем явную цену: в ВК -> "1 голос" / "2 голоса" / "3 голоса"
        final explicitPrice = PlatformStoreService.formatBoosterPrice(booster);
        final isBuying = state.purchasingProductId == booster.id;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: SizedBox(
              height: 46,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: stock > 0
                      ? const Color(0xFF37474F) // Есть в рюкзаке
                      : const Color(0xFFD9822B), // Покупка за голоса ВК / рубли / Яны
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: Color(0xFFFFD54F), width: 1),
                  ),
                ),
                onPressed: isBuying ? null : () => state.useOrBuyBooster(booster),
                child: isBuying
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  booster.assetPath,
                                  width: 18,
                                  height: 18,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Text(
                                    booster.emoji,
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  booster.name,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                  maxLines: 1,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 2),
                          // Строгое требование модерации ВК: цена видна до клика
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              stock > 0 ? 'Запас: $stock ($explicitPrice)' : explicitPrice,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFFFD54F),
                                height: 1.1,
                              ),
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
