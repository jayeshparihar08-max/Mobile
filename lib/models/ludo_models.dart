import 'board_coordinates.dart';
import 'ludo_enums.dart';

class LudoToken {
  LudoToken({
    required this.id,
    required this.color,
    required this.slotIndex,
    this.progress = -1,
  });

  final String id;
  final PlayerColor color;
  final int slotIndex;

  /// -1 = in yard
  /// 0..50 = outer track steps from player's start square
  /// 51..55 = colored home column
  /// 56 = reached center home goal
  int progress;

  bool get isInYard => progress < 0;
  bool get isHome => progress >= 56;
  bool get isOnBoard => progress >= 0 && progress < 56;
  bool get isOnMainTrack => progress >= 0 && progress <= 50;
  bool get isInHomeColumn => progress >= 51 && progress <= 55;

  int? get globalTrackIndex =>
      isOnMainTrack ? BoardGeometry.globalTrackIndex(color, progress) : null;

  LudoToken copy() => LudoToken(
        id: id,
        color: color,
        slotIndex: slotIndex,
        progress: progress,
      );
}

class PlayerSetupConfig {
  const PlayerSetupConfig({
    required this.color,
    required this.name,
    required this.type,
    required this.avatarIndex,
  });

  final PlayerColor color;
  final String name;
  final PlayerType type;
  final int avatarIndex;

  PlayerSetupConfig copyWith({
    PlayerColor? color,
    String? name,
    PlayerType? type,
    int? avatarIndex,
  }) {
    return PlayerSetupConfig(
      color: color ?? this.color,
      name: name ?? this.name,
      type: type ?? this.type,
      avatarIndex: avatarIndex ?? this.avatarIndex,
    );
  }
}

class GameConfig {
  const GameConfig({
    required this.mode,
    required this.players,
    this.boardTheme = BoardTheme.royalClassic,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.autoMoveSingleOption = true,
  });

  final GameMode mode;
  final List<PlayerSetupConfig> players;
  final BoardTheme boardTheme;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool autoMoveSingleOption;

  GameConfig copyWith({
    GameMode? mode,
    List<PlayerSetupConfig>? players,
    BoardTheme? boardTheme,
    bool? soundEnabled,
    bool? hapticsEnabled,
    bool? autoMoveSingleOption,
  }) {
    return GameConfig(
      mode: mode ?? this.mode,
      players: players ?? this.players,
      boardTheme: boardTheme ?? this.boardTheme,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      autoMoveSingleOption: autoMoveSingleOption ?? this.autoMoveSingleOption,
    );
  }
}

class LudoPlayer {
  LudoPlayer({
    required this.color,
    required this.name,
    required this.type,
    required this.avatarIndex,
    required this.tokens,
    this.finishRank,
    this.capturesCount = 0,
    this.sixesRolled = 0,
    this.turnsTaken = 0,
  });

  final PlayerColor color;
  final String name;
  final PlayerType type;
  final int avatarIndex;
  final List<LudoToken> tokens;
  int? finishRank;
  int capturesCount;
  int sixesRolled;
  int turnsTaken;

  int get tokensHomeCount => tokens.where((t) => t.isHome).length;
  int get tokensOutCount => tokens.where((t) => t.isOnBoard).length;
  int get tokensInYardCount => tokens.where((t) => t.isInYard).length;
  bool get hasFinished => finishRank != null;
}

class MoveOption {
  const MoveOption({
    required this.token,
    required this.fromProgress,
    required this.toProgress,
    required this.capturedTokens,
    required this.willReachHome,
    required this.isLeavingYard,
  });

  final LudoToken token;
  final int fromProgress;
  final int toProgress;
  final List<LudoToken> capturedTokens;
  final bool willReachHome;
  final bool isLeavingYard;

  bool get willCapture => capturedTokens.isNotEmpty;
}

class EmoteBubble {
  const EmoteBubble({
    required this.color,
    required this.text,
    required this.id,
  });

  final PlayerColor color;
  final String text;
  final int id;
}
