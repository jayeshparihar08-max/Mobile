import 'package:material_ui/material_ui.dart';

import '../logic/online_ludo_controller.dart';
import '../logic/online_multiplayer_service.dart';
import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import '../widgets/crown_logo.dart';
import 'game_screen.dart';
import 'match_setup_sheet.dart';
import 'online_lobby_sheet.dart';
import 'rules_sheet.dart';
import 'settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnlineMultiplayerService _onlineService = OnlineMultiplayerService();

  BoardTheme _boardTheme = BoardTheme.royalClassic;
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  bool _autoMoveSingleOption = true;
  String _profileName = 'You';
  int _profileAvatar = 0;
  int _wins = 0;
  int _coins = 1500;

  void _openSetup({
    required GameMode mode,
    required bool vsComputer,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MatchSetupSheet(
        initialMode: mode,
        vsComputerPreset: vsComputer,
        boardTheme: _boardTheme,
        soundEnabled: _soundEnabled,
        hapticsEnabled: _hapticsEnabled,
        autoMoveSingleOption: _autoMoveSingleOption,
        playerProfileName: _profileName,
        playerProfileAvatar: _profileAvatar,
        onStartMatch: _launchMatch,
      ),
    );
  }

  void _openOnlineLobby() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OnlineLobbySheet(
        service: _onlineService,
        playerName: _profileName,
        playerAvatar: _profileAvatar,
        onJoinedSession: _launchOnlineMatch,
      ),
    );
  }

  Future<void> _launchOnlineMatch(OnlineRoomSession session) async {
    final onlineController = OnlineLudoController(
      session: session,
      service: _onlineService,
      boardTheme: _boardTheme,
      soundEnabled: _soundEnabled,
      hapticsEnabled: _hapticsEnabled,
    );
    final won = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: onlineController.config,
          controller: onlineController,
        ),
      ),
    );
    onlineController.dispose();
    if (won == true && mounted) {
      setState(() {
        _wins++;
        _coins += 250;
      });
    }
  }

  Future<void> _launchMatch(GameConfig config) async {
    final won = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GameScreen(config: config),
      ),
    );
    if (won == true && mounted) {
      setState(() {
        _wins++;
        _coins += 250;
      });
    }
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => SettingsSheet(
          boardTheme: _boardTheme,
          soundEnabled: _soundEnabled,
          hapticsEnabled: _hapticsEnabled,
          autoMoveSingleOption: _autoMoveSingleOption,
          onThemeChanged: (theme) {
            setState(() => _boardTheme = theme);
            setModalState(() {});
          },
          onSoundChanged: (v) {
            setState(() => _soundEnabled = v);
            setModalState(() {});
          },
          onHapticsChanged: (v) {
            setState(() => _hapticsEnabled = v);
            setModalState(() {});
          },
          onAutoMoveChanged: (v) {
            setState(() => _autoMoveSingleOption = v);
            setModalState(() {});
          },
        ),
      ),
    );
  }

  void _openRules() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RulesSheet(),
    );
  }

  Future<void> _editProfile() async {
    final controller = TextEditingController(text: _profileName);
    int selectedAvatar = _profileAvatar;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF10225B),
          title: const Text(
            'Player Profile',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  maxLength: 14,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Display Name',
                    labelStyle: const TextStyle(color: Color(0xFFFFD54F)),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFFFD54F)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide:
                          const BorderSide(color: Color(0xFFFFD54F), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(AvatarBadge.emojis.length, (i) {
                    final isSelected = selectedAvatar == i;
                    return Semantics(
                      button: true,
                      selected: isSelected,
                      label: '${AvatarBadge.labels[i]} avatar',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(26),
                        onTap: () => setDialogState(() => selectedAvatar = i),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFFFD54F)
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: AvatarBadge(
                              avatarIndex: i,
                              accentColor: const Color(0xFF1D4ED8),
                              size: 44,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFC107),
                foregroundColor: const Color(0xFF211600),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        final trimmed = controller.text.trim();
        if (trimmed.isNotEmpty) _profileName = trimmed;
        _profileAvatar = selectedAvatar;
      });
    }
    controller.dispose();
  }

  void _quickPlay4P() {
    _launchMatch(
      GameConfig(
        mode: GameMode.classic,
        boardTheme: _boardTheme,
        soundEnabled: _soundEnabled,
        hapticsEnabled: _hapticsEnabled,
        autoMoveSingleOption: _autoMoveSingleOption,
        players: [
          PlayerSetupConfig(
            color: PlayerColor.red,
            name: _profileName,
            type: PlayerType.human,
            avatarIndex: _profileAvatar,
          ),
          const PlayerSetupConfig(
            color: PlayerColor.green,
            name: 'Bot Green',
            type: PlayerType.computer,
            avatarIndex: 1,
          ),
          const PlayerSetupConfig(
            color: PlayerColor.yellow,
            name: 'Bot Yellow',
            type: PlayerType.computer,
            avatarIndex: 2,
          ),
          const PlayerSetupConfig(
            color: PlayerColor.blue,
            name: 'Bot Blue',
            type: PlayerType.computer,
            avatarIndex: 4,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StarfieldBackdrop(
        colors: _boardTheme.backgroundGradient,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 24).clamp(0, 2000),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Top Profile + Coins + Actions Bar
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Semantics(
                                    button: true,
                                    label:
                                        'Edit player profile, $_profileName, $_wins wins',
                                    child: MergeSemantics(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(28),
                                        onTap: _editProfile,
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 48,
                                            minWidth: 48,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.fromLTRB(
                                              6,
                                              5,
                                              14,
                                              5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.36),
                                              borderRadius:
                                                  BorderRadius.circular(28),
                                              border: Border.all(
                                                color: const Color(0xFFFFD54F)
                                                    .withValues(alpha: 0.7),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AvatarBadge(
                                                  avatarIndex: _profileAvatar,
                                                  accentColor:
                                                      PlayerColor.red.primary,
                                                  size: 34,
                                                ),
                                                const SizedBox(width: 8),
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      _profileName,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 13.5,
                                                      ),
                                                    ),
                                                    Text(
                                                      '$_wins Wins',
                                                      style: const TextStyle(
                                                        color:
                                                            Color(0xFFFFE082),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Semantics(
                                    label: '$_coins Royal Coins',
                                    child: ExcludeSemantics(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black
                                              .withValues(alpha: 0.36),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: const Color(0xFFFFD54F)
                                                .withValues(alpha: 0.6),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.monetization_on_rounded,
                                              color: Color(0xFFFFD54F),
                                              size: 18,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              '$_coins',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton.filled(
                                    tooltip: 'How to Play',
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          Colors.black.withValues(alpha: 0.36),
                                    ),
                                    onPressed: _openRules,
                                    icon: const Icon(
                                      Icons.help_outline_rounded,
                                      color: Color(0xFFFFE082),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton.filled(
                                    tooltip: 'Settings',
                                    constraints: const BoxConstraints(
                                      minWidth: 48,
                                      minHeight: 48,
                                    ),
                                    style: IconButton.styleFrom(
                                      backgroundColor:
                                          Colors.black.withValues(alpha: 0.36),
                                    ),
                                    onPressed: _openSettings,
                                    icon: const Icon(
                                      Icons.settings_rounded,
                                      color: Color(0xFFFFE082),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // Hero Crown + Ludo King Emblem
                          Column(
                            children: [
                              const CrownLogo(size: 92),
                              const SizedBox(height: 6),
                              Semantics(
                                header: true,
                                child: ShaderMask(
                                  shaderCallback: (bounds) =>
                                      const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFFFFF59D),
                                      Color(0xFFFFC107),
                                      Color(0xFFFF8F00),
                                    ],
                                  ).createShader(bounds),
                                  child: const Text(
                                    'LUDO KING',
                                    style: TextStyle(
                                      fontSize: 38,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2.5,
                                      color: Colors.white,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black54,
                                          offset: Offset(0, 4),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.32),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFFFD54F)
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  'ROYAL BOARD EDITION • ${_boardTheme.label.toUpperCase()}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFFFE082),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Featured Online Multiplayer Card
                          Semantics(
                            button: true,
                            label:
                                'ONLINE MULTIPLAYER, Play live with room codes or quick match',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: _openOnlineLobby,
                                child: Ink(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFB91C1C),
                                        Color(0xFF7F1D1D),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(0xFFFFD54F),
                                      width: 2.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.38),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  child: ExcludeSemantics(
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.25),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.public_rounded,
                                            color: Color(0xFFFFE082),
                                            size: 28,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        const Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'ONLINE MULTIPLAYER',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 15,
                                                  letterSpacing: 0.7,
                                                ),
                                              ),
                                              SizedBox(height: 2),
                                              Text(
                                                'Live rooms, 6-letter codes & quick match',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          color: Color(0xFFFFE082),
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Mode Cards 2x2 Responsive Grid
                          Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _ModeCard(
                                      title: 'VS COMPUTER',
                                      subtitle: 'Battle smart AI bots',
                                      icon: Icons.smart_toy_rounded,
                                      gradient: const [
                                        Color(0xFFB45309),
                                        Color(0xFF92400E),
                                      ],
                                      borderColor: const Color(0xFFFDE68A),
                                      onTap: () => _openSetup(
                                        mode: GameMode.classic,
                                        vsComputer: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _ModeCard(
                                      title: 'PASS & PLAY',
                                      subtitle: '2-4 local players',
                                      icon: Icons.groups_rounded,
                                      gradient: const [
                                        Color(0xFF15803D),
                                        Color(0xFF14532D),
                                      ],
                                      borderColor: const Color(0xFF86EFAC),
                                      onTap: () => _openSetup(
                                        mode: GameMode.classic,
                                        vsComputer: false,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _ModeCard(
                                      title: 'QUICK LUDO',
                                      subtitle: 'Fast 2-token rush',
                                      icon: Icons.bolt_rounded,
                                      gradient: const [
                                        Color(0xFF6D28D9),
                                        Color(0xFF4C1D95),
                                      ],
                                      borderColor: const Color(0xFFC4B5FD),
                                      onTap: () => _openSetup(
                                        mode: GameMode.quick,
                                        vsComputer: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _ModeCard(
                                      title: 'BOARD THEMES',
                                      subtitle: _boardTheme.label,
                                      icon: Icons.palette_rounded,
                                      gradient: const [
                                        Color(0xFF0369A1),
                                        Color(0xFF075985),
                                      ],
                                      borderColor: const Color(0xFF7DD3FC),
                                      onTap: _openSettings,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Instant Quick Start Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC107),
                                foregroundColor: const Color(0xFF211600),
                                minimumSize: const Size.fromHeight(52),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                elevation: 8,
                              ),
                              onPressed: _quickPlay4P,
                              icon: const Icon(Icons.casino_rounded, size: 24),
                              label: const Text(
                                'QUICK PLAY (4P VS BOTS)',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.borderColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title, $subtitle',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 118),
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: gradient,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: ExcludeSemantics(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: Colors.white, size: 26),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
