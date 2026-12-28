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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: primary,
        border: Border.all(color: CMTheme.border, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        team.code,
        style: TextStyle(
          fontFamily: CMTheme.displayFont,
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.30,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: CMTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(CMTheme.radiusSm),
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
              style: CMTheme.displayStyle(
                size: 19,
                color: color ?? CMTheme.chalk,
              ),
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: CMTheme.labelStyle(size: 9, color: CMTheme.sage),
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
    Color bg = CMTheme.surface;
    Color fg = CMTheme.chalk;
    if (text == 'W') {
      bg = CMTheme.wicket;
      fg = Colors.white;
    } else if (text == '6') {
      bg = CMTheme.gold;
      fg = const Color(0xFF141108);
    } else if (text == '4') {
      bg = CMTheme.lime;
      fg = CMTheme.onLime;
    } else if (text.contains('Wd') || text.contains('Nb')) {
      bg = CMTheme.surfaceElevated;
      fg = CMTheme.gold;
    }
    return Container(
      constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: CMTheme.border.withValues(alpha: 0.7)),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: CMTheme.displayFont,
          color: fg,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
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
            style: CMTheme.labelStyle(size: 11, letterSpacing: 1.3),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
