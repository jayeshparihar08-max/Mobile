import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logic/ludo_engine.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import '../screens/rules_sheet.dart';
import '../widgets/crown_logo.dart';
import '../widgets/ludo_board.dart';
import '../widgets/ludo_dice.dart';
import '../widgets/player_hud_card.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.config,
    this.controller,
  });

  final GameConfig config;
  final LudoMatchController? controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late LudoMatchController _controller;
  late bool _ownsController;
  bool _shownVictory = false;
  bool _startingOnlineMatch = false;

  static const List<String> _quickEmotes = [
    'Nice move! 👏',
    'Oops! 😅',
    'Need a 6! 🎲',
    'Watch out! 🔥',
    'Good game! 👑',
  ];

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? LudoGameController(config: widget.config);
    _controller.addListener(_onGameChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.startIfBotTurn();
    });
  }

  void _onGameChanged() {
    if (!mounted) return;
    if (_controller.isGameOver && !_shownVictory) {
      _shownVictory = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showVictoryDialog();
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onGameChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  LudoPlayer? _playerForColor(PlayerColor color) {
    return _controller.players.where((p) => p.color == color).firstOrNull;
  }

  Future<bool> _confirmExit() async {
    if (_controller.isGameOver) return true;
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF10225B),
        title: const Text(
          'Leave Match?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        content: Text(
          _controller.isOnlineMatch
              ? 'You will disconnect from room ${_controller.roomCode ?? ''}.'
              : 'Your current Ludo match progress will be lost.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD9231F),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return exit ?? false;
  }

  void _restartOfflineMatch() {
    _controller.removeListener(_onGameChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    setState(() {
      _shownVictory = false;
      _ownsController = true;
      _controller = LudoGameController(config: widget.config);
      _controller.addListener(_onGameChanged);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.startIfBotTurn();
    });
  }

  void _showVictoryDialog() {
    final ranked = _controller.rankedPlayers;
    final winner = ranked.first;
    final humanWon = _controller.isOnlineMatch
        ? winner.color == _controller.localPlayerColor
        : !winner.type.isBot;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF10225B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD54F), width: 2.5),
        ),
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CrownLogo(size: 68),
              const SizedBox(height: 10),
              Semantics(
                header: true,
                child: Text(
                  '${winner.name} Wins!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                humanWon
                    ? '+250 Royal Coins earned!'
                    : 'Better luck next match!',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(ranked.length, (i) {
                final p = ranked[i];
                final medal = switch (i) {
                  0 => '🥇',
                  1 => '🥈',
                  2 => '🥉',
                  _ => '#4',
                };
                return Semantics(
                  container: true,
                  label:
                      'Rank ${i + 1}: ${p.name}, ${p.capturesCount} captures, ${p.sixesRolled} sixes',
                  child: ExcludeSemantics(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white
                            .withValues(alpha: i == 0 ? 0.14 : 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: i == 0
                              ? const Color(0xFFFFD54F)
                              : p.color.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text(
                              medal,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          AvatarBadge(
                            avatarIndex: p.avatarIndex,
                            accentColor: p.color.primary,
                            size: 32,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  'Captures: ${p.capturesCount} • Sixes: ${p.sixesRolled}',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.75),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        minimumSize: const Size.fromHeight(48),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pop(context, humanWon);
                      },
                      child: const Text('Lobby'),
                    ),
                  ),
                  if (!_controller.isOnlineMatch) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC107),
                          foregroundColor: const Color(0xFF211600),
                          minimumSize: const Size.fromHeight(48),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _restartOfflineMatch();
                        },
                        child: const Text(
                          'Play Again',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openEmoteMenu() {
    final senderColor = _controller.localPlayerColor ??
        (_controller.currentPlayer.type.isBot
            ? _controller.players
                .firstWhere(
                  (p) => !p.type.isBot,
                  orElse: () => _controller.players.first,
                )
                .color
            : _controller.currentPlayer.color);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF10225B),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          border: Border(top: BorderSide(color: Color(0xFFFFD54F), width: 2)),
        ),
        padding: const EdgeInsets.all(16),
        child: SafeArea(
          top: false,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickEmotes.map((text) {
              return ActionChip(
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                side: const BorderSide(color: Color(0xFFFFD54F)),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                label: Text(
                  text,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _controller.sendEmote(senderColor, text);
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _copyRoomCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Room code $code copied! Share it with friends.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildWaitingRoomCard() {
    final code = _controller.roomCode ?? '';
    final players = _controller.players;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF132A73), Color(0xFF0A1642)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFD54F), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CrownLogo(size: 56),
            const SizedBox(height: 8),
            Semantics(
              header: true,
              child: const Text(
                'Waiting for Players',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Share this room code with friends to join',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _copyRoomCode(code),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFFD54F), width: 2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      code,
                      style: const TextStyle(
                        color: Color(0xFFFFE082),
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.copy_rounded,
                      color: Color(0xFFFFE082),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...players.map(
              (p) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: p.color.primary.withValues(alpha: 0.75),
                  ),
                ),
                child: Row(
                  children: [
                    AvatarBadge(
                      avatarIndex: p.avatarIndex,
                      accentColor: p.color.primary,
                      size: 34,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.color.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        p.color.label,
                        style: TextStyle(
                          color: p.color.onPrimaryText,
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_controller.isHost)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC107),
                    foregroundColor: const Color(0xFF211600),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _startingOnlineMatch
                      ? null
                      : () async {
                          setState(() => _startingOnlineMatch = true);
                          final err =
                              await _controller.startOnlineMatchWithBots();
                          if (mounted) {
                            setState(() => _startingOnlineMatch = false);
                            if (err != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(err)),
                              );
                            }
                          }
                        },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    _startingOnlineMatch
                        ? 'STARTING...'
                        : 'START NOW (FILL WITH BOTS)',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              )
            else
              Text(
                'Waiting for host to start or more players to join...',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 12.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomDiceDock({
    required LudoPlayer activePlayer,
    required bool canHumanRoll,
    required bool isRolling,
  }) {
    final hintText = switch (_controller.phase) {
      TurnPhase.rolling => 'Rolling...',
      TurnPhase.waitingForMove =>
        _controller.canLocalPlayerAct ? 'Pick a glowing pawn' : 'Moving...',
      TurnPhase.animatingMove => 'Hopping...',
      TurnPhase.gameOver => 'Match complete!',
      TurnPhase.waitingForRoll =>
        canHumanRoll ? 'Tap dice to roll' : 'Bot rolling...',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.34),
            Colors.black.withValues(alpha: 0.56),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: canHumanRoll
              ? const Color(0xFFFFD54F)
              : activePlayer.color.primary.withValues(alpha: 0.65),
          width: canHumanRoll ? 2.0 : 1.3,
        ),
      ),
      child: Row(
        children: [
          // Left: Active Turn Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: activePlayer.color.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        activePlayer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  hintText,
                  style: TextStyle(
                    color: canHumanRoll
                        ? const Color(0xFFFFE082)
                        : Colors.white.withValues(alpha: 0.78),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Center: Dedicated Tactile Dice Tray
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5C3414), Color(0xFF3A1F0A)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.8),
                width: 1.5,
              ),
            ),
            child: LudoDice(
              value: _controller.diceValue,
              isRolling: isRolling,
              canRoll: canHumanRoll,
              accentColor: activePlayer.color.primary,
              onTap: _controller.rollDice,
              size: 54,
            ),
          ),

          // Right: Match Meta / Emote Shortcut
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _controller.isOnlineMatch
                      ? 'ROOM ${_controller.roomCode ?? ''}'
                      : _controller.config.mode.title.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _controller.isOnlineMatch
                      ? 'You: ${_controller.localPlayerColor?.label ?? ''}'
                      : '${_controller.players.length} Players',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await _confirmExit();
        if (shouldExit && context.mounted) {
          Navigator.of(context).pop(false);
        }
      },
      child: Scaffold(
        body: StarfieldBackdrop(
          colors: widget.config.boardTheme.backgroundGradient,
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final activePlayer = _controller.currentPlayer;
                final canHumanRoll = _controller.canLocalPlayerAct &&
                    _controller.phase == TurnPhase.waitingForRoll;
                final isRolling = _controller.phase == TurnPhase.rolling;
                final green = _playerForColor(PlayerColor.green);
                final yellow = _playerForColor(PlayerColor.yellow);
                final red = _playerForColor(PlayerColor.red);
                final blue = _playerForColor(PlayerColor.blue);
                final emote = _controller.activeEmote;

                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Column(
                        children: [
                          // Top App Bar
                          FocusTraversalGroup(
                            child: Row(
                              children: [
                                IconButton.filled(
                                  tooltip: 'Back to lobby',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.36),
                                    side: BorderSide(
                                      color: const Color(0xFFFFD54F)
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: () async {
                                    if (await _confirmExit() &&
                                        context.mounted) {
                                      Navigator.of(context).pop(false);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.arrow_back_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Semantics(
                                    container: true,
                                    liveRegion: true,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.black.withValues(alpha: 0.36),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: activePlayer.color.primary
                                              .withValues(alpha: 0.75),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          ExcludeSemantics(
                                            child: Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: _controller.isOnlineMatch &&
                                                        !_controller
                                                            .isSocketConnected
                                                    ? Colors.orangeAccent
                                                    : activePlayer.color.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _controller.statusBanner,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  tooltip: 'Quick Emotes',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.36),
                                    side: BorderSide(
                                      color: const Color(0xFFFFD54F)
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: _openEmoteMenu,
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: Color(0xFFFFE082),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton.filled(
                                  tooltip: 'Rules',
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Colors.black.withValues(alpha: 0.36),
                                    side: BorderSide(
                                      color: const Color(0xFFFFD54F)
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: () {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (_) => const RulesSheet(),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.help_outline_rounded,
                                    color: Color(0xFFFFE082),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const Spacer(),

                          if (_controller.isRoomWaiting)
                            Flexible(
                              flex: 12,
                              child: _buildWaitingRoomCard(),
                            )
                          else ...[
                            // Top Corner HUDs (Green TL & Yellow TR)
                            FocusTraversalGroup(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: PlayerHudCard(
                                      player: green,
                                      isActive: green != null &&
                                          activePlayer.color ==
                                              PlayerColor.green,
                                      tokensRequiredToWin: _controller
                                          .config.mode.tokensRequiredToWin,
                                      alignRight: false,
                                      emoteText:
                                          emote?.color == PlayerColor.green
                                              ? emote!.text
                                              : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: PlayerHudCard(
                                      player: yellow,
                                      isActive: yellow != null &&
                                          activePlayer.color ==
                                              PlayerColor.yellow,
                                      tokensRequiredToWin: _controller
                                          .config.mode.tokensRequiredToWin,
                                      alignRight: true,
                                      emoteText:
                                          emote?.color == PlayerColor.yellow
                                              ? emote!.text
                                              : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Central 15x15 Ludo Board
                            Flexible(
                              flex: 12,
                              child: FocusTraversalGroup(
                                child: LudoBoard(
                                  controller: _controller,
                                  theme: widget.config.boardTheme,
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Bottom Corner HUDs (Red BL & Blue BR)
                            FocusTraversalGroup(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: PlayerHudCard(
                                      player: red,
                                      isActive: red != null &&
                                          activePlayer.color == PlayerColor.red,
                                      tokensRequiredToWin: _controller
                                          .config.mode.tokensRequiredToWin,
                                      alignRight: false,
                                      emoteText: emote?.color == PlayerColor.red
                                          ? emote!.text
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: PlayerHudCard(
                                      player: blue,
                                      isActive: blue != null &&
                                          activePlayer.color ==
                                              PlayerColor.blue,
                                      tokensRequiredToWin: _controller
                                          .config.mode.tokensRequiredToWin,
                                      alignRight: true,
                                      emoteText:
                                          emote?.color == PlayerColor.blue
                                              ? emote!.text
                                              : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const Spacer(),

                          if (!_controller.isRoomWaiting)
                            FocusTraversalGroup(
                              child: _buildBottomDiceDock(
                                activePlayer: activePlayer,
                                canHumanRoll: canHumanRoll,
                                isRolling: isRolling,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
