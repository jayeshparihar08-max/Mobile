import 'package:material_ui/material_ui.dart';

import '../logic/online_multiplayer_service.dart';
import '../models/ludo_enums.dart';
import '../widgets/crown_logo.dart';

class OnlineLobbySheet extends StatefulWidget {
  const OnlineLobbySheet({
    super.key,
    required this.service,
    required this.playerName,
    required this.playerAvatar,
    required this.onJoinedSession,
  });

  final OnlineMultiplayerService service;
  final String playerName;
  final int playerAvatar;
  final ValueChanged<OnlineRoomSession> onJoinedSession;

  @override
  State<OnlineLobbySheet> createState() => _OnlineLobbySheetState();
}

class _OnlineLobbySheetState extends State<OnlineLobbySheet> {
  final TextEditingController _codeController = TextEditingController();
  GameMode _mode = GameMode.classic;
  int _maxPlayers = 4;
  bool _isPublicRoom = false;
  bool _busy = false;
  String? _error;
  List<PublicRoomSummary> _publicRooms = const [];
  bool _loadingRooms = true;

  @override
  void initState() {
    super.initState();
    _refreshPublicRooms();
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _refreshPublicRooms() async {
    setState(() => _loadingRooms = true);
    try {
      final rooms = await widget.service.fetchPublicRooms();
      if (!mounted) return;
      setState(() {
        _publicRooms = rooms;
        _loadingRooms = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRooms = false);
    }
  }

  Future<void> _runAction(Future<OnlineRoomSession> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await action();
      if (!mounted) return;
      Navigator.pop(context);
      widget.onJoinedSession(session);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12276A), Color(0xFF0A1642)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0xFFFFD54F), width: 2.5)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white30,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const CrownLogo(size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: const Text(
                            'Online Multiplayer',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'Play live with friends or quick match',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close online lobby',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF991B1B).withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFF8A8A)),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Mode Selector
              Row(
                children: GameMode.values.map((m) {
                  final selected = _mode == m;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: m == GameMode.classic ? 6 : 0,
                        left: m == GameMode.quick ? 6 : 0,
                      ),
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: '${m.title} mode, ${m.subtitle}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _busy ? null : () => setState(() => _mode = m),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 54),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFFFC107)
                                        .withValues(alpha: 0.22)
                                    : Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFFFD54F)
                                      : Colors.white24,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: ExcludeSemantics(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.title,
                                      style: TextStyle(
                                        color: selected
                                            ? const Color(0xFFFFE082)
                                            : Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      m.subtitle,
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.78),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Player count
              Row(
                children: [2, 3, 4].map((count) {
                  final selected = _maxPlayers == count;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: count < 4 ? 8 : 0),
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: '$count Players',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _busy
                              ? null
                              : () => setState(() => _maxPlayers = count),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: selected
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFFFFE082),
                                          Color(0xFFFFB300),
                                        ],
                                      )
                                    : null,
                                color: selected
                                    ? null
                                    : Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFFFF8E1)
                                      : Colors.white24,
                                ),
                              ),
                              child: ExcludeSemantics(
                                child: Text(
                                  '$count Players',
                                  style: TextStyle(
                                    color: selected
                                        ? const Color(0xFF211600)
                                        : Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Quick Match + Create Room buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFC107),
                        foregroundColor: const Color(0xFF211600),
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _runAction(
                                () => widget.service.quickMatch(
                                  playerName: widget.playerName,
                                  avatarIndex: widget.playerAvatar,
                                  mode: _mode,
                                  maxPlayers: _maxPlayers,
                                ),
                              ),
                      icon: const Icon(Icons.flash_on_rounded),
                      label: const Text(
                        'QUICK MATCH',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF15803D),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: _busy
                          ? null
                          : () => _runAction(
                                () => widget.service.createRoom(
                                  playerName: widget.playerName,
                                  avatarIndex: widget.playerAvatar,
                                  mode: _mode,
                                  maxPlayers: _maxPlayers,
                                  isPublic: _isPublicRoom,
                                ),
                              ),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text(
                        'CREATE ROOM',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: const Color(0xFFFFC107),
                title: const Text(
                  'List Created Room Publicly',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Off = private invite-only room code',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11.5,
                  ),
                ),
                value: _isPublicRoom,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _isPublicRoom = v),
              ),

              const Divider(color: Colors.white24),
              const SizedBox(height: 8),

              // Join with 6-character Room Code
              Semantics(
                header: true,
                child: const Text(
                  'Join with Room Code',
                  style: TextStyle(
                    color: Color(0xFFFFE082),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 8,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'e.g. X7K9P2',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          letterSpacing: 1.0,
                        ),
                        filled: true,
                        fillColor: Colors.black.withValues(alpha: 0.28),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Colors.white30),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFFFD54F),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(88, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _busy
                        ? null
                        : () {
                            final code = _codeController.text.trim();
                            if (code.length < 4) {
                              setState(() {
                                _error = 'Enter a valid room code.';
                              });
                              return;
                            }
                            _runAction(
                              () => widget.service.joinRoom(
                                roomCode: code,
                                playerName: widget.playerName,
                                avatarIndex: widget.playerAvatar,
                              ),
                            );
                          },
                    child: const Text(
                      'JOIN',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Open Public Rooms',
                      style: TextStyle(
                        color: Color(0xFFFFE082),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh public rooms',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: _loadingRooms ? null : _refreshPublicRooms,
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: Color(0xFFFFE082),
                    ),
                  ),
                ],
              ),
              if (_loadingRooms)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFC107)),
                  ),
                )
              else if (_publicRooms.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No open public rooms right now — tap Quick Match or Create Room!',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12.5,
                    ),
                  ),
                )
              else
                ..._publicRooms.map(
                  (r) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.hostName} • ${r.mode.title}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                'Code: ${r.roomCode} • ${r.playerCount}/${r.maxPlayers} players',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC107),
                            foregroundColor: const Color(0xFF211600),
                            minimumSize: const Size(72, 44),
                          ),
                          onPressed: _busy
                              ? null
                              : () => _runAction(
                                    () => widget.service.joinRoom(
                                      roomCode: r.roomCode,
                                      playerName: widget.playerName,
                                      avatarIndex: widget.playerAvatar,
                                    ),
                                  ),
                          child: const Text(
                            'Join',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
