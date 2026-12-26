import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/board_coordinates.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';

class LudoTokenWidget extends StatefulWidget {
  const LudoTokenWidget({
    super.key,
    required this.token,
    required this.size,
    required this.isMovable,
    required this.isAnimating,
    required this.onTap,
    this.moveOption,
  });

  final LudoToken token;
  final double size;
  final bool isMovable;
  final bool isAnimating;
  final VoidCallback? onTap;
  final MoveOption? moveOption;

  @override
  State<LudoTokenWidget> createState() => _LudoTokenWidgetState();
}

class _LudoTokenWidgetState extends State<LudoTokenWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    if (widget.isMovable) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LudoTokenWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isMovable && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isMovable && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _locationDescription() {
    final t = widget.token;
    if (t.isInYard) return 'in yard';
    if (t.isHome) return 'in home goal';
    if (t.isInHomeColumn) return 'in home column step ${t.progress - 50}';
    final track = t.globalTrackIndex;
    final isSafe =
        track != null && BoardGeometry.safeTrackIndices.contains(track);
    return 'on track step ${t.progress + 1}${isSafe ? ' (safe square)' : ''}';
  }

  String _semanticLabel() {
    final base =
        '${widget.token.color.label} token ${widget.token.slotIndex + 1}, ${_locationDescription()}';
    final opt = widget.moveOption;
    if (!widget.isMovable || opt == null) return base;
    if (opt.willReachHome) return '$base, movable to reach home';
    if (opt.willCapture) return '$base, movable to capture opponent';
    if (opt.isLeavingYard) return '$base, movable to start square';
    return '$base, movable';
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.token.color;
    return Semantics(
      button: widget.isMovable,
      enabled: widget.isMovable,
      label: _semanticLabel(),
      hint: widget.isMovable ? 'Double tap to move token' : null,
      child: FocusableActionDetector(
        enabled: widget.isMovable,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (widget.isMovable) widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.isMovable ? widget.onTap : null,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              final pulse = widget.isMovable ? _pulseController.value : 0.0;
              final scale = widget.isAnimating
                  ? 1.24
                  : (widget.isMovable ? 1.05 + pulse * 0.14 : 1.0);

              return Transform.scale(
                scale: scale,
                child: SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (widget.isMovable || _focused)
                        Container(
                          width: widget.size * (0.98 + pulse * 0.2),
                          height: widget.size * (0.98 + pulse * 0.2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _focused
                                  ? Colors.cyanAccent
                                  : const Color(0xFFFFF59D)
                                      .withValues(alpha: 0.92 - pulse * 0.25),
                              width: _focused ? 3.0 : 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (_focused
                                        ? Colors.cyanAccent
                                        : const Color(0xFFFFD54F))
                                    .withValues(alpha: 0.55),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      ExcludeSemantics(
                        child: CustomPaint(
                          size: Size(widget.size * 0.92, widget.size * 0.92),
                          painter: _SculptedPawnPainter(
                            color: color,
                            elevated: widget.isAnimating || widget.isMovable,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SculptedPawnPainter extends CustomPainter {
  _SculptedPawnPainter({required this.color, required this.elevated});

  final PlayerColor color;
  final bool elevated;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final outerR = w * 0.45;

    // 1. Contact drop shadow
    canvas.drawCircle(
      Offset(center.dx, center.dy + (elevated ? h * 0.11 : h * 0.07)),
      outerR * 0.98,
      Paint()
        ..color = Colors.black.withValues(alpha: elevated ? 0.46 : 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, elevated ? 4 : 2.2),
    );

    // 2. Crisp white outer pedestal rim
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFE2E8F0)],
        ).createShader(Rect.fromCircle(center: center, radius: outerR)),
    );
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = color.dark.withValues(alpha: 0.7),
    );

    // 3. Lower dark bevel skirt
    final skirtCenter = Offset(center.dx, center.dy + h * 0.02);
    final skirtR = outerR * 0.80;
    canvas.drawCircle(skirtCenter, skirtR, Paint()..color = color.dark);

    // 4. Sculpted glossy dome
    final domeCenter = Offset(center.dx, center.dy - h * 0.03);
    final domeR = outerR * 0.74;
    canvas.drawCircle(
      domeCenter,
      domeR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 1.0,
          colors: [
            Color.lerp(color.light, Colors.white, 0.32)!,
            color.primary,
            color.dark,
          ],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Rect.fromCircle(center: domeCenter, radius: domeR)),
    );

    // 5. Inner metallic cap ring
    final capR = domeR * 0.56;
    canvas.drawCircle(
      domeCenter,
      capR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, w * 0.045)
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    // 6. Subtle geometric emblem per color (colorblind differentiation without poker-chip text)
    final emblemPaint = Paint()
      ..color = color.onPrimaryText.withValues(alpha: 0.92);
    final er = capR * 0.52;
    switch (color) {
      case PlayerColor.red:
        // Diamond
        final p = Path()
          ..moveTo(domeCenter.dx, domeCenter.dy - er)
          ..lineTo(domeCenter.dx + er, domeCenter.dy)
          ..lineTo(domeCenter.dx, domeCenter.dy + er)
          ..lineTo(domeCenter.dx - er, domeCenter.dy)
          ..close();
        canvas.drawPath(p, emblemPaint);
      case PlayerColor.green:
        // Upward triangle
        final p = Path()
          ..moveTo(domeCenter.dx, domeCenter.dy - er)
          ..lineTo(domeCenter.dx + er * 0.9, domeCenter.dy + er * 0.75)
          ..lineTo(domeCenter.dx - er * 0.9, domeCenter.dy + er * 0.75)
          ..close();
        canvas.drawPath(p, emblemPaint);
      case PlayerColor.yellow:
        // Solid crown dot
        canvas.drawCircle(domeCenter, er * 0.72, emblemPaint);
      case PlayerColor.blue:
        // Rounded square
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: domeCenter,
              width: er * 1.35,
              height: er * 1.35,
            ),
            Radius.circular(er * 0.25),
          ),
          emblemPaint,
        );
    }

    // 7. Top-left glossy specular gleam
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(domeCenter.dx - domeR * 0.30, domeCenter.dy - domeR * 0.34),
        width: domeR * 0.42,
        height: domeR * 0.24,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
  }

  @override
  bool shouldRepaint(covariant _SculptedPawnPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.elevated != elevated;
}
