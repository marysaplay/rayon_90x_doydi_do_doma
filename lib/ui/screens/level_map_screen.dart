import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';
import '../widgets/submenus_dialogs.dart';
import 'game_screen.dart';

class LevelMapScreen extends StatefulWidget {
  const LevelMapScreen({super.key});

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final lvl = context.read<GameState>().maxUnlockedLevel;
    _scrollController = ScrollController(initialScrollOffset: max(0.0, (lvl - 3) * 84.0));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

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

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();
    final totalNodes = max(101, state.maxUnlockedLevel + 5);

    return GameSafeScaffold(
      backgroundColor: const Color(0xFF141A20),
      backgroundAsset: 'assets/images/backgrounds/map_tile_road.webp',
      child: Column(
        children: [
          // Верхняя панель: Назад в меню | Прогресс и валюты (.webp) | Настройки
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E262E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF455A64)),
                  ),
                  child: const Text('← Меню', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E262E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF69F0AE)),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Шаг ${state.maxUnlockedLevel}/100 • ',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F)),
                        ),
                        _buildAssetIcon('assets/images/ui/currency_coins.webp', '🪙', 14),
                        Text(
                          ' ${state.coins} • ',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F)),
                        ),
                        _buildAssetIcon('assets/images/ui/currency_token.webp', '🚇', 14),
                        Text(
                          ' ${state.tokens}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () => showDialog(context: context, builder: (_) => const SettingsSubmenuDialog()),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E262E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF455A64)),
                  ),
                  child: const Icon(Icons.settings, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Карта-змейка на 100 уровней + бесконечный режим
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              reverse: true,
              itemCount: totalNodes,
              itemBuilder: (context, index) {
                final level = index + 1;
                final isUnlocked = level <= state.maxUnlockedLevel;
                final isCurrent = level == state.maxUnlockedLevel;
                final stars = state.levelStars[level] ?? 0;
                final isBoss = RayonEconomy.isBossLevel(level);
                final isLocHeader = (level - 1) % 20 == 0 && level <= 100;
                final isEndlessHeader = level == 101;
                final xOffset = sin(index * 0.72) * 90.0;

                return Column(
                  children: [
                    if (isLocHeader || isEndlessHeader)
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: isEndlessHeader ? const Color(0xFFD9822B) : const Color(0xFF1B3B2B),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF69F0AE)),
                        ),
                        child: Text(
                          isEndlessHeader ? '∞ НОЧНОЙ ДОЗОР (БЕСКОНЕЧНЫЙ РЕЖИМ)' : RayonEconomy.getLocationName(level),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    Transform.translate(
                      offset: Offset(xOffset, 0),
                      child: GestureDetector(
                        onTap: isUnlocked
                            ? () {
                                state.startRunAtLevel(level);
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GameScreen()));
                              }
                            : null,
                        child: Container(
                          width: isBoss ? 72 : 62,
                          height: isBoss ? 72 : 62,
                          margin: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: !isUnlocked
                                ? Colors.blueGrey.shade900
                                : isCurrent
                                    ? const Color(0xFF2E6F40)
                                    : isBoss
                                        ? const Color(0xFFC94A4A)
                                        : const Color(0xFF2B6CB0),
                            border: Border.all(
                              color: isCurrent ? const Color(0xFFFFD54F) : Colors.white70,
                              width: isCurrent ? 3 : 1.5,
                            ),
                            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 3))],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (!isUnlocked)
                                const Icon(Icons.lock, color: Colors.white54, size: 18)
                              else ...[
                                Text(
                                  isBoss ? '☠️ $level' : (level > 100 ? '∞ $level' : '$level'),
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                                Text(
                                  '★' * stars + '☆' * (3 - stars),
                                  style: const TextStyle(fontSize: 9.5, color: Color(0xFFFFD54F)),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

                    // Нижняя панель (чистые текстовые кнопки без мелких иконок)
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _mapFooterBtn(
                  label: 'Арсенал',
                  color: const Color(0xFF2B6CB0),
                  onTap: () => showDialog(context: context, builder: (_) => const ArsenalSubmenuDialog()),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _mapFooterBtn(
                  label: 'Альбом',
                  color: const Color(0xFF455A64),
                  onTap: () => showDialog(context: context, builder: (_) => const AlbumSubmenuDialog()),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _mapFooterBtn(
                  label: 'Лавка',
                  color: const Color(0xFFD9822B),
                  onTap: () => showDialog(context: context, builder: (_) => const ShopSubmenuDialog()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mapFooterBtn({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        height: 42,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: onTap,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
              maxLines: 1,
            ),
          ),
        ),
      );
}
