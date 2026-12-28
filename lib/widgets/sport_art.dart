import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../core/models.dart';

/// Bold athletic CricketMania wordmark with diagonal energy ribbon & seam ball emblem.
class CricketManiaWordmark extends StatelessWidget {
  final double scale;

  const CricketManiaWordmark({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      alignment: Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CMTheme.orange,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: const Text(
                  'PRO ARCADE',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: CMTheme.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Stack(
            children: [
              Text(
                'CRICKET',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  height: 0.90,
                  letterSpacing: 1.2,
                  foreground: Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = 6
                    ..color = const Color(0xFF060B16),
                ),
              ),
              const Text(
                'CRICKET',
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  height: 0.90,
                  letterSpacing: 1.2,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              colors: [Color(0xFFFFD659), Color(0xFFFF7A1A)],
            ).createShader(rect),
            child: const Text(
              'MANIA',
              style: TextStyle(
                fontSize: 46,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                height: 0.88,
                letterSpacing: 2.2,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Colors.black54,
                    offset: Offset(0, 4),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Unique vector shield crest for each of the 8 fictional city teams.
class TeamCrest extends StatelessWidget {
  final TeamData team;
  final double size;

  const TeamCrest({super.key, required this.team, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: CustomPaint(
        painter: _TeamCrestPainter(team: team),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: size * 0.08),
            child: Text(
              team.code,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                fontSize: size * 0.27,
                letterSpacing: 0.4,
                shadows: const [
                  Shadow(
                    color: Colors.black87,
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamCrestPainter extends CustomPainter {
  final TeamData team;

  _TeamCrestPainter({required this.team});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final primary = Color(team.primaryColorHex);
    final accent = Color(team.accentColorHex);

    final shield = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.94, h * 0.14)
      ..quadraticBezierTo(w * 0.94, h * 0.64, w * 0.5, h * 0.98)
      ..quadraticBezierTo(w * 0.06, h * 0.64, w * 0.06, h * 0.14)
      ..close();

    // Outer metallic border glow
    canvas.drawPath(
      shield,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.drawPath(
      shield,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, Color.lerp(primary, Colors.black, 0.35)!],
        ).createShader(Offset.zero & size),
    );

    // Inner diagonal stripe unique by team
    canvas.save();
    canvas.clipPath(shield);
    final stripePaint = Paint()..color = accent.withValues(alpha: 0.55);
    switch (team.id) {
      case 'hyd': // Lightning bolt slant
        final bolt = Path()
          ..moveTo(w * 0.58, 0)
          ..lineTo(w * 0.34, h * 0.48)
          ..lineTo(w * 0.52, h * 0.48)
          ..lineTo(w * 0.30, h)
          ..lineTo(w * 0.72, h * 0.42)
          ..lineTo(w * 0.50, h * 0.42)
          ..close();
        canvas.drawPath(bolt, stripePaint);
      case 'mum': // Harbor chevrons
        for (var i = 0; i < 2; i++) {
          final dy = h * (0.28 + i * 0.24);
          canvas.drawPath(
            Path()
              ..moveTo(0, dy + h * 0.12)
              ..lineTo(w * 0.5, dy)
              ..lineTo(w, dy + h * 0.12)
              ..lineTo(w, dy + h * 0.22)
              ..lineTo(w * 0.5, dy + h * 0.10)
              ..lineTo(0, dy + h * 0.22)
              ..close(),
            stripePaint,
          );
        }
      case 'che': // Royal crown top band
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.28), stripePaint);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.26),
          w * 0.14,
          Paint()..color = Colors.white.withValues(alpha: 0.25),
        );
      case 'blr': // Twin vertical racing stripes
        canvas.drawRect(Rect.fromLTWH(w * 0.24, 0, w * 0.16, h), stripePaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.60, 0, w * 0.16, h), stripePaint);
      default: // Bold athletic sash
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.15, h)
            ..lineTo(w * 0.85, 0)
            ..lineTo(w * 1.1, 0)
            ..lineTo(w * 0.40, h)
            ..close(),
          stripePaint,
        );
    }

    // Gloss highlight
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.36)
        ..quadraticBezierTo(w * 0.5, h * 0.26, 0, h * 0.42)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.restore();

    // Crisp rim stroke
    canvas.drawPath(
      shield,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2.0, w * 0.055)
        ..color = Color.lerp(accent, Colors.white, 0.35)!,
    );
  }

  @override
  bool shouldRepaint(covariant _TeamCrestPainter old) => old.team.id != team.id;
}

/// Illustrated cricket jersey preview for Locker & Match Setup.
class JerseyPreview extends StatelessWidget {
  final Color primary;
  final Color secondary;
  final String code;
  final double size;

  const JerseyPreview({
    super.key,
    required this.primary,
    required this.secondary,
    required this.code,
    this.size = 64,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _JerseyPainter(primary: primary, secondary: secondary),
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(top: size * 0.08),
            child: Text(
              code,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.18,
                letterSpacing: 0.5,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 3)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _JerseyPainter extends CustomPainter {
  final Color primary;
  final Color secondary;

  _JerseyPainter({required this.primary, required this.secondary});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final body = Path()
      ..moveTo(w * 0.30, h * 0.10)
      ..lineTo(w * 0.06, h * 0.24)
      ..lineTo(w * 0.18, h * 0.44)
      ..lineTo(w * 0.28, h * 0.38)
      ..lineTo(w * 0.26, h * 0.90)
      ..lineTo(w * 0.74, h * 0.90)
      ..lineTo(w * 0.72, h * 0.38)
      ..lineTo(w * 0.82, h * 0.44)
      ..lineTo(w * 0.94, h * 0.24)
      ..lineTo(w * 0.70, h * 0.10)
      ..quadraticBezierTo(w * 0.5, h * 0.24, w * 0.30, h * 0.10)
      ..close();

    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [primary, Color.lerp(primary, Colors.black, 0.28)!],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.clipPath(body);
    // Side athletic panels
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.36, w * 0.09, h * 0.6),
      Paint()..color = secondary,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.67, h * 0.36, w * 0.09, h * 0.6),
      Paint()..color = secondary,
    );
    // Chest chevron
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.22, h * 0.32)
        ..lineTo(w * 0.5, h * 0.44)
        ..lineTo(w * 0.78, h * 0.32)
        ..lineTo(w * 0.78, h * 0.42)
        ..lineTo(w * 0.5, h * 0.54)
        ..lineTo(w * 0.22, h * 0.42)
        ..close(),
      Paint()..color = secondary.withValues(alpha: 0.75),
    );
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    // Collar trim
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.33, h * 0.11)
        ..quadraticBezierTo(w * 0.5, h * 0.26, w * 0.67, h * 0.11),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = secondary,
    );
  }

  @override
  bool shouldRepaint(covariant _JerseyPainter old) =>
      old.primary != primary || old.secondary != secondary;
}

/// Detailed stylized cricket bat illustration for the Locker.
class BatPreview extends StatelessWidget {
  final Color bladeColor;
  final Color gripColor;
  final double height;

  const BatPreview({
    super.key,
    required this.bladeColor,
    required this.gripColor,
    this.height = 76,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height * 0.48,
      height: height,
      child: CustomPaint(
        painter: _BatPreviewPainter(blade: bladeColor, grip: gripColor),
      ),
    );
  }
}

class _BatPreviewPainter extends CustomPainter {
  final Color blade;
  final Color grip;

  _BatPreviewPainter({required this.blade, required this.grip});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(0.28);

    // Handle & grip rings
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.30),
          width: w * 0.22,
          height: h * 0.32,
        ),
        const Radius.circular(4),
      ),
      Paint()..color = grip,
    );
    final ringPaint = Paint()..color = Colors.black.withValues(alpha: 0.25);
    for (var i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(-w * 0.11, -h * 0.42 + i * h * 0.06, w * 0.22, 2.0),
        ringPaint,
      );
    }

    // Shoulders & sleek cricket bat blade
    final bladePath = Path()
      ..moveTo(-w * 0.10, -h * 0.16)
      ..lineTo(-w * 0.28, -h * 0.06)
      ..lineTo(-w * 0.28, h * 0.42)
      ..quadraticBezierTo(0, h * 0.48, w * 0.28, h * 0.42)
      ..lineTo(w * 0.28, -h * 0.06)
      ..lineTo(w * 0.10, -h * 0.16)
      ..close();

    canvas.drawPath(
      bladePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(blade, Colors.white, 0.20)!,
            blade,
            Color.lerp(blade, Colors.black, 0.25)!,
          ],
        ).createShader(Rect.fromLTWH(-w * 0.28, -h * 0.16, w * 0.56, h * 0.64)),
    );
    // Center ridge highlight
    canvas.drawLine(
      Offset(0, -h * 0.07),
      Offset(0, h * 0.40),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 1.8,
    );
    // Sticker band
    canvas.drawRect(
      Rect.fromLTWH(-w * 0.25, h * 0.04, w * 0.50, h * 0.10),
      Paint()..color = grip.withValues(alpha: 0.85),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BatPreviewPainter old) =>
      old.blade != blade || old.grip != grip;
}

/// Custom illustrated ribbon medal for Achievements.
class AchievementMedal extends StatelessWidget {
  final bool unlocked;
  final IconData icon;
  final double size;

  const AchievementMedal({
    super.key,
    required this.unlocked,
    required this.icon,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.15,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 0,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: 0.22,
                  child: Container(
                    width: size * 0.22,
                    height: size * 0.42,
                    color: unlocked ? CMTheme.orange : CMTheme.border,
                  ),
                ),
                const SizedBox(width: 4),
                Transform.rotate(
                  angle: -0.22,
                  child: Container(
                    width: size * 0.22,
                    height: size * 0.42,
                    color: unlocked ? CMTheme.red : CMTheme.surfaceLight,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              width: size * 0.86,
              height: size * 0.86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: unlocked
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFE57F),
                          CMTheme.gold,
                          CMTheme.goldDeep,
                        ],
                      )
                    : const LinearGradient(
                        colors: [CMTheme.surfaceLight, CMTheme.surface],
                      ),
                border: Border.all(
                  color: unlocked
                      ? Colors.white.withValues(alpha: 0.7)
                      : CMTheme.border,
                  width: 2,
                ),
                boxShadow: unlocked
                    ? [
                        BoxShadow(
                          color: CMTheme.gold.withValues(alpha: 0.4),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: Icon(
                unlocked ? icon : Icons.lock_rounded,
                size: size * 0.42,
                color: unlocked ? const Color(0xFF422700) : CMTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chunky angled sports-arcade primary button.
class SportPlayButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color colorStart;
  final Color colorEnd;
  final double height;

  const SportPlayButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.colorStart = const Color(0xFFFF8A2B),
    this.colorEnd = const Color(0xFFFF4D12),
    this.height = 56,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colorStart, colorEnd],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: colorEnd.withValues(alpha: 0.50),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 1.2,
                    shadows: [
                      Shadow(
                        color: Colors.black38,
                        offset: Offset(0, 2),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Helper mapping StadiumTheme to generated asset path.
String stadiumAssetPath(StadiumTheme s) => switch (s) {
  StadiumTheme.dayStadium => 'assets/images/stadium_day.jpg',
  StadiumTheme.nightStadium => 'assets/images/stadium_night.jpg',
  StadiumTheme.localGround => 'assets/images/stadium_local.jpg',
};
