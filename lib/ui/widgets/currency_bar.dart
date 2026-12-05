import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/audio_service.dart';
import '../../providers/game_state.dart';

class CurrencyBar extends StatelessWidget {
  final bool showPlus;
  final bool compact;
  final VoidCallback? onCoinsTap;
  final VoidCallback? onTokensTap;

  const CurrencyBar({
    super.key,
    this.showPlus = true,
    this.compact = false,
    this.onCoinsTap,
    this.onTokensTap,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GameState>();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _CurrencyPill(
          icon: Icons.monetization_on_rounded,
          iconColor: const Color(0xFFFBBF24),
          amount: state.coins,
          showPlus: showPlus,
          compact: compact,
          onTap: onCoinsTap,
        ),
        SizedBox(width: compact ? 6 : 8),
        _CurrencyPill(
          icon: Icons.toll_rounded,
          iconColor: const Color(0xFF38BDF8),
          amount: state.tokens,
          showPlus: showPlus,
          compact: compact,
          onTap: onTokensTap,
        ),
      ],
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final int amount;
  final bool showPlus;
  final bool compact;
  final VoidCallback? onTap;

  const _CurrencyPill({
    required this.icon,
    required this.iconColor,
    required this.amount,
    required this.showPlus,
    required this.compact,
    this.onTap,
  });

  String _formatAmount(int value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(1)}B';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 10000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return '$value';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap == null
          ? null
          : () {
              AudioService().playClick();
              onTap!();
            },
      child: Container(
        padding: EdgeInsets.only(
          left: compact ? 7 : 9,
          right: showPlus ? 4 : (compact ? 8 : 10),
          top: compact ? 4 : 5,
          bottom: compact ? 4 : 5,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF141923).withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF333D4F),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: compact ? 15 : 17),
            SizedBox(width: compact ? 4 : 5),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: compact ? 46 : 64),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatAmount(amount),
                  style: TextStyle(
                    fontSize: compact ? 11.5 : 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                ),
              ),
            ),
            if (showPlus) ...[
              SizedBox(width: compact ? 4 : 6),
              Container(
                width: compact ? 16 : 18,
                height: compact ? 16 : 18,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: const Color(0xFF141923),
                  size: compact ? 12 : 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
