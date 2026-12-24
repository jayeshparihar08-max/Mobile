import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class LudoDice extends StatefulWidget {
  const LudoDice({
    super.key,
    required this.value,
    required this.isRolling,
    required this.canRoll,
    required this.accentColor,
    required this.onTap,
    this.size = 54,
  });

  final int value;
  final bool isRolling;
  final bool canRoll;
  final Color accentColor;
  final VoidCallback? onTap;
  final double size;

  @override
  State<LudoDice> createState() => _LudoDiceState();
}

class _LudoDiceState extends State<LudoDice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _rollTimer;
  int _displayFace = 1;
  double _spinAngle = 0;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _displayFace = widget.value;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant LudoDice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isRolling) {
      _displayFace = widget.value;
    }
    if (oldWidget.isRolling != widget.isRolling ||
        oldWidget.canRoll != widget.canRoll) {
      _syncAnimations();
    }
  }

  void _syncAnimations() {
    _rollTimer?.cancel();
    _rollTimer = null;

    if (widget.isRolling) {
      _rollTimer = Timer.periodic(const Duration(milliseconds: 70), (timer) {
        if (!mounted) return;
        setState(() {
          _displayFace = (_displayFace % 6) + 1;
          _spinAngle += math.pi / 3;
        });
      });
    } else {
      _spinAngle = 0;
    }

    if (widget.canRoll && !widget.isRolling) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _rollTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final face = widget.isRolling ? _displayFace : widget.value;
    final effectiveSize = math.max(widget.size, 48.0);
    final semanticLabel = widget.isRolling
        ? 'Rolling dice'
        : (widget.canRoll
            ? 'Roll dice, currently showing ${widget.value}'
            : 'Dice showing ${widget.value}');

    return Semantics(
      button: widget.canRoll,
      enabled: widget.canRoll,
      label: semanticLabel,
      hint: widget.canRoll ? 'Activate to roll the dice' : null,
      child: FocusableActionDetector(
        enabled: widget.canRoll,
        onShowFocusHighlight: (focused) {
          if (_focused != focused) setState(() => _focused = focused);
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (widget.canRoll) widget.onTap?.call();
              return null;
            },
          ),
        },
        child: AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            final pulse = widget.canRoll ? _pulseController.value : 0.0;
            final scale = widget.isRolling
                ? 1.08
                : (widget.canRoll ? 1.0 + pulse * 0.06 : 1.0);

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.canRoll ? widget.onTap : null,
              child: SizedBox(
                width: effectiveSize,
                height: effectiveSize,
                child: Center(
                  child: Transform.scale(
                    scale: scale,
                    child: Transform.rotate(
                      angle: widget.isRolling ? math.sin(_spinAngle) * 0.35 : 0,
                      child: Container(
                        width: effectiveSize,
                        height: effectiveSize,
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(effectiveSize * 0.24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFFFFFFF),
                              Color(0xFFF3EFE4),
                              Color(0xFFE1D8C3),
                            ],
                          ),
                          border: Border.all(
                            color: _focused
                                ? Colors.cyanAccent
                                : (widget.canRoll
                                    ? const Color(0xFFFFD54F)
                                    : widget.accentColor.withValues(alpha: 0.75)),
                            width: _focused ? 3.2 : (widget.canRoll ? 2.8 : 1.8),
                          ),
                          boxShadow: [
                            if (widget.canRoll)
                              BoxShadow(
                                color: const Color(0xFFFFD54F)
                                    .withValues(alpha: 0.4 + pulse * 0.35),
                                blurRadius: 12 + pulse * 6,
                                spreadRadius: 1 + pulse * 2,
                              ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.38),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: CustomPaint(
                          painter: _DicePipPainter(
                            value: face,
                            pipColor: face == 1
                                ? const Color(0xFFD92D20)
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DicePipPainter extends CustomPainter {
  _DicePipPainter({required this.value, required this.pipColor});

  final int value;
  final Color pipColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = value == 1 ? w * 0.125 : w * 0.09;
    final paint = Paint()..color = pipColor;

    const lo = 0.26;
    const mid = 0.50;
    const hi = 0.74;

    final spots = switch (value) {
      1 => [const Offset(mid, mid)],
      2 => [const Offset(lo, lo), const Offset(hi, hi)],
      3 => [
          const Offset(lo, lo),
          const Offset(mid, mid),
          const Offset(hi, hi),
        ],
      4 => [
          const Offset(lo, lo),
          const Offset(hi, lo),
          const Offset(lo, hi),
          const Offset(hi, hi),
        ],
      5 => [
          const Offset(lo, lo),
          const Offset(hi, lo),
          const Offset(mid, mid),
          const Offset(lo, hi),
          const Offset(hi, hi),
        ],
      _ => [
          const Offset(lo, lo),
          const Offset(hi, lo),
          const Offset(lo, mid),
          const Offset(hi, mid),
          const Offset(lo, hi),
          const Offset(hi, hi),
        ],
    };

    for (final s in spots) {
      final center = Offset(s.dx * w, s.dy * h);
      canvas.drawCircle(center, r, paint);
      canvas.drawCircle(
        center - Offset(r * 0.25, r * 0.25),
        r * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DicePipPainter oldDelegate) =>
      oldDelegate.value != value || oldDelegate.pipColor != pipColor;
}
