import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/vk_social_service.dart';
import '../../core/ui/adaptive_wrapper.dart';
import '../../providers/game_state.dart';
import '../widgets/submenus_dialogs.dart';
import 'level_map_screen.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Ленивый прогрев фона 1-й локации и иконок бустеров после отрисовки меню
      precacheImage(const AssetImage('assets/images/backgrounds/loc_1_transition.webp'), context).catchError((_) {});
      precacheImage(const AssetImage('assets/images/items/booster_flashlight.webp'), context).catchError((_) {});
      precacheImage(const AssetImage('assets/images/items/booster_garlic.webp'), context).catchError((_) {});
      precacheImage(const AssetImage('assets/images/items/booster_tarhun.webp'), context).catchError((_) {});
    });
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
    final hasProgress = state.maxUnlockedLevel > 1;
    final isVk = VkSocialService().isVkPlatform;

    return GameSafeScaffold(
      backgroundColor: const Color(0xFF12171D),
      backgroundAsset: 'assets/images/backgrounds/menu_transition.webp',
      child: Column(
        children: [
          // Верхняя панель: Настройки | Профиль ВК | Баланс Мелочи и Жетонов (.webp)
          Row(
            children: [
              _topIconBtn(Icons.settings, () => showDialog(context: context, builder: (_) => const SettingsSubmenuDialog())),
              const SizedBox(width: 6),
              if (isVk && state.vkProfile != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFF2B4C6F), borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    'VK: ${state.vkProfile!.firstName}',
                    style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              const Spacer(),
              _currencyPill('assets/images/ui/currency_coins.webp', '🪙', '${state.coins} Мел.'),
              const SizedBox(width: 6),
              _currencyPill('assets/images/ui/currency_token.webp', '🚇', '${state.tokens} Жет.'),
            ],
          ),
          const Spacer(flex: 2),

          // Вывеска игры
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B3B2B).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF69F0AE), width: 2.5),
              boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 5))],
            ),
            child: const Column(
              children: [
                Text(
                  'РАЙОН 90-х',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 1.2),
                ),
                SizedBox(height: 2),
                Text(
                  'ДОЙДИ ДО ДОМА',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF69F0AE), letterSpacing: 1.5),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Ежедневный бонус: Ночной таксофон (чистый текст без мелкой иконки)
          GestureDetector(
            onTap: () => state.claimDailyPayphone(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: state.dailyBonusAvailable ? const Color(0xFFD9822B) : const Color(0xFF1E262E),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFD54F)),
              ),
              child: Text(
                state.dailyBonusAvailable
                    ? 'Таксофон звонит! Забрать бонус дня'
                    : 'Таксофон молчит (бонус дня получен)',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),

          const Spacer(flex: 2),

          if (hasProgress) ...[
            _primaryBtn(
              label: 'ПРОДОЛЖИТЬ (Шаг ${state.maxUnlockedLevel})',
              color: const Color(0xFF2E6F40),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LevelMapScreen())),
            ),
            const SizedBox(height: 10),
          ],

          _primaryBtn(
            label: hasProgress ? 'КАРТА МАРШРУТА (100 УР.)' : 'ВЫЙТИ В НОЧЬ (ИГРАТЬ)',
            color: hasProgress ? const Color(0xFF2B6CB0) : const Color(0xFF2E6F40),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LevelMapScreen())),
          ),
          const SizedBox(height: 12),

                    // Нижний ряд навигации (Арсенал, Альбом, Лавка — чистые текстовые кнопки)
          Row(
            children: [
              Expanded(
                child: _bottomNavBtn(
                  label: 'Арсенал',
                  onTap: () => showDialog(context: context, builder: (_) => const ArsenalSubmenuDialog()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bottomNavBtn(
                  label: 'Альбом',
                  badge: state.unclaimedAchievementsCount,
                  onTap: () => showDialog(context: context, builder: (_) => const AlbumSubmenuDialog()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _bottomNavBtn(
                  label: 'Лавка',
                  onTap: () => showDialog(context: context, builder: (_) => const ShopSubmenuDialog()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topIconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFF1E262E),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF455A64)),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      );

  Widget _currencyPill(String assetPath, String fallbackEmoji, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFF1E262E),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF455A64)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAssetIcon(assetPath, fallbackEmoji, 15),
            const SizedBox(width: 4),
            Text(text, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFFFD54F))),
          ],
        ),
      );

  Widget _primaryBtn({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFF69F0AE), width: 1.5),
            ),
          ),
          onPressed: onTap,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
              maxLines: 1,
            ),
          ),
        ),
      );

  Widget _bottomNavBtn({
    required String label,
    required VoidCallback onTap,
    int badge = 0,
  }) =>
      Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E262E),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: Color(0xFF455A64)),
                ),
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
          ),
          if (badge > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: Text('$badge', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
        ],
      );
}
