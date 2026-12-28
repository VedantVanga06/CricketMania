import 'dart:math';

import 'package:flutter/material.dart';

import '../core/enums.dart';

/// V3 Stadium Edition articulated 2.5D cricket character renderer.
/// Natural athletic anatomy, shaded kit folds, realistic long-blade English willow bat
/// with wood grain & rubber grip, proper helmet grille, knee-roll pads, and cohesive
/// low-saturation ground shadows matching the stadium lighting.
class CharacterPainter {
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
    Offset? contact,
    double runnerStride = 0,
  }) {
    final s = scale;
    final breathe = sin(idleTime * 2.6) * 1.2 * s;

    // Grounded elliptical cast shadow matching twilight lighting
    canvas.drawOval(
      Rect.fromCenter(
        center: basePos.translate(6 * s, 2 * s),
        width: 66 * s,
        height: 14 * s,
      ),
      Paint()..color = const Color(0x3B07100A),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    if (isLeftSide) canvas.scale(-1, 1);

    final swingEase = swingProgress <= 0
        ? 0.0
        : (swingProgress < 0.42
              ? Curves.easeOutCubic.transform(swingProgress / 0.42)
              : 1.0 -
                    Curves.easeInOut.transform(
                      ((swingProgress - 0.42) / 0.58).clamp(0.0, 1.0),
                    ));

    final dirFactor = shotDir.fieldAngle.clamp(-1.6, 1.6) / 1.6;
    final leanX = swingEase * (-dirFactor * 16 * s);
    final crouchY =
        (shotType == ShotType.defensive
            ? 8 * s
            : (shotDir == ShotDirection.sweep ? 15 * s : 0.0)) *
        swingEase;

    final pelvis = Offset(leanX * 0.4, -49 * s + crouchY * 0.7 + breathe * 0.2);
    final shoulder = Offset(leanX, -88 * s + crouchY + breathe);
    final head = Offset(shoulder.dx + 1 * s, shoulder.dy - 14.5 * s);

    // Back leg + molded knee-roll batting pad
    _drawLegWithPad(
      canvas: canvas,
      hip: pelvis.translate(8.5 * s, 0),
      knee: Offset(
        (15 + runnerStride * 7) * s + leanX * 0.2,
        -26 * s + crouchY * 0.4,
      ),
      ankle: Offset(
        (16 + runnerStride * 14) * s,
        (-4 - max(0, runnerStride) * 7) * s,
      ),
      s: s,
      trouserColor: const Color(0xFFDDDFDA),
      padColor: const Color(0xFFECEAE0),
      shoeColor: const Color(0xFF202522),
      trimColor: accentColor,
    );

    // Front leg striding into shot
    final strideX =
        swingEase * (shotDir == ShotDirection.pull ? -10 * s : -14 * s);
    _drawLegWithPad(
      canvas: canvas,
      hip: pelvis.translate(-8.5 * s, 0),
      knee: Offset(
        (-11.5 - runnerStride * 7) * s + strideX * 0.5,
        -25 * s + crouchY * 0.5,
      ),
      ankle: Offset(
        (-12.5 - runnerStride * 14) * s + strideX,
        (-3 + min(0, runnerStride) * 7) * s,
      ),
      s: s,
      trouserColor: const Color(0xFFECEAE0),
      padColor: const Color(0xFFF3F1E7),
      shoeColor: const Color(0xFF202522),
      trimColor: accentColor,
    );

    // Sculpted athletic torso (subtle shading, realistic shoulders, zero flat rectangle)
    final torso = Path()
      ..moveTo(shoulder.dx - 17 * s, shoulder.dy + 1 * s)
      ..quadraticBezierTo(
        shoulder.dx,
        shoulder.dy - 5 * s,
        shoulder.dx + 17 * s,
        shoulder.dy + 1 * s,
      )
      ..quadraticBezierTo(
        shoulder.dx + 22 * s,
        shoulder.dy + 6 * s,
        shoulder.dx + 18 * s,
        shoulder.dy + 19 * s,
      )
      ..lineTo(pelvis.dx + 13.5 * s, pelvis.dy + 4 * s)
      ..quadraticBezierTo(
        pelvis.dx,
        pelvis.dy + 7 * s,
        pelvis.dx - 13.5 * s,
        pelvis.dy + 4 * s,
      )
      ..lineTo(shoulder.dx - 18 * s, shoulder.dy + 19 * s)
      ..quadraticBezierTo(
        shoulder.dx - 22 * s,
        shoulder.dy + 6 * s,
        shoulder.dx - 17 * s,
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
                Color.lerp(jerseyColor, const Color(0xFFF3F1E7), 0.14)!,
                jerseyColor,
                Color.lerp(jerseyColor, const Color(0xFF101411), 0.42)!,
              ],
            ).createShader(
              Rect.fromCenter(
                center: (shoulder + pelvis) / 2,
                width: 46 * s,
                height: 50 * s,
              ),
            ),
    );
    // Crisp dark fabric seam outline
    canvas.drawPath(
      torso,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s
        ..color = Colors.black.withValues(alpha: 0.38),
    );

    // Side seam panels & subtle collar trim
    final panelPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.85)
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      shoulder.translate(-14 * s, 9 * s),
      pelvis.translate(-11.5 * s, 0),
      panelPaint,
    );
    canvas.drawLine(
      shoulder.translate(14 * s, 9 * s),
      pelvis.translate(11.5 * s, 0),
      panelPaint,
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
        ..color = accentColor.withValues(alpha: 0.90)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * s,
    );

    // Realistic matte cricket helmet + neck + visor peak + steel grille
    final helmetColor = Color.lerp(jerseyColor, const Color(0xFF101411), 0.72)!;
    canvas.drawRect(
      Rect.fromCenter(
        center: shoulder.translate(0, -3.5 * s),
        width: 8.5 * s,
        height: 10 * s,
      ),
      Paint()..color = const Color(0xFFC8946D),
    );
    canvas.drawCircle(head, 10.2 * s, Paint()..color = helmetColor);
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 9.8 * s),
      -pi * 0.82,
      pi * 0.60,
      false,
      Paint()
        ..color = accentColor.withValues(alpha: 0.80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.9 * s,
    );
    canvas.drawCircle(
      head.translate(-2.8 * s, -3.6 * s),
      3.0 * s,
      Paint()..color = const Color(0xFFF3F1E7).withValues(alpha: 0.18),
    );
    // Visor & steel cage silhouette
    canvas.drawPath(
      Path()
        ..moveTo(head.dx + 4 * s, head.dy - 1 * s)
        ..lineTo(head.dx + 12.5 * s, head.dy + 1.5 * s)
        ..lineTo(head.dx + 9.0 * s, head.dy + 4.5 * s)
        ..close(),
      Paint()..color = const Color(0xFF141816),
    );

    // Natural stance hand pivot & bat angle
    final stanceHand = Offset(15 * s, -56 * s + breathe);
    final double targetAngle;
    final Offset targetHand;
    switch (shotType) {
      case ShotType.defensive:
        targetAngle = -0.14;
        targetHand = Offset(4 * s, -51 * s + crouchY);
      case ShotType.lofted:
        targetAngle = dirFactor >= 0 ? -2.28 : 1.78;
        targetHand = Offset(-dirFactor * 16 * s, -84 * s);
      case ShotType.grounded:
        targetAngle = switch (shotDir) {
          ShotDirection.straight => -0.52,
          ShotDirection.cover => 1.05,
          ShotDirection.cut => 1.55,
          ShotDirection.onDrive => -1.12,
          ShotDirection.pull || ShotDirection.hook => -1.85,
          ShotDirection.sweep => -1.45,
        };
        targetHand = Offset(-dirFactor * 15 * s, -61 * s + crouchY);
    }

    final through = swingProgress <= 0.42
        ? 0.0
        : sin(((swingProgress - 0.42) / 0.58).clamp(0.0, 1.0) * pi);
    final impactAngle = shotType == ShotType.defensive
        ? -0.20
        : (shotDir == ShotDirection.pull || shotDir == ShotDirection.hook
              ? -1.30
              : -0.62);
    final impactBlend = contact == null
        ? 0.0
        : (1 - (swingProgress - 0.42).abs() * 5).clamp(0.0, 1.0);
    final batAngle = lerpDouble(
      lerpDouble(0.28, impactAngle, swingEase),
      targetAngle,
      through,
    );
    final reach = Offset(-sin(batAngle), cos(batAngle)) * (33 * s);
    final hands = Offset.lerp(
      Offset.lerp(stanceHand, targetHand, max(swingEase, through))!,
      contact == null ? stanceHand : contact - basePos - reach,
      impactBlend,
    )!;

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

    // Properly proportioned long-blade English willow bat (slender handle + long flat blade + grain!)
    canvas.save();
    canvas.translate(hands.dx, hands.dy);
    canvas.rotate(batAngle);
    final handleH = 22 * s;
    final bladeH = 49 * s;
    final bladeW = 10.6 * s;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -handleH * 0.48),
          width: 3.4 * s,
          height: handleH,
        ),
        Radius.circular(1.8 * s),
      ),
      Paint()..color = batGripColor,
    );
    final bladePath = Path()
      ..moveTo(-1.8 * s, 0)
      ..lineTo(-bladeW * 0.48, 5 * s)
      ..lineTo(-bladeW * 0.50, bladeH - 3 * s)
      ..quadraticBezierTo(0, bladeH + 2 * s, bladeW * 0.50, bladeH - 3 * s)
      ..lineTo(bladeW * 0.48, 5 * s)
      ..lineTo(1.8 * s, 0)
      ..close();
    canvas.drawPath(
      bladePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(batBladeColor, Colors.black, 0.22)!,
            Color.lerp(batBladeColor, Colors.white, 0.16)!,
            Color.lerp(batBladeColor, Colors.black, 0.26)!,
          ],
        ).createShader(Rect.fromLTWH(-bladeW / 2, 0, bladeW, bladeH)),
    );
    // Subtle wood grain & spine ridge
    canvas.drawLine(
      Offset(0, 4 * s),
      Offset(0, bladeH - 2 * s),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = 1.1 * s,
    );
    // Crisp decal band
    canvas.drawRect(
      Rect.fromLTWH(-bladeW * 0.46, 11 * s, bladeW * 0.92, 8 * s),
      Paint()..color = batGripColor.withValues(alpha: 0.90),
    );
    // Toe guard
    canvas.drawRect(
      Rect.fromLTWH(-bladeW * 0.48, bladeH - 2.5 * s, bladeW * 0.96, 3 * s),
      Paint()..color = const Color(0xFF141816),
    );
    if (swingEase > 0.35) {
      canvas.drawPath(
        bladePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * s
          ..color = const Color(0xFFF3F1E7).withValues(alpha: swingEase * 0.50),
      );
    }
    canvas.restore();

    // Realistic padded batting gloves
    canvas.drawCircle(
      hands.translate(-2.8 * s, 0),
      4.4 * s,
      Paint()..color = const Color(0xFFF3F1E7),
    );
    canvas.drawCircle(
      hands.translate(2.8 * s, -1.8 * s),
      4.4 * s,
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
        center: basePos.translate(3 * s, 1 * s),
        width: 32 * s,
        height: 8 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.34),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    final bob = releasing ? -5 * s : stride.abs() * -3.0 * s;

    _drawSimpleLimb(
      canvas,
      Offset(-4.5 * s, -24 * s + bob),
      Offset(-7.5 * s + stride * 6.5 * s, -2 * s),
      4.8 * s,
      const Color(0xFFDDDFDA),
    );
    _drawSimpleLimb(
      canvas,
      Offset(4.5 * s, -24 * s + bob),
      Offset(7.5 * s - stride * 6.5 * s, -2 * s),
      4.8 * s,
      const Color(0xFFCFD3CD),
    );

    _shirt(canvas, s, bob, jerseyColor, accentColor, -43);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(0, -35 * s + bob),
        width: 14 * s,
        height: 4 * s,
      ),
      Paint()..color = accentColor,
    );

    final shoulder = Offset(8 * s, -41 * s + bob);
    final hand =
        shoulder + Offset(cos(armAngle) * 16 * s, sin(armAngle) * 16 * s);
    _drawSimpleLimb(canvas, shoulder, hand, 3.8 * s, const Color(0xFFC8946D));
    _drawSimpleLimb(
      canvas,
      Offset(-8 * s, -41 * s + bob),
      Offset(-14 * s, -32 * s + bob - stride * 4.5 * s),
      3.4 * s,
      const Color(0xFFC8946D),
    );

    final head = Offset(0, -50 * s + bob);
    canvas.drawCircle(head, 6.4 * s, Paint()..color = const Color(0xFFC8946D));
    canvas.drawArc(
      Rect.fromCircle(center: head, radius: 6.7 * s),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFF141816),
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
    bool keeping = false,
    double catchPose = 0,
    double throwPose = 0,
  }) {
    final s = scale;
    final stride = chasing ? sin(phase * 14) : 0.0;
    final bob =
        (chasing ? stride.abs() * -2.2 * s : sin(phase * 2.4) * 0.8 * s) +
        (keeping ? 8 * s : 0.0);

    canvas.drawOval(
      Rect.fromCenter(
        center: basePos.translate(0, 1 * s),
        width: 24 * s,
        height: 6.5 * s,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    canvas.save();
    canvas.translate(basePos.dx, basePos.dy);
    _drawSimpleLimb(
      canvas,
      Offset(-3.6 * s, -19 * s + bob),
      Offset((keeping ? -10.0 : -5.5) * s + stride * 5.2 * s, -1 * s),
      4.2 * s,
      const Color(0xFFDDDFDA),
    );
    _drawSimpleLimb(
      canvas,
      Offset(3.6 * s, -19 * s + bob),
      Offset((keeping ? 10.0 : 5.5) * s - stride * 5.2 * s, -1 * s),
      4.2 * s,
      const Color(0xFFCFD3CD),
    );
    _shirt(canvas, s * 0.82, bob, jerseyColor, accentColor, -43);
    canvas.drawLine(
      Offset(-6 * s, -28 * s + bob),
      Offset(6 * s, -28 * s + bob),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2.2 * s,
    );
    final armLift =
        (keeping
                ? 10.0
                : chasing
                ? -4.0
                : 2.0) *
            s -
        catchPose * 25 * s;
    final leftGlove = Offset(
      -12 * s + catchPose * 8 * s,
      -26 * s + bob + armLift,
    );
    final rightGlove = Offset(
      12 * s - catchPose * 8 * s + throwPose * 11 * s,
      -26 * s + bob + armLift - throwPose * 18 * s,
    );
    _drawSimpleLimb(
      canvas,
      Offset(-7 * s, -34 * s + bob),
      leftGlove,
      3.0 * s,
      const Color(0xFFC8946D),
    );
    _drawSimpleLimb(
      canvas,
      Offset(7 * s, -34 * s + bob),
      rightGlove,
      3.0 * s,
      const Color(0xFFC8946D),
    );
    canvas.drawCircle(
      Offset(0, -42.5 * s + bob),
      5.6 * s,
      Paint()..color = const Color(0xFFC8946D),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(0, -42.5 * s + bob), radius: 5.9 * s),
      pi,
      pi,
      true,
      Paint()..color = accentColor,
    );
    if (keeping) {
      final leather = Paint()..color = const Color(0xFFDCC69F);
      canvas.drawCircle(leftGlove, 4.5 * s, leather);
      canvas.drawCircle(rightGlove, 4.5 * s, leather);
    }
    canvas.restore();
  }

  static void _shirt(
    Canvas canvas,
    double s,
    double bob,
    Color jersey,
    Color trim,
    double shoulder,
  ) {
    final top = shoulder * s + bob;
    final silhouette = Path()
      ..moveTo(-5 * s, top)
      ..quadraticBezierTo(0, top + 3 * s, 5 * s, top)
      ..lineTo(11 * s, top + 4 * s)
      ..lineTo(9 * s, top + 10 * s)
      ..lineTo(6 * s, top + 9 * s)
      ..lineTo(6.5 * s, top + 22 * s)
      ..lineTo(-6.5 * s, top + 22 * s)
      ..lineTo(-6 * s, top + 9 * s)
      ..lineTo(-9 * s, top + 10 * s)
      ..lineTo(-11 * s, top + 4 * s)
      ..close();
    canvas.drawPath(
      silhouette,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(jersey, Colors.white, 0.23)!,
            jersey,
            Color.lerp(jersey, const Color(0xFF111611), 0.48)!,
          ],
        ).createShader(Rect.fromLTWH(-11 * s, top, 22 * s, 22 * s)),
    );
    canvas.drawLine(
      Offset(-5 * s, top + s),
      Offset(5 * s, top + s),
      Paint()
        ..color = trim
        ..strokeWidth = 1.1 * s,
    );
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
    required Color trimColor,
  }) {
    _drawSimpleLimb(canvas, hip, knee, 10.6 * s, trouserColor);
    _drawSimpleLimb(canvas, knee, ankle, 11.2 * s, padColor);
    final rollPaint = Paint()
      ..color = const Color(0xFFC5C7BE)
      ..strokeWidth = 1.4 * s;
    canvas.drawLine(
      knee.translate(-4.2 * s, 2 * s),
      knee.translate(4.2 * s, 2 * s),
      rollPaint,
    );
    canvas.drawLine(
      knee.translate(-4.2 * s, 7 * s),
      knee.translate(4.2 * s, 7 * s),
      rollPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: ankle.translate(1 * s, 1 * s),
          width: 13 * s,
          height: 6.2 * s,
        ),
        Radius.circular(3 * s),
      ),
      Paint()..color = shoeColor,
    );
    canvas.drawLine(
      ankle.translate(-3.5 * s, 2.2 * s),
      ankle.translate(5.5 * s, 2.2 * s),
      Paint()
        ..color = trimColor
        ..strokeWidth = 1.4 * s,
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
    _drawSimpleLimb(canvas, elbow, hand, 5.6 * s, const Color(0xFFC8946D));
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
