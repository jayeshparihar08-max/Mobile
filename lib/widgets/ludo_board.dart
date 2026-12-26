import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../logic/ludo_controller_base.dart';
import '../models/board_coordinates.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import 'ludo_token_widget.dart';

class LudoBoard extends StatelessWidget {
  const LudoBoard({
    super.key,
    required this.controller,
    required this.theme,
  });

  final LudoMatchController controller;
  final BoardTheme theme;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: theme.boardFrameColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFF3C4), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final boardSize = constraints.maxWidth;
              final cellSize = boardSize / BoardGeometry.gridSize;
              // Keep deterministic token order for consistent screen-reader traversal.
              final allTokens = controller.players
                  .expand((player) => player.tokens)
                  .toList();
              final moveById = <String, MoveOption>{
                for (final m in controller.legalMoves) m.token.id: m,
              };

              final grouped = <String, List<LudoToken>>{};
              for (final token in allTokens) {
                final pos = BoardGeometry.positionForProgress(
                  color: token.color,
                  slotIndex: token.slotIndex,
                  progress: token.progress,
                );
                final key =
                    '${pos.dx.toStringAsFixed(2)}_${pos.dy.toStringAsFixed(2)}';
                grouped.putIfAbsent(key, () => []).add(token);
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: CustomPaint(
                        painter: _LudoBoardPainter(theme: theme),
                      ),
                    ),
                  ),
                  ...allTokens.map((token) {
                    final basePos = BoardGeometry.positionForProgress(
                      color: token.color,
                      slotIndex: token.slotIndex,
                      progress: token.progress,
                    );
                    final key =
                        '${basePos.dx.toStringAsFixed(2)}_${basePos.dy.toStringAsFixed(2)}';
                    final siblings = grouped[key]!;
                    final clusterIndex = siblings.indexOf(token);
                    final clusterCount = siblings.length;

                    final scaleFactor = switch (clusterCount) {
                      1 => 1.0,
                      2 => 0.78,
                      3 => 0.68,
                      _ => 0.62,
                    };

                    final clusterOffset = _clusterOffset(
                      index: clusterIndex,
                      total: clusterCount,
                      cellSize: cellSize,
                    );

                    final visualSize = cellSize * 0.86 * scaleFactor;
                    // Expand touch target while keeping visual alignment centered.
                    final hitSize = math.max(visualSize, 32.0);
                    final centerPx = Offset(
                      basePos.dx * cellSize + clusterOffset.dx,
                      basePos.dy * cellSize + clusterOffset.dy,
                    );

                    final moveOption = moveById[token.id];
                    final isMovable = moveOption != null &&
                        controller.phase == TurnPhase.waitingForMove &&
                        controller.canLocalPlayerAct;
                    final isAnimating = controller.animatingTokenId == token.id;

                    return AnimatedPositioned(
                      key: ValueKey(token.id),
                      duration: const Duration(milliseconds: 90),
                      curve: Curves.easeOutCubic,
                      left: centerPx.dx - hitSize / 2,
                      top: centerPx.dy - hitSize / 2,
                      width: hitSize,
                      height: hitSize,
                      child: Center(
                        child: LudoTokenWidget(
                          token: token,
                          size: visualSize,
                          isMovable: isMovable,
                          isAnimating: isAnimating,
                          moveOption: moveOption,
                          onTap: () => controller.selectToken(token),
                        ),
                      ),
                    );
                  }),
                  if (controller.activeBurst != null)
                    _BurstOverlay(
                      key: ValueKey(controller.activeBurst!.id),
                      burst: controller.activeBurst!,
                      cellSize: cellSize,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Offset _clusterOffset({
    required int index,
    required int total,
    required double cellSize,
  }) {
    if (total <= 1) return Offset.zero;
    final spread = cellSize * 0.18;
    if (total == 2) {
      return index == 0 ? Offset(-spread, 0) : Offset(spread, 0);
    }
    if (total == 3) {
      final angles = [-math.pi / 2, math.pi / 6, 5 * math.pi / 6];
      final a = angles[index % 3];
      return Offset(math.cos(a) * spread, math.sin(a) * spread);
    }
    final angle = (index / total) * math.pi * 2;
    return Offset(math.cos(angle) * spread, math.sin(angle) * spread);
  }
}

class _BurstOverlay extends StatelessWidget {
  const _BurstOverlay({
    super.key,
    required this.burst,
    required this.cellSize,
  });

  final BurstEffect burst;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    final size = cellSize * 2.2;
    return Positioned(
      left: burst.boardPosition.dx * cellSize - size / 2,
      top: burst.boardPosition.dy * cellSize - size / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.2, end: 1.0),
            duration: const Duration(milliseconds: 520),
            curve: Curves.easeOut,
            builder: (context, t, _) {
              return Opacity(
                opacity: (1.0 - t).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 0.5 + t * 0.9,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: burst.isHomeCelebration
                            ? const Color(0xFFFFD54F)
                            : burst.color.primary,
                        width: 4 * (1 - t * 0.6),
                      ),
                      color: (burst.isHomeCelebration
                              ? const Color(0xFFFFD54F)
                              : burst.color.light)
                          .withValues(alpha: 0.28 * (1 - t)),
                    ),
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

class _LudoBoardPainter extends CustomPainter {
  _LudoBoardPainter({required this.theme});

  final BoardTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / BoardGeometry.gridSize;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = theme.boardSurface,
    );

    for (final entry in BoardGeometry.homeColumns.entries) {
      final fill = Paint()..color = entry.key.primary;
      for (final coord in entry.value) {
        canvas.drawRect(
          Rect.fromLTWH(coord.col * cell, coord.row * cell, cell, cell),
          fill,
        );
      }
    }

    for (int i = 0; i < BoardGeometry.mainTrack.length; i++) {
      final coord = BoardGeometry.mainTrack[i];
      final rect = Rect.fromLTWH(coord.col * cell, coord.row * cell, cell, cell);
      final owner = BoardGeometry.startSquareOwner(i);

      if (owner != null) {
        canvas.drawRect(rect, Paint()..color = owner.primary);
        _drawStar(
          canvas,
          rect.center,
          cell * 0.30,
          owner.onPrimaryText,
        );
      } else if (BoardGeometry.starTrackIndices.contains(i)) {
        canvas.drawRect(
          rect,
          Paint()..color = const Color(0xFFE2E8F0),
        );
        _drawStar(
          canvas,
          rect.center,
          cell * 0.31,
          const Color(0xFF334155),
        );
      }
    }

    final gridPaint = Paint()
      ..color = theme.gridLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int r = 0; r < BoardGeometry.gridSize; r++) {
      for (int c = 0; c < BoardGeometry.gridSize; c++) {
        final inYard = (r < 6 && c < 6) ||
            (r < 6 && c > 8) ||
            (r > 8 && c < 6) ||
            (r > 8 && c > 8);
        final inCenter = r >= 6 && r <= 8 && c >= 6 && c <= 8;
        if (inYard || inCenter) continue;
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          gridPaint,
        );
      }
    }

    for (final color in PlayerColor.values) {
      final origin = BoardGeometry.yardOrigins[color]!;
      final yardRect = Rect.fromLTWH(
        origin.col * cell,
        origin.row * cell,
        6 * cell,
        6 * cell,
      );

      canvas.drawRect(yardRect, Paint()..color = color.primary);
      canvas.drawRect(
        yardRect,
        Paint()
          ..color = color.dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      final innerRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          (origin.col + 0.92) * cell,
          (origin.row + 0.92) * cell,
          4.16 * cell,
          4.16 * cell,
        ),
        Radius.circular(cell * 0.55),
      );
      canvas.drawRRect(innerRect, Paint()..color = Colors.white);
      canvas.drawRRect(
        innerRect,
        Paint()
          ..color = color.dark.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      for (final slot in BoardGeometry.yardSlots(color)) {
        final padCenter = Offset(slot.dx * cell, slot.dy * cell);
        canvas.drawCircle(
          padCenter,
          cell * 0.58,
          Paint()..color = color.tint,
        );
        canvas.drawCircle(
          padCenter,
          cell * 0.58,
          Paint()
            ..color = color.primary.withValues(alpha: 0.6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    final homeRect = Rect.fromLTWH(6 * cell, 6 * cell, 3 * cell, 3 * cell);
    final center = homeRect.center;
    final tl = homeRect.topLeft;
    final tr = homeRect.topRight;
    final br = homeRect.bottomRight;
    final bl = homeRect.bottomLeft;

    _drawTriangle(canvas, tl, bl, center, PlayerColor.green.primary);
    _drawTriangle(canvas, tl, tr, center, PlayerColor.yellow.primary);
    _drawTriangle(canvas, tr, br, center, PlayerColor.blue.primary);
    _drawTriangle(canvas, bl, br, center, PlayerColor.red.primary);

    final dividerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawLine(tl, br, dividerPaint);
    canvas.drawLine(tr, bl, dividerPaint);
    canvas.drawRect(
      homeRect,
      Paint()
        ..color = const Color(0xFF1E293B).withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    canvas.drawCircle(
      center,
      cell * 0.44,
      Paint()..color = const Color(0xFFFFF8E1),
    );
    canvas.drawCircle(
      center,
      cell * 0.44,
      Paint()
        ..color = const Color(0xFFB45309)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    _drawStar(canvas, center, cell * 0.28, const Color(0xFFB45309));
  }

  void _drawTriangle(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset c,
    Color color,
  ) {
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path();
    const points = 5;
    final innerRadius = radius * 0.45;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : innerRadius;
      final angle = -math.pi / 2 + (i * math.pi / points);
      final pt = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LudoBoardPainter oldDelegate) =>
      oldDelegate.theme != theme;
}
