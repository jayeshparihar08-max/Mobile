import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Offset;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/board_coordinates.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import 'ludo_controller_base.dart';
import 'online_multiplayer_service.dart';
import 'sound_effects.dart';

class OnlineLudoController extends LudoMatchController {
  OnlineLudoController({
    required this.session,
    required this.service,
    required this.boardTheme,
    this.soundEnabled = true,
    this.hapticsEnabled = true,
  }) {
    _applyServerState(session.initialState, animateMove: false);
    _connectSocket();
  }

  final OnlineRoomSession session;
  final OnlineMultiplayerService service;
  final BoardTheme boardTheme;
  final bool soundEnabled;
  final bool hapticsEnabled;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _socketSub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  List<LudoPlayer> _players = const [];
  int _currentPlayerIndex = 0;
  int _diceValue = 1;
  TurnPhase _phase = TurnPhase.waitingForRoll;
  List<MoveOption> _legalMoves = const [];
  String _statusBanner = 'Connecting...';
  String _roomStatus = 'waiting';
  PlayerColor _hostColor = PlayerColor.red;
  GameMode _mode = GameMode.classic;
  String? _animatingTokenId;
  BurstEffect? _activeBurst;
  EmoteBubble? _activeEmote;
  int _effectCounter = 0;
  String? _lastHandledEventId;
  bool _socketConnected = false;
  bool _disposed = false;

  @override
  GameConfig get config => GameConfig(
        mode: _mode,
        boardTheme: boardTheme,
        soundEnabled: soundEnabled,
        hapticsEnabled: hapticsEnabled,
        players: _players
            .map(
              (p) => PlayerSetupConfig(
                color: p.color,
                name: p.name,
                type: p.type,
                avatarIndex: p.avatarIndex,
              ),
            )
            .toList(),
      );

  @override
  List<LudoPlayer> get players => _players;
  @override
  LudoPlayer get currentPlayer => _players[_currentPlayerIndex];
  @override
  int get currentPlayerIndex => _currentPlayerIndex;
  @override
  int get diceValue => _diceValue;
  @override
  TurnPhase get phase => _phase;
  @override
  List<MoveOption> get legalMoves => _legalMoves;
  @override
  Set<String> get movableTokenIds =>
      _legalMoves.map((m) => m.token.id).toSet();
  @override
  String get statusBanner => _statusBanner;
  @override
  String? get animatingTokenId => _animatingTokenId;
  @override
  BurstEffect? get activeBurst => _activeBurst;
  @override
  EmoteBubble? get activeEmote => _activeEmote;
  @override
  bool get isGameOver => _phase == TurnPhase.gameOver;

  @override
  bool get isOnlineMatch => true;
  @override
  String? get roomCode => session.roomCode;
  @override
  PlayerColor? get localPlayerColor => session.playerColor;
  @override
  bool get isRoomWaiting => _roomStatus == 'waiting';
  @override
  bool get isHost => session.playerColor == _hostColor;
  @override
  bool get isSocketConnected => _socketConnected;

  @override
  bool get canLocalPlayerAct =>
      _roomStatus == 'playing' &&
      _players.isNotEmpty &&
      currentPlayer.color == session.playerColor;

  @override
  List<LudoPlayer> get rankedPlayers {
    final sorted = List<LudoPlayer>.from(_players);
    sorted.sort((a, b) {
      final rankA = a.finishRank ?? 99;
      final rankB = b.finishRank ?? 99;
      if (rankA != rankB) return rankA.compareTo(rankB);
      return b.tokensHomeCount.compareTo(a.tokensHomeCount);
    });
    return sorted;
  }

  void _connectSocket() {
    if (_disposed) return;
    _socketSub?.cancel();
    _pingTimer?.cancel();
    try {
      _channel = service.connectRoomSocket(
        roomCode: session.roomCode,
        seatToken: session.seatToken,
      );
      _socketConnected = true;
      notifyListeners();

      _socketSub = _channel!.stream.listen(
        (raw) => _handleMessage(raw),
        onError: (_) => _scheduleReconnect(),
        onDone: () => _scheduleReconnect(),
      );

      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        if (_disposed) return;
        _send({'type': 'ping'});
      });
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _socketConnected = false;
    notifyListeners();
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 2), () {
      if (!_disposed) _connectSocket();
    });
  }

  void _send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {
      // Reconnect timer will handle dropped channels.
    }
  }

  void _handleMessage(dynamic raw) {
    if (_disposed) return;
    Map<String, dynamic> msg;
    try {
      msg = jsonDecode(raw.toString()) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = msg['type'] as String?;
    if (type == 'state') {
      final event = msg['event'] as Map<String, dynamic>?;
      if (event != null && event['kind'] == 'roll') {
        SoundEffects.playDiceRoll(
          sound: soundEnabled,
          haptics: hapticsEnabled,
        );
      }
      _applyServerState(
        msg['state'] as Map<String, dynamic>,
        animateMove: true,
      );
    } else if (type == 'emote') {
      final color = _parseColor(msg['color'] as String?);
      final text = msg['text'] as String? ?? '';
      _showEmote(color, text);
    } else if (type == 'error') {
      _statusBanner = msg['message'] as String? ?? _statusBanner;
      notifyListeners();
    }
  }

  Future<void> _applyServerState(
    Map<String, dynamic> state, {
    required bool animateMove,
  }) async {
    if (_disposed) return;
    _mode = (state['mode'] as String?) == 'quick'
        ? GameMode.quick
        : GameMode.classic;
    _roomStatus = state['status'] as String? ?? 'waiting';
    _hostColor = _parseColor(state['hostColor'] as String?);
    _diceValue = (state['diceValue'] as num?)?.toInt() ?? 1;
    _currentPlayerIndex = (state['currentPlayerIndex'] as num?)?.toInt() ?? 0;

    final serverPhase = state['phase'] as String? ?? 'waitingForRoll';
    _phase = switch (serverPhase) {
      'waitingForMove' => TurnPhase.waitingForMove,
      'gameOver' => TurnPhase.gameOver,
      _ => TurnPhase.waitingForRoll,
    };

    _statusBanner = state['statusBanner'] as String? ?? '';

    final rawPlayers = state['players'] as List<dynamic>? ?? [];
    final parsedPlayers = rawPlayers.map((rp) {
      final map = rp as Map<String, dynamic>;
      final color = _parseColor(map['color'] as String?);
      final rawTokens = map['tokens'] as List<dynamic>? ?? [];
      final tokens = rawTokens.map((rt) {
        final tm = rt as Map<String, dynamic>;
        return LudoToken(
          id: tm['id'] as String,
          color: color,
          slotIndex: (tm['slotIndex'] as num).toInt(),
          progress: (tm['progress'] as num).toInt(),
        );
      }).toList();

      return LudoPlayer(
        color: color,
        name: map['name'] as String? ?? color.label,
        type: (map['isBot'] as bool? ?? false)
            ? PlayerType.computer
            : PlayerType.human,
        avatarIndex: (map['avatarIndex'] as num?)?.toInt() ?? 0,
        tokens: tokens,
        finishRank: (map['finishRank'] as num?)?.toInt(),
        capturesCount: (map['capturesCount'] as num?)?.toInt() ?? 0,
        sixesRolled: (map['sixesRolled'] as num?)?.toInt() ?? 0,
        turnsTaken: (map['turnsTaken'] as num?)?.toInt() ?? 0,
      );
    }).toList();

    final lastEvent = state['lastEvent'] as Map<String, dynamic>?;
    final eventId = lastEvent?['id'] as String?;

    if (animateMove &&
        lastEvent != null &&
        eventId != null &&
        eventId != _lastHandledEventId &&
        _players.isNotEmpty) {
      _lastHandledEventId = eventId;
      final tokenId = lastEvent['tokenId'] as String;
      final fromP = (lastEvent['fromProgress'] as num).toInt();
      final toP = (lastEvent['toProgress'] as num).toInt();
      final capturedIds =
          (lastEvent['capturedTokenIds'] as List<dynamic>? ?? []).cast<String>();
      final reachedHome = lastEvent['willReachHome'] as bool? ?? false;

      // Step through hops visually on the current player list before applying final snapshot
      final movingToken = _players
          .expand((p) => p.tokens)
          .where((t) => t.id == tokenId)
          .firstOrNull;
      if (movingToken != null && toP > fromP) {
        _animatingTokenId = tokenId;
        final startStep = fromP < 0 ? 0 : fromP + 1;
        for (int step = startStep; step <= toP; step++) {
          if (_disposed) return;
          movingToken.progress = step;
          SoundEffects.playHop(
            sound: soundEnabled,
            haptics: hapticsEnabled,
          );
          notifyListeners();
          await Future.delayed(const Duration(milliseconds: 80));
        }
        _animatingTokenId = null;
      }

      if (capturedIds.isNotEmpty && movingToken != null) {
        final impactPos = BoardGeometry.positionForProgress(
          color: movingToken.color,
          slotIndex: movingToken.slotIndex,
          progress: toP,
        );
        _triggerBurst(impactPos, movingToken.color, isHome: false);
        SoundEffects.playCapture(
          sound: soundEnabled,
          haptics: hapticsEnabled,
        );
      } else if (reachedHome && movingToken != null) {
        final homePos = BoardGeometry.positionForProgress(
          color: movingToken.color,
          slotIndex: movingToken.slotIndex,
          progress: 56,
        );
        _triggerBurst(homePos, movingToken.color, isHome: true);
        SoundEffects.playHome(
          sound: soundEnabled,
          haptics: hapticsEnabled,
        );
      }
    } else if (eventId != null) {
      _lastHandledEventId = eventId;
    }

    if (_disposed) return;
    _players = parsedPlayers;
    if (_currentPlayerIndex >= _players.length) {
      _currentPlayerIndex = 0;
    }

    // Parse legal moves
    final allTokensById = {
      for (final t in _players.expand((p) => p.tokens)) t.id: t,
    };
    final rawMoves = state['legalMoves'] as List<dynamic>? ?? [];
    _legalMoves = rawMoves
        .map((rm) {
          final mm = rm as Map<String, dynamic>;
          final token = allTokensById[mm['tokenId'] as String];
          if (token == null) return null;
          final captured = (mm['capturedTokenIds'] as List<dynamic>? ?? [])
              .map((id) => allTokensById[id as String])
              .whereType<LudoToken>()
              .toList();
          return MoveOption(
            token: token,
            fromProgress: (mm['fromProgress'] as num).toInt(),
            toProgress: (mm['toProgress'] as num).toInt(),
            capturedTokens: captured,
            willReachHome: mm['willReachHome'] as bool? ?? false,
            isLeavingYard: mm['isLeavingYard'] as bool? ?? false,
          );
        })
        .whereType<MoveOption>()
        .toList();

    notifyListeners();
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

  void _showEmote(PlayerColor color, String text) {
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

  PlayerColor _parseColor(String? value) {
    return PlayerColor.values.firstWhere(
      (c) => c.name == value,
      orElse: () => PlayerColor.red,
    );
  }

  @override
  Future<void> rollDice() async {
    if (_disposed || !canLocalPlayerAct || _phase != TurnPhase.waitingForRoll) {
      return;
    }
    _phase = TurnPhase.rolling;
    SoundEffects.playDiceRoll(
      sound: soundEnabled,
      haptics: hapticsEnabled,
    );
    notifyListeners();
    _send({'type': 'roll'});
  }

  @override
  Future<void> selectToken(LudoToken token) async {
    if (_disposed || !canLocalPlayerAct || _phase != TurnPhase.waitingForMove) {
      return;
    }
    if (!movableTokenIds.contains(token.id)) return;
    _send({'type': 'move', 'tokenId': token.id});
  }

  @override
  void sendEmote(PlayerColor color, String text) {
    if (_disposed) return;
    _send({'type': 'emote', 'text': text});
  }

  @override
  void startIfBotTurn() {
    // Handled authoritatively by server.
  }

  @override
  Future<String?> startOnlineMatchWithBots() async {
    try {
      final newState = await service.startMatch(
        roomCode: session.roomCode,
        seatToken: session.seatToken,
        fillBots: true,
      );
      await _applyServerState(newState, animateMove: false);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();
    _socketSub?.cancel();
    _channel?.sink.close();
    super.dispose();
  }
}
