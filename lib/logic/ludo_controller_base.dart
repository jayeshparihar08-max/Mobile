import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';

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

abstract class LudoMatchController extends ChangeNotifier {
  GameConfig get config;
  List<LudoPlayer> get players;
  LudoPlayer get currentPlayer;
  int get currentPlayerIndex;
  int get diceValue;
  TurnPhase get phase;
  List<MoveOption> get legalMoves;
  Set<String> get movableTokenIds;
  String get statusBanner;
  String? get animatingTokenId;
  BurstEffect? get activeBurst;
  EmoteBubble? get activeEmote;
  bool get isGameOver;
  List<LudoPlayer> get rankedPlayers;

  bool get canLocalPlayerAct;
  bool get isOnlineMatch => false;
  String? get roomCode => null;
  PlayerColor? get localPlayerColor => null;
  bool get isRoomWaiting => false;
  bool get isHost => false;
  bool get isSocketConnected => true;

  Future<void> rollDice();
  Future<void> selectToken(LudoToken token);
  void sendEmote(PlayerColor color, String text);
  void startIfBotTurn();
  Future<String?> startOnlineMatchWithBots() async => null;
}
