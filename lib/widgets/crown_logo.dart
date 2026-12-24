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
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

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
    canvas.translate(0, 3);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    final goldGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFFFF199),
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
      (Offset(w * 0.06, h * 0.28), const Color(0xFFE52521), w * 0.055),
      (Offset(w * 0.50, h * 0.11), const Color(0xFF1D74F2), w * 0.072),
      (Offset(w * 0.94, h * 0.28), const Color(0xFF16A34A), w * 0.055),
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
      Paint()..color = const Color(0xFFE52521),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
