import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_king/logic/ludo_ai.dart';
import 'package:ludo_king/logic/ludo_engine.dart';
import 'package:ludo_king/models/board_coordinates.dart';
import 'package:ludo_king/models/ludo_enums.dart';
import 'package:ludo_king/models/ludo_models.dart';

LudoGameController _createTestController({
  GameMode mode = GameMode.classic,
  bool autoMoveSingle = false,
}) {
  return LudoGameController(
    config: GameConfig(
      mode: mode,
      autoMoveSingleOption: autoMoveSingle,
      players: const [
        PlayerSetupConfig(
          color: PlayerColor.red,
          name: 'Red',
          type: PlayerType.human,
          avatarIndex: 0,
        ),
        PlayerSetupConfig(
          color: PlayerColor.yellow,
          name: 'Yellow',
          type: PlayerType.human,
          avatarIndex: 1,
        ),
      ],
    ),
    random: Random(123),
    rollDuration: Duration.zero,
    hopDuration: Duration.zero,
    botThinkDelay: Duration.zero,
    turnTransitionDelay: Duration.zero,
    enableFeedback: false,
  );
}

void main() {
  group('BoardGeometry', () {
    test('has 52 unique main track cells and 5 home cells per color', () {
      expect(BoardGeometry.mainTrack.length, 52);
      expect(BoardGeometry.mainTrack.toSet().length, 52);
      for (final color in PlayerColor.values) {
        expect(BoardGeometry.homeColumns[color]!.length, 5);
        expect(BoardGeometry.yardSlots(color).length, 4);
      }
    });

    test('start squares and star squares are all marked safe', () {
      expect(
        BoardGeometry.safeTrackIndices,
        containsAll(BoardGeometry.startTrackIndices),
      );
      expect(
        BoardGeometry.safeTrackIndices,
        containsAll(BoardGeometry.starTrackIndices),
      );
      expect(BoardGeometry.safeTrackIndices.length, 8);
    });
  });

  group('LudoGameController rules', () {
    test('rolling < 6 with all tokens in yard passes turn', () async {
      final controller = _createTestController();
      expect(controller.currentPlayer.color, PlayerColor.red);

      await controller.rollDice(forcedRoll: 4);
      expect(controller.currentPlayer.color, PlayerColor.yellow);
      expect(controller.phase, TurnPhase.waitingForRoll);
    });

    test('rolling 6 lets a token exit yard and grants bonus roll', () async {
      final controller = _createTestController();
      await controller.rollDice(forcedRoll: 6);
      expect(controller.phase, TurnPhase.waitingForMove);
      expect(controller.legalMoves.length, 4);

      await controller.selectToken(controller.currentPlayer.tokens.first);
      expect(controller.currentPlayer.tokens.first.progress, 0);
      expect(controller.currentPlayer.color, PlayerColor.red);
      expect(controller.phase, TurnPhase.waitingForRoll);
    });

    test('three consecutive 6s forfeit turn', () async {
      final controller = _createTestController();
      // First 6 -> move token 0 out
      await controller.rollDice(forcedRoll: 6);
      await controller.selectToken(controller.currentPlayer.tokens[0]);
      // Second 6 -> move token 0 forward 6
      await controller.rollDice(forcedRoll: 6);
      await controller.selectToken(controller.currentPlayer.tokens[0]);
      expect(controller.consecutiveSixes, 2);

      // Third 6 -> turn skipped immediately to Yellow!
      await controller.rollDice(forcedRoll: 6);
      expect(controller.currentPlayer.color, PlayerColor.yellow);
      expect(controller.consecutiveSixes, 0);
      expect(controller.phase, TurnPhase.waitingForRoll);
    });

    test('landing on opponent on non-safe square captures and gives bonus roll',
        () async {
      final controller = _createTestController();
      final red = controller.players[0];
      final yellow = controller.players[1];

      // Put Red at progress 4 (track index 4) and Yellow at progress 30
      // Yellow's start is 26 -> progress 30 is (26 + 30) % 52 = track index 4.
      red.tokens[0].progress = 1; // track index 1
      yellow.tokens[0].progress = 30; // track index 4 (non-safe)

      await controller.rollDice(forcedRoll: 3);
      await controller.selectToken(red.tokens[0]);

      expect(red.tokens[0].progress, 4);
      expect(yellow.tokens[0].progress, -1); // sent back to yard
      expect(red.capturesCount, 1);
      expect(controller.currentPlayer.color, PlayerColor.red); // bonus roll
    });

    test('safe star square prevents capture', () async {
      final controller = _createTestController();
      final red = controller.players[0];
      final yellow = controller.players[1];

      // Track index 8 is Star Safe: Red progress 8, Yellow progress (8 - 26 + 52) = 34
      red.tokens[0].progress = 5;
      yellow.tokens[0].progress = 34;

      await controller.rollDice(forcedRoll: 3);
      await controller.selectToken(red.tokens[0]);

      expect(red.tokens[0].progress, 8);
      expect(yellow.tokens[0].progress, 34); // still safe!
      expect(red.capturesCount, 0);
      expect(controller.currentPlayer.color, PlayerColor.yellow);
    });

    test('exact roll required to reach home and grants bonus roll', () async {
      final controller = _createTestController();
      final red = controller.players[0];
      red.tokens[0].progress = 54; // needs 2 to reach 56

      await controller.rollDice(forcedRoll: 4);
      // No legal moves, skips turn to Yellow
      expect(red.tokens[0].progress, 54);
      expect(controller.currentPlayer.color, PlayerColor.yellow);

      // Yellow rolls 1 (no tokens out) -> back to Red
      await controller.rollDice(forcedRoll: 1);
      expect(controller.currentPlayer.color, PlayerColor.red);

      // Red rolls exact 2 -> reaches 56 and gets bonus roll
      await controller.rollDice(forcedRoll: 2);
      await controller.selectToken(red.tokens[0]);
      expect(red.tokens[0].isHome, isTrue);
      expect(controller.currentPlayer.color, PlayerColor.red);
      expect(controller.phase, TurnPhase.waitingForRoll);
    });

    test('Quick mode starts 1 token out and wins with 2 tokens home', () async {
      final controller = _createTestController(mode: GameMode.quick);
      final red = controller.players[0];
      expect(red.tokens[0].progress, 0);
      expect(red.tokens[1].progress, -1);

      red.tokens[0].progress = 56;
      red.tokens[1].progress = 54;

      await controller.rollDice(forcedRoll: 2);
      await controller.selectToken(red.tokens[1]);

      expect(controller.isGameOver, isTrue);
      expect(red.finishRank, 1);
      expect(controller.players[1].finishRank, 2);
    });

    test('AI prioritizes reaching home and capturing opponents', () {
      final controller = _createTestController();
      final red = controller.players[0];
      final yellow = controller.players[1];

      red.tokens[0].progress = 52; // +4 -> 56 (Home)
      red.tokens[1].progress = 10; // +4 -> 14 (plain move)
      yellow.tokens[0].progress = 40;

      final options = controller.computeLegalMoves(red, 4);
      final best = LudoAI.chooseBestMove(
        player: red,
        options: options,
        allPlayers: controller.players,
        random: Random(1),
      );
      expect(best.token.id, red.tokens[0].id);
      expect(best.willReachHome, isTrue);
    });
  });
}
