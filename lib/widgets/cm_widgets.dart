import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/models.dart';

class TeamBadge extends StatelessWidget {
  final TeamData team;
  final double size;

  const TeamBadge({super.key, required this.team, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final primary = Color(team.primaryColorHex);
    final accent = Color(team.accentColorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, primary.withValues(alpha: 0.72)],
        ),
        border: Border.all(color: accent, width: 2.2),
      ),
      alignment: Alignment.center,
      child: Text(
        team.code,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.27,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const StatPill({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: CMTheme.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CMTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color ?? CMTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                color: CMTheme.textMuted,
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DeliveryChip extends StatelessWidget {
  final String text;

  const DeliveryChip({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    Color bg = CMTheme.surfaceLight;
    Color fg = CMTheme.textPrimary;
    if (text == 'W') {
      bg = CMTheme.red;
      fg = Colors.white;
    } else if (text == '6') {
      bg = CMTheme.gold;
      fg = const Color(0xFF1A1400);
    } else if (text == '4') {
      bg = CMTheme.green;
      fg = const Color(0xFF042114);
    } else if (text.contains('Wd') || text.contains('Nb')) {
      bg = CMTheme.orange;
      fg = Colors.white;
    }
    return Container(
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w900),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: CMTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
