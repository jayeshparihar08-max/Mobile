import 'dart:ui';

import 'ludo_enums.dart';

class GridCoord {
  const GridCoord(this.row, this.col);

  final int row;
  final int col;

  Offset get center => Offset(col + 0.5, row + 0.5);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridCoord &&
          runtimeType == other.runtimeType &&
          row == other.row &&
          col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridCoord($row, $col)';
}

/// Exact 15x15 Ludo King board geometry.
///
/// Quadrant layout:
/// - Top-Left (rows 0..5, cols 0..5): Green
/// - Top-Right (rows 0..5, cols 9..14): Yellow
/// - Bottom-Right (rows 9..14, cols 9..14): Blue
/// - Bottom-Left (rows 9..14, cols 0..5): Red
class BoardGeometry {
  BoardGeometry._();

  static const int gridSize = 15;

  /// 52-cell clockwise outer track starting at Red's start square (13, 6).
  static const List<GridCoord> mainTrack = [
    // Red arm going UP (col 6, rows 13 -> 9) [0..4]
    GridCoord(13, 6), // 0: Red Start (Safe)
    GridCoord(12, 6), // 1
    GridCoord(11, 6), // 2
    GridCoord(10, 6), // 3
    GridCoord(9, 6), // 4

    // Left arm bottom going LEFT (row 8, cols 5 -> 0) [5..10]
    GridCoord(8, 5), // 5
    GridCoord(8, 4), // 6
    GridCoord(8, 3), // 7
    GridCoord(8, 2), // 8: Star (Safe)
    GridCoord(8, 1), // 9
    GridCoord(8, 0), // 10

    // Left arm tip [11]
    GridCoord(7, 0), // 11: Green home-stretch entry

    // Left arm top going RIGHT (row 6, cols 0 -> 5) [12..17]
    GridCoord(6, 0), // 12
    GridCoord(6, 1), // 13: Green Start (Safe)
    GridCoord(6, 2), // 14
    GridCoord(6, 3), // 15
    GridCoord(6, 4), // 16
    GridCoord(6, 5), // 17

    // Top arm left going UP (col 6, rows 5 -> 0) [18..23]
    GridCoord(5, 6), // 18
    GridCoord(4, 6), // 19
    GridCoord(3, 6), // 20
    GridCoord(2, 6), // 21: Star (Safe)
    GridCoord(1, 6), // 22
    GridCoord(0, 6), // 23

    // Top arm tip [24]
    GridCoord(0, 7), // 24: Yellow home-stretch entry

    // Top arm right going DOWN (col 8, rows 0 -> 5) [25..30]
    GridCoord(0, 8), // 25
    GridCoord(1, 8), // 26: Yellow Start (Safe)
    GridCoord(2, 8), // 27
    GridCoord(3, 8), // 28
    GridCoord(4, 8), // 29
    GridCoord(5, 8), // 30

    // Right arm top going RIGHT (row 6, cols 9 -> 14) [31..36]
    GridCoord(6, 9), // 31
    GridCoord(6, 10), // 32
    GridCoord(6, 11), // 33
    GridCoord(6, 12), // 34: Star (Safe)
    GridCoord(6, 13), // 35
    GridCoord(6, 14), // 36

    // Right arm tip [37]
    GridCoord(7, 14), // 37: Blue home-stretch entry

    // Right arm bottom going LEFT (row 8, cols 14 -> 9) [38..43]
    GridCoord(8, 14), // 38
    GridCoord(8, 13), // 39: Blue Start (Safe)
    GridCoord(8, 12), // 40
    GridCoord(8, 11), // 41
    GridCoord(8, 10), // 42
    GridCoord(8, 9), // 43

    // Bottom arm right going DOWN (col 8, rows 9 -> 14) [44..49]
    GridCoord(9, 8), // 44
    GridCoord(10, 8), // 45
    GridCoord(11, 8), // 46
    GridCoord(12, 8), // 47: Star (Safe)
    GridCoord(13, 8), // 48
    GridCoord(14, 8), // 49

    // Bottom arm tip [50..51]
    GridCoord(14, 7), // 50: Red home-stretch entry
    GridCoord(14, 6), // 51
  ];

  static const Set<int> startTrackIndices = {0, 13, 26, 39};
  static const Set<int> starTrackIndices = {8, 21, 34, 47};
  static const Set<int> safeTrackIndices = {0, 8, 13, 21, 26, 34, 39, 47};

  static const Map<PlayerColor, List<GridCoord>> homeColumns = {
    PlayerColor.red: [
      GridCoord(13, 7),
      GridCoord(12, 7),
      GridCoord(11, 7),
      GridCoord(10, 7),
      GridCoord(9, 7),
    ],
    PlayerColor.green: [
      GridCoord(7, 1),
      GridCoord(7, 2),
      GridCoord(7, 3),
      GridCoord(7, 4),
      GridCoord(7, 5),
    ],
    PlayerColor.yellow: [
      GridCoord(1, 7),
      GridCoord(2, 7),
      GridCoord(3, 7),
      GridCoord(4, 7),
      GridCoord(5, 7),
    ],
    PlayerColor.blue: [
      GridCoord(7, 13),
      GridCoord(7, 12),
      GridCoord(7, 11),
      GridCoord(7, 10),
      GridCoord(7, 9),
    ],
  };

  /// Yard bounds as (topRow, leftCol) for each 6x6 corner.
  static const Map<PlayerColor, GridCoord> yardOrigins = {
    PlayerColor.green: GridCoord(0, 0),
    PlayerColor.yellow: GridCoord(0, 9),
    PlayerColor.blue: GridCoord(9, 9),
    PlayerColor.red: GridCoord(9, 0),
  };

  /// 4 token socket centers inside each 6x6 yard (in 0..15 board coordinates).
  static List<Offset> yardSlots(PlayerColor color) {
    final origin = yardOrigins[color]!;
    final ox = origin.col.toDouble();
    final oy = origin.row.toDouble();
    return [
      Offset(ox + 1.9, oy + 1.9),
      Offset(ox + 4.1, oy + 1.9),
      Offset(ox + 1.9, oy + 4.1),
      Offset(ox + 4.1, oy + 4.1),
    ];
  }

  /// Center triangle goal anchors (in 0..15 board coordinates).
  static const Map<PlayerColor, Offset> homeGoalAnchors = {
    PlayerColor.green: Offset(6.62, 7.5),
    PlayerColor.yellow: Offset(7.5, 6.62),
    PlayerColor.blue: Offset(8.38, 7.5),
    PlayerColor.red: Offset(7.5, 8.38),
  };

  static int globalTrackIndex(PlayerColor color, int progress) {
    assert(progress >= 0 && progress <= 50);
    return (color.startTrackIndex + progress) % mainTrack.length;
  }

  static Offset positionForProgress({
    required PlayerColor color,
    required int slotIndex,
    required int progress,
  }) {
    if (progress < 0) {
      return yardSlots(color)[slotIndex];
    }
    if (progress <= 50) {
      return mainTrack[globalTrackIndex(color, progress)].center;
    }
    if (progress <= 55) {
      return homeColumns[color]![progress - 51].center;
    }
    final anchor = homeGoalAnchors[color]!;
    // Slight cluster offset in the home triangle so all 4 finished tokens stay visible.
    const offsets = [
      Offset(-0.18, -0.18),
      Offset(0.18, -0.18),
      Offset(-0.18, 0.18),
      Offset(0.18, 0.18),
    ];
    return anchor + offsets[slotIndex % 4];
  }

  static PlayerColor? startSquareOwner(int trackIndex) {
    return switch (trackIndex) {
      0 => PlayerColor.red,
      13 => PlayerColor.green,
      26 => PlayerColor.yellow,
      39 => PlayerColor.blue,
      _ => null,
    };
  }
}
