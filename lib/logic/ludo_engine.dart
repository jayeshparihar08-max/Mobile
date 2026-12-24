import 'dart:math';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../models/board_coordinates.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import 'ludo_ai.dart';
import 'sound_effects.dart';

class BurstEffect {
  const BurstEffect({
    required this.id,
    required this.boardPosition,
    required this.color,
    required this.isHomeCelebration,
  });

  final int id;
  final Offset boardPosition;
  final PlayerColor color;
  final bool isHomeCelebration;
}

class LudoGameController extends ChangeNotifier {
  LudoGameController({
    required this.config,
    Random? random,
    this.rollDuration = const Duration(milliseconds: 480),
    this.hopDuration = const Duration(milliseconds: 95),
    this.botThinkDelay = const Duration(milliseconds: 420),
    this.turnTransitionDelay = const Duration(milliseconds: 520),
    this.enableFeedback = true,
  }) : _random = random ?? Random() {
    _initMatch();
  }

  final GameConfig config;
  final Random _random;
  final Duration rollDuration;
  final Duration hopDuration;
  final Duration botThinkDelay;
  final Duration turnTransitionDelay;
  final bool enableFeedback;

  late final List<LudoPlayer> players;
  int _currentPlayerIndex = 0;
  int _diceValue = 6;
  int _consecutiveSixes = 0;
  TurnPhase _phase = TurnPhase.waitingForRoll;
  List<MoveOption> _legalMoves = const [];
  String _statusBanner = 'Roll the dice to begin!';
  String? _animatingTokenId;
  BurstEffect? _activeBurst;
  EmoteBubble? _activeEmote;
  int _effectCounter = 0;
  int _nextRank = 1;
  bool _disposed = false;

  LudoPlayer get currentPlayer => players[_currentPlayerIndex];
  int get currentPlayerIndex => _currentPlayerIndex;
  int get diceValue => _diceValue;
  int get consecutiveSixes => _consecutiveSixes;
  TurnPhase get phase => _phase;
  List<MoveOption> get legalMoves => _legalMoves;
  String get statusBanner => _statusBanner;
  String? get animatingTokenId => _animatingTokenId;
  BurstEffect? get activeBurst => _activeBurst;
  EmoteBubble? get activeEmote => _activeEmote;
  bool get isGameOver => _phase == TurnPhase.gameOver;

  Set<String> get movableTokenIds =>
      _legalMoves.map((m) => m.token.id).toSet();

  List<LudoPlayer> get rankedPlayers {
    final sorted = List<LudoPlayer>.from(players);
    sorted.sort((a, b) {
      final rankA = a.finishRank ?? 99;
      final rankB = b.finishRank ?? 99;
      if (rankA != rankB) return rankA.compareTo(rankB);
      return b.tokensHomeCount.compareTo(a.tokensHomeCount);
    });
    return sorted;
  }

  void _initMatch() {
    players = config.players.map((setup) {
      final tokens = List<LudoToken>.generate(4, (slot) {
        // In Quick mode, 1 token starts open on the player's start square.
        final startProgress =
            (config.mode == GameMode.quick && slot == 0) ? 0 : -1;
        return LudoToken(
          id: '${setup.color.name}_$slot',
          color: setup.color,
          slotIndex: slot,
          progress: startProgress,
        );
      });
      return LudoPlayer(
        color: setup.color,
        name: setup.name,
        type: setup.type,
        avatarIndex: setup.avatarIndex,
        tokens: tokens,
      );
    }).toList();

    _currentPlayerIndex = 0;
    _diceValue = 1;
    _consecutiveSixes = 0;
    _phase = TurnPhase.waitingForRoll;
    _legalMoves = const [];
    _statusBanner = "${currentPlayer.name}'s turn — Tap dice to roll";
  }

  /// Starts the match loop if player 0 is a bot.
  void startIfBotTurn() {
    if (_disposed) return;
    if (currentPlayer.type.isBot && _phase == TurnPhase.waitingForRoll) {
      _scheduleBotRoll();
    }
  }

  void sendEmote(PlayerColor color, String text) {
    if (_disposed) return;
    _effectCounter++;
    final emoteId = _effectCounter;
    _activeEmote = EmoteBubble(color: color, text: text, id: emoteId);
    notifyListeners();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (_disposed) return;
      if (_activeEmote?.id == emoteId) {
        _activeEmote = null;
        notifyListeners();
      }
    });
  }

  Future<void> rollDice({int? forcedRoll}) async {
    if (_disposed || _phase != TurnPhase.waitingForRoll) return;

    final player = currentPlayer;
    _phase = TurnPhase.rolling;
    player.turnsTaken++;
    _statusBanner = '${player.name} is rolling...';
    if (enableFeedback) {
      SoundEffects.playDiceRoll(
        sound: config.soundEnabled,
        haptics: config.hapticsEnabled,
      );
    }
    notifyListeners();

    if (rollDuration > Duration.zero) {
      await Future.delayed(rollDuration);
      if (_disposed) return;
    }

    final rolled = forcedRoll ?? (_random.nextInt(6) + 1);
    _diceValue = rolled;
    if (rolled == 6) {
      player.sixesRolled++;
      _consecutiveSixes++;
    } else {
      _consecutiveSixes = 0;
    }

    // Classic Ludo King rule: 3 consecutive sixes forfeit the turn.
    if (_consecutiveSixes >= 3) {
      _consecutiveSixes = 0;
      _legalMoves = const [];
      _statusBanner = '${player.name} rolled three 6s! Turn skipped.';
      notifyListeners();

      if (turnTransitionDelay > Duration.zero) {
        await Future.delayed(turnTransitionDelay);
        if (_disposed) return;
      }
      _advanceToNextPlayer();
      return;
    }

    _legalMoves = computeLegalMoves(player, rolled);

    if (_legalMoves.isEmpty) {
      _statusBanner = '${player.name} rolled $rolled — No valid moves';
      notifyListeners();

      if (turnTransitionDelay > Duration.zero) {
        await Future.delayed(turnTransitionDelay);
        if (_disposed) return;
      }
      _advanceToNextPlayer();
      return;
    }

    // Check if human player has a trivial single choice and autoMoveSingleOption is on.
    if (!player.type.isBot &&
        config.autoMoveSingleOption &&
        _hasSingleEffectiveChoice(_legalMoves)) {
      _phase = TurnPhase.waitingForMove;
      _statusBanner = '${player.name} rolled $rolled';
      notifyListeners();
      if (botThinkDelay > Duration.zero) {
        await Future.delayed(const Duration(milliseconds: 220));
        if (_disposed) return;
      }
      await executeMove(_legalMoves.first);
      return;
    }

    _phase = TurnPhase.waitingForMove;
    _statusBanner = player.type.isBot
        ? '${player.name} rolled $rolled'
        : '${player.name} rolled $rolled — Pick a glowing token';
    notifyListeners();

    if (player.type.isBot) {
      if (botThinkDelay > Duration.zero) {
        await Future.delayed(botThinkDelay);
        if (_disposed) return;
      }
      final choice = LudoAI.chooseBestMove(
        player: player,
        options: _legalMoves,
        allPlayers: players,
        random: _random,
      );
      await executeMove(choice);
    }
  }

  bool _hasSingleEffectiveChoice(List<MoveOption> moves) {
    if (moves.length == 1) return true;
    final firstFrom = moves.first.fromProgress;
    return moves.every((m) => m.fromProgress == firstFrom);
  }

  List<MoveOption> computeLegalMoves(LudoPlayer player, int roll) {
    final options = <MoveOption>[];
    for (final token in player.tokens) {
      if (token.isHome) continue;

      if (token.isInYard) {
        if (roll == 6) {
          final captured = _findCapturableOpponents(player.color, 0);
          options.add(
            MoveOption(
              token: token,
              fromProgress: -1,
              toProgress: 0,
              capturedTokens: captured,
              willReachHome: false,
              isLeavingYard: true,
            ),
          );
        }
        continue;
      }

      final target = token.progress + roll;
      if (target <= 56) {
        final captured = target <= 50
            ? _findCapturableOpponents(player.color, target)
            : const <LudoToken>[];
        options.add(
          MoveOption(
            token: token,
            fromProgress: token.progress,
            toProgress: target,
            capturedTokens: captured,
            willReachHome: target == 56,
            isLeavingYard: false,
          ),
        );
      }
    }
    return options;
  }

  List<LudoToken> _findCapturableOpponents(
    PlayerColor moverColor,
    int moverProgress,
  ) {
    if (moverProgress < 0 || moverProgress > 50) return const [];
    final targetTrack = BoardGeometry.globalTrackIndex(moverColor, moverProgress);
    if (BoardGeometry.safeTrackIndices.contains(targetTrack)) {
      return const [];
    }

    final victims = <LudoToken>[];
    for (final other in players) {
      if (other.color == moverColor || other.hasFinished) continue;
      for (final oppToken in other.tokens) {
        if (oppToken.isOnMainTrack && oppToken.globalTrackIndex == targetTrack) {
          victims.add(oppToken);
        }
      }
    }
    return victims;
  }

  Future<void> selectToken(LudoToken token) async {
    if (_disposed || _phase != TurnPhase.waitingForMove) return;
    if (currentPlayer.type.isBot) return;
    final option = _legalMoves.where((m) => m.token.id == token.id).firstOrNull;
    if (option == null) return;
    await executeMove(option);
  }

  Future<void> executeMove(MoveOption option) async {
    if (_disposed || _phase != TurnPhase.waitingForMove) return;

    final player = currentPlayer;
    final token = option.token;
    _phase = TurnPhase.animatingMove;
    _legalMoves = const [];
    _animatingTokenId = token.id;
    notifyListeners();

    if (option.isLeavingYard) {
      token.progress = 0;
      if (enableFeedback) {
        SoundEffects.playHop(
          sound: config.soundEnabled,
          haptics: config.hapticsEnabled,
        );
      }
      notifyListeners();
      if (hopDuration > Duration.zero) {
        await Future.delayed(hopDuration);
        if (_disposed) return;
      }
    } else {
      for (int step = option.fromProgress + 1; step <= option.toProgress; step++) {
        token.progress = step;
        if (enableFeedback) {
          SoundEffects.playHop(
            sound: config.soundEnabled,
            haptics: config.hapticsEnabled,
          );
        }
        notifyListeners();
        if (hopDuration > Duration.zero) {
          await Future.delayed(hopDuration);
          if (_disposed) return;
        }
      }
    }

    _animatingTokenId = null;

    // Handle captures.
    bool didCapture = false;
    if (option.capturedTokens.isNotEmpty) {
      didCapture = true;
      player.capturesCount += option.capturedTokens.length;
      final impactPos = BoardGeometry.positionForProgress(
        color: token.color,
        slotIndex: token.slotIndex,
        progress: token.progress,
      );
      for (final victim in option.capturedTokens) {
        victim.progress = -1;
      }
      _triggerBurst(impactPos, player.color, isHome: false);
      if (enableFeedback) {
        SoundEffects.playCapture(
          sound: config.soundEnabled,
          haptics: config.hapticsEnabled,
        );
      }
      if (player.type.isBot && _random.nextDouble() < 0.65) {
        sendEmote(player.color, 'Oops! 😅');
      }
    }

    // Handle reaching home.
    if (option.willReachHome) {
      final homePos = BoardGeometry.positionForProgress(
        color: token.color,
        slotIndex: token.slotIndex,
        progress: 56,
      );
      _triggerBurst(homePos, player.color, isHome: true);
      if (enableFeedback) {
        SoundEffects.playHome(
          sound: config.soundEnabled,
          haptics: config.hapticsEnabled,
        );
      }
    }

    // Check if player just won / finished!
    if (player.tokensHomeCount >= config.mode.tokensRequiredToWin &&
        !player.hasFinished) {
      player.finishRank = _nextRank++;
      _consecutiveSixes = 0;

      final remaining = players.where((p) => !p.hasFinished).toList();
      if (remaining.length <= 1) {
        if (remaining.length == 1) {
          remaining.first.finishRank = _nextRank++;
        }
        _phase = TurnPhase.gameOver;
        final winner = rankedPlayers.first;
        _statusBanner = '${winner.name} wins the crown!';
        notifyListeners();
        return;
      } else {
        _statusBanner = '${player.name} finished #${player.finishRank}!';
        notifyListeners();
        if (turnTransitionDelay > Duration.zero) {
          await Future.delayed(turnTransitionDelay);
          if (_disposed) return;
        }
        _advanceToNextPlayer();
        return;
      }
    }

    // Bonus roll for rolling 6, capturing an opponent, or reaching home.
    final getsBonusRoll = _diceValue == 6 || didCapture || option.willReachHome;
    if (getsBonusRoll) {
      _phase = TurnPhase.waitingForRoll;
      if (didCapture) {
        _statusBanner = '${player.name} captured! Bonus roll!';
      } else if (option.willReachHome) {
        _statusBanner = '${player.name} reached Home! Bonus roll!';
      } else {
        _statusBanner = '${player.name} rolled 6 — Bonus roll!';
      }
      notifyListeners();
      if (player.type.isBot) {
        _scheduleBotRoll();
      }
      return;
    }

    _advanceToNextPlayer();
  }

  void _triggerBurst(
    Offset boardPosition,
    PlayerColor color, {
    required bool isHome,
  }) {
    _effectCounter++;
    final burstId = _effectCounter;
    _activeBurst = BurstEffect(
      id: burstId,
      boardPosition: boardPosition,
      color: color,
      isHomeCelebration: isHome,
    );
    Future.delayed(const Duration(milliseconds: 650), () {
      if (_disposed) return;
      if (_activeBurst?.id == burstId) {
        _activeBurst = null;
        notifyListeners();
      }
    });
  }

  void _advanceToNextPlayer() {
    if (_disposed || _phase == TurnPhase.gameOver) return;
    _consecutiveSixes = 0;
    _legalMoves = const [];

    for (int offset = 1; offset <= players.length; offset++) {
      final candidate = (_currentPlayerIndex + offset) % players.length;
      if (!players[candidate].hasFinished) {
        _currentPlayerIndex = candidate;
        break;
      }
    }

    _phase = TurnPhase.waitingForRoll;
    _statusBanner = currentPlayer.type.isBot
        ? "${currentPlayer.name}'s turn..."
        : "${currentPlayer.name}'s turn — Tap dice";
    notifyListeners();

    if (currentPlayer.type.isBot) {
      _scheduleBotRoll();
    }
  }

  void _scheduleBotRoll() {
    if (botThinkDelay == Duration.zero) {
      rollDice();
      return;
    }
    Future.delayed(botThinkDelay, () {
      if (_disposed) return;
      if (_phase == TurnPhase.waitingForRoll && currentPlayer.type.isBot) {
        rollDice();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
