import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class CrownLogo extends StatelessWidget {
  const CrownLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size, size * 0.72),
        painter: _CrownPainter(),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    final path = Path()
      ..moveTo(w * 0.12, h * 0.84)
      ..lineTo(w * 0.06, h * 0.30)
      ..lineTo(w * 0.30, h * 0.54)
      ..lineTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.70, h * 0.54)
      ..lineTo(w * 0.94, h * 0.30)
      ..lineTo(w * 0.88, h * 0.84)
      ..close();

    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    final goldGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFF59D),
        Color(0xFFFFC107),
        Color(0xFFD97706),
      ],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, Paint()..shader = goldGradient);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.032
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF78350F),
    );

    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.78, w * 0.80, h * 0.16),
      Radius.circular(h * 0.08),
    );
    canvas.drawRRect(bandRect, Paint()..shader = goldGradient);
    canvas.drawRRect(
      bandRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.028
        ..color = const Color(0xFF78350F),
    );

    final jewels = [
      (Offset(w * 0.06, h * 0.28), const Color(0xFFD9231F), w * 0.055),
      (Offset(w * 0.50, h * 0.11), const Color(0xFF1D4ED8), w * 0.072),
      (Offset(w * 0.94, h * 0.28), const Color(0xFF15803D), w * 0.055),
    ];
    for (final (center, color, radius) in jewels) {
      canvas.drawCircle(center, radius, Paint()..color = color);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFFFF7CC),
      );
    }

    canvas.drawCircle(
      Offset(w * 0.50, h * 0.58),
      w * 0.055,
      Paint()..color = const Color(0xFFD9231F),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum ModeEmblemKind {
  online,
  vsComputer,
  passAndPlay,
  quickRush,
}

/// Custom-drawn tactile Ludo game emblem replacing stock Material circle icons.
class ModeEmblem extends StatelessWidget {
  const ModeEmblem({
    super.key,
    required this.kind,
    this.size = 44,
  });

  final ModeEmblemKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(size, size),
        painter: _ModeEmblemPainter(kind),
      ),
    );
  }
}

class _ModeEmblemPainter extends CustomPainter {
  _ModeEmblemPainter(this.kind);
  final ModeEmblemKind kind;

  void _drawMiniPawn(Canvas canvas, Offset base, double scale, Color fill, Color dark) {
    final headCenter = Offset(base.dx, base.dy - 10 * scale);
    final bodyPath = Path()
      ..moveTo(base.dx - 7.5 * scale, base.dy + 7 * scale)
      ..quadraticBezierTo(base.dx - 4.5 * scale, base.dy - 2 * scale, base.dx, base.dy - 6 * scale)
      ..quadraticBezierTo(base.dx + 4.5 * scale, base.dy - 2 * scale, base.dx + 7.5 * scale, base.dy + 7 * scale)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = dark);
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      headCenter,
      5.2 * scale,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [Colors.white, fill, dark],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: headCenter, radius: 5.2 * scale)),
    );
    canvas.drawCircle(
      headCenter,
      5.2 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final s = size.width / 44.0;

    switch (kind) {
      case ModeEmblemKind.online:
        // Two opposite pawns with golden signal arc
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: 17 * s),
          -math.pi * 0.82,
          math.pi * 0.64,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2 * s
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFFFFE082),
        );
        _drawMiniPawn(canvas, Offset(c.dx - 7 * s, c.dy + 5 * s), 0.95 * s, const Color(0xFFF5B700), const Color(0xFFB45309));
        _drawMiniPawn(canvas, Offset(c.dx + 7 * s, c.dy + 5 * s), 0.95 * s, const Color(0xFF60A5FA), const Color(0xFF1E3A8A));
      case ModeEmblemKind.vsComputer:
        // Red player pawn vs metallic silver die/bot cube
        _drawMiniPawn(canvas, Offset(c.dx - 7 * s, c.dy + 5 * s), 1.0 * s, const Color(0xFFFF6B6B), const Color(0xFF991B1B));
        final dieRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(c.dx + 8 * s, c.dy + 2 * s), width: 15 * s, height: 15 * s),
          Radius.circular(3.5 * s),
        );
        canvas.drawRRect(dieRect, Paint()..color = const Color(0xFFF8FAFC));
        canvas.drawRRect(
          dieRect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xFF334155),
        );
        canvas.drawCircle(Offset(c.dx + 8 * s, c.dy + 2 * s), 2.3 * s, Paint()..color = const Color(0xFFD9231F));
      case ModeEmblemKind.passAndPlay:
        // Twin green & yellow pawns side by side
        _drawMiniPawn(canvas, Offset(c.dx - 7.5 * s, c.dy + 5 * s), 1.0 * s, const Color(0xFF4ADE80), const Color(0xFF14532D));
        _drawMiniPawn(canvas, Offset(c.dx + 7.5 * s, c.dy + 5 * s), 1.0 * s, const Color(0xFFFDE047), const Color(0xFFB45309));
      case ModeEmblemKind.quickRush:
        // Golden speed bolt behind mini pawn
        final bolt = Path()
          ..moveTo(c.dx + 3 * s, c.dy - 14 * s)
          ..lineTo(c.dx - 6 * s, c.dy + 1 * s)
          ..lineTo(c.dx + 0.5 * s, c.dy + 1 * s)
          ..lineTo(c.dx - 3 * s, c.dy + 14 * s)
          ..lineTo(c.dx + 8 * s, c.dy - 2 * s)
          ..lineTo(c.dx + 1.5 * s, c.dy - 2 * s)
          ..close();
        canvas.drawPath(bolt, Paint()..color = const Color(0xFFFFE082));
        canvas.drawPath(
          bolt,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = const Color(0xFF78350F),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _ModeEmblemPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.avatarIndex,
    required this.accentColor,
    this.size = 40,
  });

  final int avatarIndex;
  final Color accentColor;
  final double size;

  static const List<String> emojis = [
    '👑',
    '🦁',
    '🦊',
    '🐼',
    '🤖',
    '🧙',
    '🦅',
    '⭐',
  ];

  static const List<String> labels = [
    'Crown',
    'Lion',
    'Fox',
    'Panda',
    'Robot',
    'Wizard',
    'Eagle',
    'Star',
  ];

  @override
  Widget build(BuildContext context) {
    final glyph = emojis[avatarIndex % emojis.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withValues(alpha: 0.95),
              Color.lerp(accentColor, Colors.black, 0.35)!,
            ],
          ),
          border: Border.all(color: const Color(0xFFFFD54F), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          glyph,
          style: TextStyle(fontSize: size * 0.52),
        ),
      ),
    );
  }
}

class StarfieldBackdrop extends StatelessWidget {
  const StarfieldBackdrop({
    super.key,
    required this.colors,
    required this.child,
  });

  final List<Color> colors;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.35),
          radius: 1.25,
          colors: colors,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _SubtlePatternPainter()),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SubtlePatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final center = Offset(size.width / 2, size.height * 0.32);
    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(center, i * 85.0, paint);
    }

    final dotPaint =
        Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.14);
    final rng = math.Random(42);
    for (int i = 0; i < 28; i++) {
      final dx = rng.nextDouble() * size.width;
      final dy = rng.nextDouble() * size.height;
      final r = 1.2 + rng.nextDouble() * 2.0;
      canvas.drawCircle(Offset(dx, dy), r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
