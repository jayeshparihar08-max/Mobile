import 'package:material_ui/material_ui.dart';

import '../models/board_coordinates.dart';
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
    final isSafe = track != null && BoardGeometry.safeTrackIndices.contains(track);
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
                  : (widget.isMovable ? 1.04 + pulse * 0.14 : 1.0);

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
                                      .withValues(alpha: 0.9 - pulse * 0.25),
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
                      Container(
                        width: widget.size * 0.84,
                        height: widget.size * 0.84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: const Alignment(-0.3, -0.35),
                            radius: 0.9,
                            colors: [
                              color.light,
                              color.primary,
                              color.dark,
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white,
                            width: widget.size * 0.085,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.42),
                              blurRadius: widget.isAnimating ? 7 : 3.5,
                              offset: Offset(0, widget.isAnimating ? 4 : 2),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: widget.size * 0.44,
                            height: widget.size * 0.44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.85),
                                width: 1.0,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: ExcludeSemantics(
                              child: Text(
                                color.shortSymbol,
                                style: TextStyle(
                                  color: color.onPrimaryText,
                                  fontWeight: FontWeight.w900,
                                  fontSize: (widget.size * 0.24).clamp(7.0, 12.0),
                                  height: 1,
                                ),
                              ),
                            ),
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
