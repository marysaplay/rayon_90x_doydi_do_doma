import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/data/game_catalog.dart';
import '../../core/economy/rayon_economy.dart';
import '../../core/models/game_models.dart';
import '../../core/services/platform_store.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';
import '../widgets/submenus_dialogs.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _dialogOpened = false;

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
    final card = state.currentCard;

    if ((state.isStageVictory || state.isRunDefeat) && !_dialogOpened) {
      _dialogOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (state.isStageVictory) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => VictorySubmenuDialog(
              onNext: () {
                _dialogOpened = false;
                state.startRunAtLevel(state.currentLevel + 1);
              },
              onExitToMenu: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          );
        } else {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => DefeatSubmenuDialog(
              onRestart: () {
                _dialogOpened = false;
                state.startRunAtLevel(1);
              },
              onExitToMenu: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ).then((_) {
            if (!state.isRunDefeat) _dialogOpened = false;
          });
        }
      });
    }

    final locIdx = RayonEconomy.getLocationIndex(state.currentLevel);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openPause(context, state);
      },
      child: GameSafeScaffold(
        backgroundColor: const Color(0xFF12171D),
        backgroundAsset: _getBgForLocation(locIdx),
        child: Column(
          children: [
            // 1. Верхний HUD (Пауза | Локация и Шаг | Монеты)
            Row(
              children: [
                GestureDetector(
                  onTap: () => _openPause(context, state),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E262E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF455A64)),
                    ),
                    child: const Icon(Icons.pause, color: Colors.white, size: 19),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E262E),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF455A64)),
                    ),
                    child: Text(
                      '${RayonEconomy.getLocationName(state.currentLevel)} • Шаг ${state.currentLevel}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E262E),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF455A64)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildAssetIcon('assets/images/ui/currency_coins.webp', '🪙', 16),
                      const SizedBox(width: 4),
                      Text(
                        '${state.coins}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // 2. Шкалы выживания (Рассудок и Силы с .webp иконками)
            Row(
              children: [
                Expanded(
                  child: _statBar(
                    iconPath: 'assets/images/ui/icon_sanity.webp',
                    fallbackEmoji: '🧠',
                    label: 'Рассудок',
                    val: state.sanity,
                    barColor: Colors.cyanAccent,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statBar(
                    iconPath: 'assets/images/ui/icon_stamina.webp',
                    fallbackEmoji: '👟',
                    label: 'Силы',
                    val: state.stamina,
                    barColor: Colors.lightGreenAccent,
                  ),
                ),
              ],
            ),

            if (state.currentLevel > 100) ...[
              const SizedBox(height: 4),
              Text(
                RayonEconomy.getEndlessModifier(state.currentLevel),
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F)),
              ),
            ],
            const SizedBox(height: 8),

                        // 3. Карточка встречи
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: card == null
                    ? const SizedBox.shrink()
                    : Container(
                        key: ValueKey('${card.id}_${state.currentLevel}'),
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E262E).withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: card.isBoss ? const Color(0xFFFF5252) : const Color(0xFF69F0AE),
                            width: card.isBoss ? 2.5 : 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: card.isBoss ? const Color(0xFFC94A4A) : const Color(0xFF141A20),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                card.name,
                                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Image.asset(
                                  card.assetPath,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Center(
                                    child: Text(card.emoji, style: const TextStyle(fontSize: 64)),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF141A20),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                card.replica,
                                style: const TextStyle(fontSize: 12.5, color: Colors.white, height: 1.25),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 6),

            // 4. Карманные артефакты забега (с .webp картинками из items/)
            if (state.pocketArtifacts.isNotEmpty) ...[
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.pocketArtifacts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final art = state.pocketArtifacts[idx];
                    final isMatch = card?.solveArtifactId == art.id;
                    return GestureDetector(
                      onTap: () => state.usePocketArtifact(art),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: isMatch ? const Color(0xFFD9822B) : const Color(0xFF263238),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isMatch ? Colors.yellowAccent : Colors.white30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildAssetIcon(art.assetPath, art.emoji, 18),
                            const SizedBox(width: 5),
                            Text(
                              '${art.name}${isMatch ? " (Козырь!)" : ""}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
            ],

            // 5. 3 кнопки действий (Договориться / Втащить / Убежать)
            if (card != null) ...[
              _actionChoiceBtn(
                state: state,
                action: RouteAction.negotiate,
                iconPath: 'assets/images/ui/perk_speech.webp',
                fallbackEmoji: '🗣️',
                prefix: 'Договориться',
                subtitle: card.negotiateText,
                color: const Color(0xFF2B6CB0),
              ),
              const SizedBox(height: 5),
              _actionChoiceBtn(
                state: state,
                action: RouteAction.fight,
                iconPath: 'assets/images/ui/perk_fist.webp',
                fallbackEmoji: '🥊',
                prefix: 'Втащить',
                subtitle: card.fightText,
                color: const Color(0xFFC94A4A),
              ),
              const SizedBox(height: 5),
              _actionChoiceBtn(
                state: state,
                action: RouteAction.run,
                iconPath: 'assets/images/ui/perk_abibas.webp',
                fallbackEmoji: '🏃',
                prefix: 'Убежать',
                subtitle: card.runText,
                color: const Color(0xFF2E6F40),
              ),
            ],
            const SizedBox(height: 8),

                        // 6. Нижняя панель бустеров (с .webp картинками и явной ценой для модерации ВК)
            Row(
              children: GameCatalog.boosters.map((b) {
                final stock = state.boosterInventory[b.type] ?? 0;
                final priceLabel = PlatformStoreService.formatBoosterPrice(b);
                final isBuying = state.purchasingProductId == b.id;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: stock > 0 ? const Color(0xFF37474F) : const Color(0xFFD9822B),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: Color(0xFFFFD54F), width: 1),
                          ),
                        ),
                        onPressed: isBuying ? null : () => state.useOrBuyBooster(b),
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
                                        _buildAssetIcon(b.assetPath, b.emoji, 18),
                                        const SizedBox(width: 4),
                                        Text(
                                          b.name,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      stock > 0 ? 'Запас: $stock ($priceLabel)' : priceLabel,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFFFD54F),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBar({
    required String iconPath,
    required String fallbackEmoji,
    required String label,
    required int val,
    required Color barColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF1E262E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF37474F)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAssetIcon(iconPath, fallbackEmoji, 14),
                  const SizedBox(width: 4),
                  Text(label, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                ],
              ),
              Text('$val%', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: barColor)),
            ],
          ),
          const SizedBox(height: 3),
          LinearProgressIndicator(
            value: (val / 100).clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: Colors.black38,
            color: val <= 25 ? Colors.redAccent : barColor,
          ),
        ],
      ),
    );
  }

  Widget _actionChoiceBtn({
    required GameState state,
    required RouteAction action,
    required String iconPath,
    required String fallbackEmoji,
    required String prefix,
    required String subtitle,
    required Color color,
  }) {
    final perkType = action == RouteAction.negotiate
        ? PerkType.speech
        : (action == RouteAction.fight ? PerkType.fist : PerkType.sneakers);
    final pct = (RayonEconomy.calculateSuccessChance(
              level: state.currentLevel,
              action: action,
              perkLevel: state.perkLevels[perkType] ?? 0,
              sanity: state.sanity,
              stamina: state.stamina,
              hasTracksuit: state.hasTracksuit,
            ) *
            100)
        .round();

    final pctHint = state.flashlightActiveOnCard ? ' [$pct%]' : '';

    return SizedBox(
      width: double.infinity,
      height: 38,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: state.isActionLocked ? null : () => state.performAction(action),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAssetIcon(iconPath, fallbackEmoji, 18),
              const SizedBox(width: 6),
              Text(
                '$prefix$pctHint: $subtitle',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                maxLines: 1,
              ),
            ],
          ),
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
          state.startRunAtLevel(1);
        },
        onExitToMenu: () => Navigator.of(context).popUntil((r) => r.isFirst),
      ),
    );
  }
}
