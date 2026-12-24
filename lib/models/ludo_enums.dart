import 'package:material_ui/material_ui.dart';

enum PlayerColor {
  red,
  green,
  yellow,
  blue;

  String get label => switch (this) {
        PlayerColor.red => 'Red',
        PlayerColor.green => 'Green',
        PlayerColor.yellow => 'Yellow',
        PlayerColor.blue => 'Blue',
      };

  String get shortSymbol => switch (this) {
        PlayerColor.red => 'R',
        PlayerColor.green => 'G',
        PlayerColor.yellow => 'Y',
        PlayerColor.blue => 'B',
      };

  int get startTrackIndex => switch (this) {
        PlayerColor.red => 0,
        PlayerColor.green => 13,
        PlayerColor.yellow => 26,
        PlayerColor.blue => 39,
      };

  Color get primary => switch (this) {
        PlayerColor.red => const Color(0xFFD9231F),
        PlayerColor.green => const Color(0xFF15803D),
        PlayerColor.yellow => const Color(0xFFF5B700),
        PlayerColor.blue => const Color(0xFF1D4ED8),
      };

  Color get onPrimaryText => switch (this) {
        PlayerColor.yellow => const Color(0xFF1E1B08),
        _ => Colors.white,
      };

  Color get dark => switch (this) {
        PlayerColor.red => const Color(0xFF991B1B),
        PlayerColor.green => const Color(0xFF14532D),
        PlayerColor.yellow => const Color(0xFFB45309),
        PlayerColor.blue => const Color(0xFF1E3A8A),
      };

  Color get light => switch (this) {
        PlayerColor.red => const Color(0xFFFF8A8A),
        PlayerColor.green => const Color(0xFF4ADE80),
        PlayerColor.yellow => const Color(0xFFFDE047),
        PlayerColor.blue => const Color(0xFF93C5FD),
      };

  Color get tint => switch (this) {
        PlayerColor.red => const Color(0xFFFEE2E2),
        PlayerColor.green => const Color(0xFFDCFCE7),
        PlayerColor.yellow => const Color(0xFFFEF9C3),
        PlayerColor.blue => const Color(0xFFDBEAFE),
      };
}

enum GameMode {
  classic,
  quick;

  String get title => switch (this) {
        GameMode.classic => 'Classic',
        GameMode.quick => 'Quick Ludo',
      };

  String get subtitle => switch (this) {
        GameMode.classic => 'All 4 tokens home to win',
        GameMode.quick => '1 token starts out • 2 home to win',
      };

  int get tokensRequiredToWin => switch (this) {
        GameMode.classic => 4,
        GameMode.quick => 2,
      };
}

enum PlayerType {
  human,
  computer;

  bool get isBot => this == PlayerType.computer;
}

enum TurnPhase {
  waitingForRoll,
  rolling,
  waitingForMove,
  animatingMove,
  gameOver,
}

enum BoardTheme {
  royalClassic,
  emeraldVelvet,
  midnightGold;

  String get label => switch (this) {
        BoardTheme.royalClassic => 'Royal Classic',
        BoardTheme.emeraldVelvet => 'Emerald Velvet',
        BoardTheme.midnightGold => 'Midnight Gold',
      };

  List<Color> get backgroundGradient => switch (this) {
        BoardTheme.royalClassic => const [
            Color(0xFF0A1647),
            Color(0xFF142A78),
            Color(0xFF071133),
          ],
        BoardTheme.emeraldVelvet => const [
            Color(0xFF052E24),
            Color(0xFF0B4F3E),
            Color(0xFF031F18),
          ],
        BoardTheme.midnightGold => const [
            Color(0xFF14111F),
            Color(0xFF281F3D),
            Color(0xFF0D0B14),
          ],
      };

  Color get boardFrameColor => switch (this) {
        BoardTheme.royalClassic => const Color(0xFFD49B2A),
        BoardTheme.emeraldVelvet => const Color(0xFFE0B24C),
        BoardTheme.midnightGold => const Color(0xFFF0C45A),
      };

  Color get boardSurface => switch (this) {
        BoardTheme.royalClassic => const Color(0xFFFCFBF7),
        BoardTheme.emeraldVelvet => const Color(0xFFF5FBF7),
        BoardTheme.midnightGold => const Color(0xFFF7F4EB),
      };

  Color get gridLine => switch (this) {
        BoardTheme.royalClassic => const Color(0xFFD0D5DD),
        BoardTheme.emeraldVelvet => const Color(0xFFB7CFC4),
        BoardTheme.midnightGold => const Color(0xFFD5CBB8),
      };
}
