import 'dart:math';

import 'package:flutter/material.dart';

import '../core/enums.dart';

/// Articulated stylized 2.5D cricket character renderer (V2.1 art-directed proportions).
/// Draws smooth rounded athletic silhouettes, coherent anatomy, layered cricket equipment
/// (helmet + grille, team jersey with collar/shoulders/number, sleeves, gloves, molded pads,
/// cleated boots, sculpted willow bat), and smooth interpolated shot/bowl/field poses.
class CharacterPainter {
  /// Renders the player-controlled batsman viewed from behind-right (behind-keeper camera).
  static void drawBatsman({
    required Canvas canvas,
    required Offset basePos,
    required double scale,
    required Color jerseyColor,
    required Color accentColor,
    required Color batBladeColor,
    required Color batGripColor,
    required ShotType shotType,
    required ShotDirection shotDir,
    required double swingProgress,
    required double idleTime,
    bool isLeftSide = false,
  }) {
    final s = scale;
    final breathe = sin(idleTime * 2.8) * 1.4 * s;

    // Soft elliptical ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: basePos.translate(4 * s, 2 * s),
        width: 60 * s,
        height: 15 * s,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.36)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    if (isLeftSide) canvas.scale(-1, 1);

    final swingEase = swingProgress <= 0
        ? 0.0
        : (swingProgress < 0.45
              ? Curves.easeOutCubic.transform(swingProgress / 0.45)
              : 1.0 -
                    Curves.easeInOut.transform(
                      ((swingProgress - 0.45) / 0.55).clamp(0.0, 1.0),
                    ));

    final dirFactor = shotDir.fieldAngle.clamp(-1.6, 1.6) / 1.6;
    final leanX = swingEase * (-dirFactor * 14 * s);
    final crouchY =
        (shotType == ShotType.defensive
            ? 7 * s
            : (shotDir == ShotDirection.sweep ? 14 * s : 0.0)) *
        swingEase;

    final pelvis = Offset(
      leanX * 0.4,
      -46 * s + crouchY * 0.7 + breathe * 0.25,
    );
    final shoulder = Offset(leanX, -82 * s + crouchY + breathe);
    final head = Offset(shoulder.dx + 1 * s, shoulder.dy - 14 * s);

    // Back leg + molded pad
    _drawLegWithPad(
      canvas: canvas,
      hip: pelvis.translate(8 * s, 0),
      knee: Offset(14 * s + leanX * 0.2, -24 * s + crouchY * 0.4),
      ankle: Offset(15 * s, -4 * s),
      s: s,
      trouserColor: const Color(0xFFE7ECF4),
      padColor: const Color(0xFFF3F6FC),
      shoeColor: accentColor,
    );

    // Front leg striding into shot
    final strideX =
        swingEase * (shotDir == ShotDirection.pull ? -9 * s : -13 * s);
    _drawLegWithPad(
      canvas: canvas,
      hip: pelvis.translate(-8 * s, 0),
      knee: Offset(-11 * s + strideX * 0.5, -23 * s + crouchY * 0.5),
      ankle: Offset(-12 * s + strideX, -3 * s),
      s: s,
      trouserColor: const Color(0xFFF6F9FF),
      padColor: Colors.white,
      shoeColor: accentColor,
    );

    // Athletic rounded shoulders & tapered waist jersey torso
    final torso = Path()
      ..moveTo(shoulder.dx - 16 * s, shoulder.dy + 1 * s)
      ..quadraticBezierTo(
        shoulder.dx,
        shoulder.dy - 5 * s,
        shoulder.dx + 16 * s,
        shoulder.dy + 1 * s,
      )
      ..quadraticBezierTo(
        shoulder.dx + 22 * s,
        shoulder.dy + 6 * s,
        shoulder.dx + 18 * s,
        shoulder.dy + 18 * s,
      )
      ..lineTo(pelvis.dx + 13 * s, pelvis.dy + 4 * s)
      ..quadraticBezierTo(
        pelvis.dx,
        pelvis.dy + 7 * s,
        pelvis.dx - 13 * s,
        pelvis.dy + 4 * s,
      )
      ..lineTo(shoulder.dx - 18 * s, shoulder.dy + 18 * s)
      ..quadraticBezierTo(
        shoulder.dx - 22 * s,
        shoulder.dy + 6 * s,
        shoulder.dx - 16 * s,
        shoulder.dy + 1 * s,
      )
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(jerseyColor, Colors.white, 0.16)!,
                jerseyColor,
                Color.lerp(jerseyColor, Colors.black, 0.30)!,
              ],
            ).createShader(
              Rect.fromCenter(
                center: (shoulder + pelvis) / 2,
                width: 46 * s,
                height: 48 * s,
              ),
            ),
    );
    // Jersey outline for clean figure-ground pop
    canvas.drawPath(
      torso,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * s
        ..color = Colors.black.withValues(alpha: 0.32),
    );

    // Side accent athletic stripes & crisp collar
    canvas.drawLine(
      shoulder.translate(-14 * s, 9 * s),
      pelvis.translate(-11 * s, 1 * s),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.8 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      shoulder.translate(14 * s, 9 * s),
      pelvis.translate(11 * s, 1 * s),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.8 * s
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: shoulder.translate(0, 1 * s),
        width: 15 * s,
        height: 9 * s,
      ),
      0,
      pi,
      false,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6 * s,
    );
    // Back athletic number mark
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: shoulder.translate(0, 17 * s),
          width: 11 * s,
          height: 11 * s,
        ),
        Radius.circular(2.5 * s),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );

    // Properly proportioned Helmet & Neck
    final helmetColor = Color.lerp(jerseyColor, const Color(0xFF0A1428), 0.65)!;
    canvas.drawRect(
      Rect.fromCenter(
        center: shoulder.translate(0.5 * s, -3.5 * s),
        width: 9 * s,
        height: 9 * s,
      ),
      Paint()..color = const Color(0xFFD5A078),
    );
    canvas.drawCircle(head, 10.6 * s, Paint()..color = helmetColor);
    canvas.drawCircle(
      head,
      10.6 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..color = Colors.black.withValues(alpha: 0.35),
    );
    // Accent center helmet crest stripe
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 10.2 * s),
      -pi * 0.80,
      pi * 0.56,
      false,
      Paint()
        ..color = accentColor.withValues(alpha: 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2 * s,
    );
    // Specular rim highlight
    canvas.drawCircle(
      head.translate(-3 * s, -3.8 * s),
      3.5 * s,
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
    // Subtle visor peak & steel grille glint
    canvas.drawPath(
      Path()
        ..moveTo(head.dx + 5 * s, head.dy - 1 * s)
        ..lineTo(head.dx + 13 * s, head.dy + 1.5 * s)
        ..lineTo(head.dx + 9.5 * s, head.dy + 4.5 * s)
        ..close(),
      Paint()..color = const Color(0xFF1A243A),
    );

    // Hand pivot & bat angle
    final stanceHand = Offset(15 * s, -54 * s + breathe);
    final double targetAngle;
    final Offset targetHand;

    switch (shotType) {
      case ShotType.defensive:
        targetAngle = -0.15;
        targetHand = Offset(4 * s, -50 * s + crouchY);
      case ShotType.lofted:
        targetAngle = dirFactor >= 0 ? -2.25 : 1.75;
        targetHand = Offset(-dirFactor * 16 * s, -82 * s);
      case ShotType.grounded:
        targetAngle = switch (shotDir) {
          ShotDirection.straight => -0.55,
          ShotDirection.cover => 1.05,
          ShotDirection.cut => 1.55,
          ShotDirection.onDrive => -1.15,
          ShotDirection.pull || ShotDirection.hook => -1.85,
          ShotDirection.sweep => -1.45,
        };
        targetHand = Offset(-dirFactor * 15 * s, -60 * s + crouchY);
    }

    final hands = Offset.lerp(stanceHand, targetHand, swingEase)!;
    final batAngle = lerpDouble(0.32, targetAngle, swingEase);

    // Articulated arms with jersey sleeves
    _drawArm(
      canvas,
      shoulder.translate(15 * s, 5 * s),
      hands.translate(3 * s, -2 * s),
      s,
      jerseyColor,
    );
    _drawArm(
      canvas,
      shoulder.translate(-14 * s, 6 * s),
      hands.translate(-3 * s, 0),
      s,
      jerseyColor,
    );

    // Sleek sculpted English willow cricket bat
    canvas.save();
    canvas.translate(hands.dx, hands.dy);
    canvas.rotate(batAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -10 * s),
          width: 4.5 * s,
          height: 22 * s,
        ),
        Radius.circular(2.2 * s),
      ),
      Paint()..color = batGripColor,
    );
    final bladePath = Path()
      ..moveTo(-2.4 * s, 0)
      ..lineTo(-6.2 * s, 4 * s)
      ..lineTo(-6.2 * s, 47 * s)
      ..quadraticBezierTo(0, 51 * s, 6.2 * s, 47 * s)
      ..lineTo(6.2 * s, 4 * s)
      ..lineTo(2.4 * s, 0)
      ..close();
    canvas.drawPath(
      bladePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(batBladeColor, Colors.white, 0.22)!,
            batBladeColor,
            Color.lerp(batBladeColor, Colors.black, 0.26)!,
          ],
        ).createShader(Rect.fromLTWH(-6.5 * s, 0, 13 * s, 51 * s)),
    );
    canvas.drawLine(
      Offset(0, 4 * s),
      Offset(0, 45 * s),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.42)
        ..strokeWidth = 1.4 * s,
    );
    canvas.drawRect(
      Rect.fromLTWH(-5.8 * s, 9 * s, 11.6 * s, 8 * s),
      Paint()..color = batGripColor.withValues(alpha: 0.88),
    );
    if (swingEase > 0.35) {
      canvas.drawPath(
        bladePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5 * s
          ..color = Colors.white.withValues(alpha: swingEase * 0.55),
      );
    }
    canvas.restore();

    // Padded gloves gripping the handle
    canvas.drawCircle(
      hands.translate(-3 * s, 0),
      4.6 * s,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      hands.translate(3 * s, -2 * s),
      4.6 * s,
      Paint()..color = accentColor,
    );

    canvas.restore();
  }

  static void drawBowler({
    required Canvas canvas,
    required Offset basePos,
    required double scale,
    required Color jerseyColor,
    required Color accentColor,
    required double runProgress,
    required bool releasing,
  }) {
    final s = scale;
    final stride = sin(runProgress * pi * 6);
    final armAngle = releasing
        ? -2.55 + (runProgress * 0.9)
        : -0.7 + sin(runProgress * pi * 6) * 0.7;

    canvas.drawOval(
      Rect.fromCenter(
        center: basePos.translate(2 * s, 1 * s),
        width: 32 * s,
        height: 9 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    final bob = releasing ? -5 * s : stride.abs() * -3.0 * s;

    _drawSimpleLimb(
      canvas,
      Offset(-4.5 * s, -24 * s + bob),
      Offset(-7.5 * s + stride * 6.5 * s, -2 * s),
      5.0 * s,
      const Color(0xFFF2F5FA),
    );
    _drawSimpleLimb(
      canvas,
      Offset(4.5 * s, -24 * s + bob),
      Offset(7.5 * s - stride * 6.5 * s, -2 * s),
      5.0 * s,
      const Color(0xFFE3E8F0),
    );
    canvas.drawCircle(
      Offset(-7.5 * s + stride * 6.5 * s, -1 * s),
      3.4 * s,
      Paint()..color = accentColor,
    );
    canvas.drawCircle(
      Offset(7.5 * s - stride * 6.5 * s, -1 * s),
      3.4 * s,
      Paint()..color = accentColor,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -34 * s + bob),
          width: 19 * s,
          height: 22 * s,
        ),
        Radius.circular(6 * s),
      ),
      Paint()..color = jerseyColor,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(0, -35 * s + bob),
        width: 15 * s,
        height: 4.5 * s,
      ),
      Paint()..color = accentColor,
    );

    final shoulder = Offset(8.5 * s, -41 * s + bob);
    final hand =
        shoulder + Offset(cos(armAngle) * 16 * s, sin(armAngle) * 16 * s);
    _drawSimpleLimb(canvas, shoulder, hand, 4.0 * s, const Color(0xFFD5A078));
    _drawSimpleLimb(
      canvas,
      Offset(-8.5 * s, -41 * s + bob),
      Offset(-15 * s, -32 * s + bob - stride * 4.5 * s),
      3.6 * s,
      const Color(0xFFD5A078),
    );

    final head = Offset(0, -50 * s + bob);
    canvas.drawCircle(head, 6.8 * s, Paint()..color = const Color(0xFFD5A078));
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 7.1 * s),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFF1A2233),
    );
    canvas.restore();
  }

  static void drawFielder({
    required Canvas canvas,
    required Offset basePos,
    required double scale,
    required Color jerseyColor,
    required Color accentColor,
    required bool chasing,
    required double phase,
  }) {
    final s = scale;
    final stride = chasing ? sin(phase * 14) : 0.0;
    final bob = chasing ? stride.abs() * -2.2 * s : sin(phase * 2.4) * 0.9 * s;

    canvas.drawOval(
      Rect.fromCenter(
        center: basePos.translate(0, 1 * s),
        width: 26 * s,
        height: 7 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    _drawSimpleLimb(
      canvas,
      Offset(-3.8 * s, -19 * s + bob),
      Offset(-5.8 * s + stride * 5.5 * s, -1 * s),
      4.4 * s,
      const Color(0xFFECEFF4),
    );
    _drawSimpleLimb(
      canvas,
      Offset(3.8 * s, -19 * s + bob),
      Offset(5.8 * s - stride * 5.5 * s, -1 * s),
      4.4 * s,
      const Color(0xFFE0E5EC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -28 * s + bob),
          width: 16 * s,
          height: 19 * s,
        ),
        Radius.circular(5 * s),
      ),
      Paint()..color = jerseyColor,
    );
    canvas.drawLine(
      Offset(-6.5 * s, -28 * s + bob),
      Offset(6.5 * s, -28 * s + bob),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.4 * s,
    );
    final armLift = chasing ? -9 * s : 2 * s;
    _drawSimpleLimb(
      canvas,
      Offset(-7.5 * s, -34 * s + bob),
      Offset(-13 * s, -26 * s + bob + armLift),
      3.2 * s,
      const Color(0xFFD5A078),
    );
    _drawSimpleLimb(
      canvas,
      Offset(7.5 * s, -34 * s + bob),
      Offset(13 * s, -26 * s + bob + armLift),
      3.2 * s,
      const Color(0xFFD5A078),
    );
    canvas.drawCircle(
      Offset(0, -43 * s + bob),
      5.8 * s,
      Paint()..color = const Color(0xFFD5A078),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, -43 * s + bob), radius: 6.1 * s),
      pi,
      pi,
      true,
      Paint()..color = accentColor,
    );
    canvas.restore();
  }

  static void _drawLegWithPad({
    required Canvas canvas,
    required Offset hip,
    required Offset knee,
    required Offset ankle,
    required double s,
    required Color trouserColor,
    required Color padColor,
    required Color shoeColor,
  }) {
    _drawSimpleLimb(canvas, hip, knee, 10.6 * s, trouserColor);
    _drawSimpleLimb(canvas, knee, ankle, 11.4 * s, padColor);
    final rollPaint = Paint()
      ..color = const Color(0xFFCFD8E6)
      ..strokeWidth = 1.5 * s;
    canvas.drawLine(
      knee.translate(-4.5 * s, 2 * s),
      knee.translate(4.5 * s, 2 * s),
      rollPaint,
    );
    canvas.drawLine(
      knee.translate(-4.5 * s, 7 * s),
      knee.translate(4.5 * s, 7 * s),
      rollPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: ankle.translate(1 * s, 1 * s),
          width: 13 * s,
          height: 6.5 * s,
        ),
        Radius.circular(3 * s),
      ),
      Paint()..color = shoeColor,
    );
  }

  static void _drawArm(
    Canvas canvas,
    Offset shoulder,
    Offset hand,
    double s,
    Color jerseyColor,
  ) {
    final elbow = Offset.lerp(shoulder, hand, 0.48)!.translate(0, 4 * s);
    _drawSimpleLimb(canvas, shoulder, elbow, 7.6 * s, jerseyColor);
    _drawSimpleLimb(canvas, elbow, hand, 5.8 * s, const Color(0xFFD5A078));
  }

  static void _drawSimpleLimb(
    Canvas canvas,
    Offset a,
    Offset b,
    double width,
    Color color,
  ) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
