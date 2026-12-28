import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../core/models.dart';

/// Editorial Stadium Edition wordmark — crisp condensed upright typography,
/// sharp lime accent bar, zero neon glow or heavy comic outlines.
class CricketManiaWordmark extends StatelessWidget {
  final double scale;
  final bool showEdition;

  const CricketManiaWordmark({
    super.key,
    this.scale = 1.0,
    this.showEdition = true,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showEdition) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 18, height: 2.5, color: CMTheme.lime),
                  const SizedBox(width: 8),
                  Text(
                    'STADIUM EDITION',
                    style: CMTheme.labelStyle(
                      size: 10,
                      color: CMTheme.lime,
                      letterSpacing: 2.0,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            RichText(
              text: const TextSpan(
                children: [
                  TextSpan(
                    text: 'CRICKET',
                    style: TextStyle(
                      fontFamily: CMTheme.displayFont,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 0.92,
                      letterSpacing: 0.8,
                      color: CMTheme.chalk,
                    ),
                  ),
                  TextSpan(
                    text: 'MANIA',
                    style: TextStyle(
                      fontFamily: CMTheme.displayFont,
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      height: 0.92,
                      letterSpacing: 0.8,
                      color: CMTheme.lime,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 8 distinct original vector sports emblems (Flame, Wave, Lion Crown, Falcon,
/// Knight Fortress, Pulse Diamond, Twin Rivers, Desert Sun).
class TeamCrest extends StatelessWidget {
  final TeamData team;
  final double size;

  const TeamCrest({super.key, required this.team, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TeamEmblemPainter(team: team),
        child: Align(
          alignment: const Alignment(0, 0.42),
          child: Text(
            team.code,
            style: TextStyle(
              fontFamily: CMTheme.displayFont,
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.24,
              letterSpacing: 0.6,
              height: 1.0,
              shadows: const [Shadow(color: Colors.black87, blurRadius: 3)],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamEmblemPainter extends CustomPainter {
  final TeamData team;

  _TeamEmblemPainter({required this.team});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final primary = Color(team.primaryColorHex);
    final accent = Color(team.accentColorHex);
    final baseBg = Color.lerp(primary, const Color(0xFF101411), 0.72)!;

    // Distinct outer silhouette per team family
    final Path outline;
    switch (team.id) {
      case 'hyd': // Hex flame crest
        outline = Path()
          ..moveTo(w * 0.50, h * 0.02)
          ..lineTo(w * 0.90, h * 0.24)
          ..lineTo(w * 0.90, h * 0.70)
          ..lineTo(w * 0.50, h * 0.96)
          ..lineTo(w * 0.10, h * 0.70)
          ..lineTo(w * 0.10, h * 0.24)
          ..close();
      case 'mum': // Maritime arch crest
        outline = Path()
          ..moveTo(w * 0.10, h * 0.10)
          ..lineTo(w * 0.90, h * 0.10)
          ..lineTo(w * 0.90, h * 0.56)
          ..quadraticBezierTo(w * 0.90, h * 0.92, w * 0.50, h * 0.97)
          ..quadraticBezierTo(w * 0.10, h * 0.92, w * 0.10, h * 0.56)
          ..close();
      case 'del': // Sharp athletic diamond
        outline = Path()
          ..moveTo(w * 0.50, h * 0.02)
          ..lineTo(w * 0.95, h * 0.44)
          ..lineTo(w * 0.50, h * 0.96)
          ..lineTo(w * 0.05, h * 0.44)
          ..close();
      case 'raj': // Royal pennant octagon
        outline = Path()
          ..moveTo(w * 0.26, h * 0.05)
          ..lineTo(w * 0.74, h * 0.05)
          ..lineTo(w * 0.94, h * 0.28)
          ..lineTo(w * 0.94, h * 0.66)
          ..lineTo(w * 0.50, h * 0.96)
          ..lineTo(w * 0.06, h * 0.66)
          ..lineTo(w * 0.06, h * 0.28)
          ..close();
      default: // Modern sports roundel/shield blend
        outline = Path()
          ..moveTo(w * 0.50, h * 0.04)
          ..lineTo(w * 0.88, h * 0.16)
          ..lineTo(w * 0.84, h * 0.66)
          ..lineTo(w * 0.50, h * 0.96)
          ..lineTo(w * 0.16, h * 0.66)
          ..lineTo(w * 0.12, h * 0.16)
          ..close();
    }

    canvas.drawPath(outline, Paint()..color = baseBg);

    canvas.save();
    canvas.clipPath(outline);
    final motifPaint = Paint()..color = primary;
    final hiPaint = Paint()..color = Color.lerp(primary, Colors.white, 0.25)!;

    // Unique recognizable sports motif centered above the code
    switch (team.id) {
      case 'hyd': // Flame tongue
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.50, h * 0.14)
            ..quadraticBezierTo(w * 0.72, h * 0.34, w * 0.60, h * 0.58)
            ..lineTo(w * 0.40, h * 0.58)
            ..quadraticBezierTo(w * 0.28, h * 0.36, w * 0.50, h * 0.14)
            ..close(),
          motifPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.50, h * 0.26)
            ..quadraticBezierTo(w * 0.60, h * 0.40, w * 0.54, h * 0.54)
            ..lineTo(w * 0.46, h * 0.54)
            ..close(),
          hiPaint,
        );
      case 'mum': // Stylized ocean waves
        for (var i = 0; i < 2; i++) {
          final dy = h * (0.26 + i * 0.16);
          canvas.drawPath(
            Path()
              ..moveTo(w * 0.08, dy + h * 0.06)
              ..quadraticBezierTo(
                w * 0.30,
                dy - h * 0.08,
                w * 0.50,
                dy + h * 0.04,
              )
              ..quadraticBezierTo(w * 0.70, dy + h * 0.14, w * 0.92, dy)
              ..lineTo(w * 0.92, dy + h * 0.10)
              ..lineTo(w * 0.08, dy + h * 0.14)
              ..close(),
            i == 0 ? motifPaint : hiPaint,
          );
        }
      case 'che': // Stylized crown / lion mane peaks
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.22, h * 0.54)
            ..lineTo(w * 0.26, h * 0.26)
            ..lineTo(w * 0.39, h * 0.40)
            ..lineTo(w * 0.50, h * 0.18)
            ..lineTo(w * 0.61, h * 0.40)
            ..lineTo(w * 0.74, h * 0.26)
            ..lineTo(w * 0.78, h * 0.54)
            ..close(),
          motifPaint,
        );
      case 'blr': // Soaring falcon wings
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.50, h * 0.52)
            ..lineTo(w * 0.14, h * 0.24)
            ..lineTo(w * 0.34, h * 0.26)
            ..lineTo(w * 0.50, h * 0.38)
            ..lineTo(w * 0.66, h * 0.26)
            ..lineTo(w * 0.86, h * 0.24)
            ..close(),
          motifPaint,
        );
      case 'kol': // Fortress tower / knight battlements
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.28, h * 0.56)
            ..lineTo(w * 0.28, h * 0.24)
            ..lineTo(w * 0.38, h * 0.24)
            ..lineTo(w * 0.38, h * 0.32)
            ..lineTo(w * 0.45, h * 0.32)
            ..lineTo(w * 0.45, h * 0.22)
            ..lineTo(w * 0.55, h * 0.22)
            ..lineTo(w * 0.55, h * 0.32)
            ..lineTo(w * 0.62, h * 0.32)
            ..lineTo(w * 0.62, h * 0.24)
            ..lineTo(w * 0.72, h * 0.24)
            ..lineTo(w * 0.72, h * 0.56)
            ..close(),
          motifPaint,
        );
      case 'del': // Sharp pulse bolt
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.56, h * 0.14)
            ..lineTo(w * 0.34, h * 0.42)
            ..lineTo(w * 0.50, h * 0.42)
            ..lineTo(w * 0.42, h * 0.60)
            ..lineTo(w * 0.66, h * 0.34)
            ..lineTo(w * 0.50, h * 0.34)
            ..close(),
          motifPaint,
        );
      case 'pun': // Twin flowing rivers + star
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.12, h * 0.36)
            ..quadraticBezierTo(w * 0.50, h * 0.16, w * 0.88, h * 0.36)
            ..lineTo(w * 0.88, h * 0.46)
            ..quadraticBezierTo(w * 0.50, h * 0.26, w * 0.12, h * 0.46)
            ..close(),
          motifPaint,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.24), w * 0.06, hiPaint);
      default: // Rising desert sun & horizon
        canvas.drawCircle(Offset(w * 0.50, h * 0.40), w * 0.18, motifPaint);
        canvas.drawRect(
          Rect.fromLTWH(w * 0.14, h * 0.44, w * 0.72, h * 0.06),
          hiPaint,
        );
    }

    // Dark lower band for crisp team-code legibility
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.58, w, h * 0.42),
      Paint()..color = const Color(0xCC101411),
    );
    canvas.restore();

    canvas.drawPath(
      outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1.6, w * 0.04)
        ..color = Color.lerp(primary, accent, 0.25)!.withValues(alpha: 0.90),
    );
  }

  @override
  bool shouldRepaint(covariant _TeamEmblemPainter old) =>
      old.team.id != team.id;
}

/// Properly proportioned modern cricket jersey preview (raglan sleeves, collar placket, seam shading).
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
      height: size * 1.04,
      child: CustomPaint(
        painter: _JerseyPainter(primary: primary, secondary: secondary),
        child: Align(
          alignment: const Alignment(0, 0.06),
          child: Text(
            code,
            style: TextStyle(
              fontFamily: CMTheme.displayFont,
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.19,
              letterSpacing: 0.8,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 3)],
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
      ..moveTo(w * 0.34, h * 0.07)
      ..lineTo(w * 0.18, h * 0.14)
      ..lineTo(w * 0.04, h * 0.30)
      ..lineTo(w * 0.16, h * 0.44)
      ..lineTo(w * 0.26, h * 0.36)
      ..lineTo(w * 0.24, h * 0.92)
      ..quadraticBezierTo(w * 0.50, h * 0.96, w * 0.76, h * 0.92)
      ..lineTo(w * 0.74, h * 0.36)
      ..lineTo(w * 0.84, h * 0.44)
      ..lineTo(w * 0.96, h * 0.30)
      ..lineTo(w * 0.82, h * 0.14)
      ..lineTo(w * 0.66, h * 0.07)
      ..quadraticBezierTo(w * 0.50, h * 0.20, w * 0.34, h * 0.07)
      ..close();

    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(primary, Colors.white, 0.10)!,
            primary,
            Color.lerp(primary, Colors.black, 0.34)!,
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.save();
    canvas.clipPath(body);
    // Raglan side panels
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.34, w * 0.065, h * 0.64),
      Paint()..color = secondary.withValues(alpha: 0.90),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.715, h * 0.34, w * 0.065, h * 0.64),
      Paint()..color = secondary.withValues(alpha: 0.90),
    );
    // Sleeve cuff trims
    canvas.drawLine(
      Offset(w * 0.06, h * 0.31),
      Offset(w * 0.17, h * 0.43),
      Paint()
        ..color = secondary
        ..strokeWidth = 3.0,
    );
    canvas.drawLine(
      Offset(w * 0.94, h * 0.31),
      Offset(w * 0.83, h * 0.43),
      Paint()
        ..color = secondary
        ..strokeWidth = 3.0,
    );
    // Subtle chest band
    canvas.drawRect(
      Rect.fromLTWH(w * 0.22, h * 0.40, w * 0.56, h * 0.08),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );
    // Folded collar placket
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.46, h * 0.14)
        ..lineTo(w * 0.54, h * 0.14)
        ..lineTo(w * 0.52, h * 0.29)
        ..lineTo(w * 0.48, h * 0.29)
        ..close(),
      Paint()..color = secondary,
    );
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _JerseyPainter old) =>
      old.primary != primary || old.secondary != secondary;
}

/// Anatomically accurate English willow cricket bat illustration.
/// Proper blade-to-handle ratio (~69% long blade, ~31% slender grip handle),
/// tapered splice shoulders, vertical willow wood-grain lines, diamond grip rings,
/// spine ridge shading, and crisp original decals (NEVER looks like a bottle or paddle!).
class BatPreview extends StatelessWidget {
  final Color bladeColor;
  final Color gripColor;
  final double height;
  final double tiltRadians;

  const BatPreview({
    super.key,
    required this.bladeColor,
    required this.gripColor,
    this.height = 132,
    this.tiltRadians = 0.22,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: height * 0.46,
      height: height,
      child: CustomPaint(
        painter: _RealisticBatPainter(
          blade: bladeColor,
          grip: gripColor,
          tilt: tiltRadians,
        ),
      ),
    );
  }
}

class _RealisticBatPainter extends CustomPainter {
  final Color blade;
  final Color grip;
  final double tilt;

  _RealisticBatPainter({
    required this.blade,
    required this.grip,
    required this.tilt,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final bladeW =
        h * 0.145; // authentic ~108mm : 850mm cricket bat proportion!
    final handleW = h * 0.042;
    final topHandleY = -h * 0.46;
    final spliceY = -h * 0.16;
    final toeY = h * 0.45;

    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(tilt);

    // Subtle soft shadow behind bat
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          -bladeW * 0.48 + 3,
          spliceY + 8,
          bladeW * 0.52 + 3,
          toeY + 2,
        ),
        const Radius.circular(6),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Rubber cap & slender handle (31% of bat height)
    final handleRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(-handleW / 2, topHandleY, handleW / 2, spliceY + 4),
      const Radius.circular(3),
    );
    canvas.drawRRect(handleRect, Paint()..color = grip);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(
          -handleW * 0.62,
          topHandleY - 2,
          handleW * 0.62,
          topHandleY + 4,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = Color.lerp(grip, Colors.black, 0.25)!,
    );
    // Textured rubber grip rings
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..strokeWidth = 1.0;
    for (var y = topHandleY + 6; y < spliceY; y += 5.5) {
      canvas.drawLine(
        Offset(-handleW / 2, y),
        Offset(handleW / 2, y),
        ringPaint,
      );
    }

    // Long sculpted English willow blade with tapered shoulders & slight bow toe
    final bladePath = Path()
      ..moveTo(-handleW / 2, spliceY)
      ..lineTo(-bladeW * 0.46, spliceY + h * 0.06)
      ..lineTo(-bladeW * 0.50, toeY - h * 0.025)
      ..quadraticBezierTo(0, toeY + h * 0.015, bladeW * 0.50, toeY - h * 0.025)
      ..lineTo(bladeW * 0.46, spliceY + h * 0.06)
      ..lineTo(handleW / 2, spliceY)
      ..close();

    canvas.drawPath(
      bladePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0.0, 0.35, 0.52, 0.72, 1.0],
          colors: [
            Color.lerp(blade, Colors.black, 0.28)!,
            Color.lerp(blade, Colors.white, 0.08)!,
            Color.lerp(blade, Colors.white, 0.22)!,
            blade,
            Color.lerp(blade, Colors.black, 0.32)!,
          ],
        ).createShader(Rect.fromLTRB(-bladeW / 2, spliceY, bladeW / 2, toeY)),
    );

    // Subtle vertical English willow wood grain lines
    canvas.save();
    canvas.clipPath(bladePath);
    final grainPaint = Paint()
      ..color = Colors.brown.withValues(alpha: 0.16)
      ..strokeWidth = 0.75;
    for (var i = -3; i <= 3; i++) {
      final gx = i * (bladeW * 0.13);
      canvas.drawLine(Offset(gx, spliceY + 2), Offset(gx, toeY), grainPaint);
    }

    // Sharp modern diagonal sticker decal
    canvas.drawPath(
      Path()
        ..moveTo(-bladeW * 0.52, spliceY + h * 0.12)
        ..lineTo(bladeW * 0.52, spliceY + h * 0.06)
        ..lineTo(bladeW * 0.52, spliceY + h * 0.20)
        ..lineTo(-bladeW * 0.52, spliceY + h * 0.26)
        ..close(),
      Paint()..color = grip.withValues(alpha: 0.90),
    );
    // Crisp accent pinstripe below decal
    canvas.drawLine(
      Offset(-bladeW * 0.52, spliceY + h * 0.29),
      Offset(bladeW * 0.52, spliceY + h * 0.23),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 1.6,
    );
    // Protective rubber toe guard
    canvas.drawRect(
      Rect.fromLTRB(-bladeW * 0.55, toeY - h * 0.02, bladeW * 0.55, toeY + 8),
      Paint()..color = const Color(0xFF1B1F1C),
    );
    canvas.restore();

    // Subtle bevel edge stroke
    canvas.drawPath(
      bladePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RealisticBatPainter old) =>
      old.blade != blade || old.grip != grip || old.tilt != tilt;
}

/// Illustrated cricketer portrait bust for the Career screen wearing equipped jersey & helmet.
class PlayerAvatar extends StatelessWidget {
  final Color jerseyColor;
  final Color accentColor;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.jerseyColor,
    required this.accentColor,
    this.size = 86,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CMTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CMTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _PlayerAvatarPainter(jersey: jerseyColor, accent: accentColor),
      ),
    );
  }
}

class _PlayerAvatarPainter extends CustomPainter {
  final Color jersey;
  final Color accent;

  _PlayerAvatarPainter({required this.jersey, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Shoulders
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.12, h)
        ..quadraticBezierTo(w * 0.16, h * 0.68, w * 0.50, h * 0.64)
        ..quadraticBezierTo(w * 0.84, h * 0.68, w * 0.88, h)
        ..close(),
      Paint()..color = jersey,
    );
    // Collar accent
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.38, h * 0.67)
        ..lineTo(w * 0.50, h * 0.78)
        ..lineTo(w * 0.62, h * 0.67),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    // Neck & face
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.60),
        width: w * 0.16,
        height: h * 0.16,
      ),
      Paint()..color = const Color(0xFFC9956B),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.42),
        width: w * 0.32,
        height: h * 0.34,
      ),
      Paint()..color = const Color(0xFFD6A47C),
    );
    // Modern matte helmet
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.37),
        width: w * 0.40,
        height: h * 0.38,
      ),
      pi,
      pi,
      true,
      Paint()..color = Color.lerp(jersey, const Color(0xFF101411), 0.72)!,
    );
    // Helmet stripe
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.25),
        width: w * 0.06,
        height: h * 0.12,
      ),
      Paint()..color = accent,
    );
    // Peak & steel grille
    canvas.drawLine(
      Offset(w * 0.31, h * 0.39),
      Offset(w * 0.71, h * 0.39),
      Paint()
        ..color = const Color(0xFF141816)
        ..strokeWidth = 3.5,
    );
    final grille = Paint()
      ..color = const Color(0xFFD6DDD8)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      Offset(w * 0.35, h * 0.46),
      Offset(w * 0.65, h * 0.46),
      grille,
    );
    canvas.drawLine(
      Offset(w * 0.37, h * 0.52),
      Offset(w * 0.63, h * 0.52),
      grille,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.42),
      Offset(w * 0.50, h * 0.55),
      grille,
    );
  }

  @override
  bool shouldRepaint(covariant _PlayerAvatarPainter old) =>
      old.jersey != jersey || old.accent != accent;
}

/// Refined flat metallic medal for Achievements.
class AchievementMedal extends StatelessWidget {
  final bool unlocked;
  final IconData icon;
  final double size;

  const AchievementMedal({
    super.key,
    required this.unlocked,
    required this.icon,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: unlocked ? CMTheme.gold : CMTheme.surfaceElevated,
        border: Border.all(
          color: unlocked ? const Color(0xFFEBD090) : CMTheme.border,
          width: unlocked ? 2 : 1,
        ),
      ),
      child: Icon(
        unlocked ? icon : Icons.lock_outline_rounded,
        size: size * 0.46,
        color: unlocked ? const Color(0xFF1D1606) : CMTheme.sage,
      ),
    );
  }
}

/// Flat solid Stadium Edition primary CTA button (default solid lime #C6F64E, zero gloss!).
class SportPlayButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? colorStart;
  final Color? colorEnd;
  final double height;

  const SportPlayButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.colorStart,
    this.colorEnd,
    this.height = 54,
  });

  @override
  Widget build(BuildContext context) {
    final bg = colorStart ?? CMTheme.lime;
    final fg = bg.computeLuminance() > 0.45 ? CMTheme.onLime : CMTheme.chalk;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(CMTheme.radiusMd),
      child: InkWell(
        borderRadius: BorderRadius.circular(CMTheme.radiusMd),
        onTap: onPressed,
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CMTheme.displayStyle(
                    size: 19,
                    color: fg,
                    letterSpacing: 1.0,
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

/// Maps StadiumTheme to its bundled illustration path.
String stadiumAssetPath(StadiumTheme s) => switch (s) {
  StadiumTheme.dayStadium => 'assets/images/stadium_day.jpg',
  StadiumTheme.nightStadium => 'assets/images/stadium_night.jpg',
  StadiumTheme.localGround => 'assets/images/stadium_local.jpg',
};
