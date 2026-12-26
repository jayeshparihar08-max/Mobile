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

  Widget _buildTopBar() {
    return Wrap(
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
              label: 'Edit player profile, $_profileName, $_wins wins',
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
                      padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.36),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: const Color(0xFFFFD54F).withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AvatarBadge(
                            avatarIndex: _profileAvatar,
                            accentColor: PlayerColor.red.primary,
                            size: 34,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _profileName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                '$_wins Wins',
                                style: const TextStyle(
                                  color: Color(0xFFFFE082),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.36),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFD54F).withValues(alpha: 0.6),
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
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.36),
                side: BorderSide(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.55),
                ),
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
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.36),
                side: BorderSide(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.55),
                ),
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
    );
  }

  Widget _buildRoyalTitlePlaque() {
    return Column(
      children: [
        const CrownLogo(size: 100),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8B1A1A), Color(0xFF540D0D)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFD54F), width: 2.4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.48),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Semantics(
            header: true,
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFFFF8E1),
                  Color(0xFFFFD54F),
                  Color(0xFFFF8F00),
                ],
              ).createShader(bounds),
              child: const Text(
                'LUDO KING',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.0,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Color(0xFF3A0707),
                      offset: Offset(0, 3),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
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
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 28).clamp(0, 2000),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopBar(),
                          const SizedBox(height: 18),
                          _buildRoyalTitlePlaque(),
                          const SizedBox(height: 22),

                          // Tier 1: Hero Online Multiplayer Banner
                          _TactileGameButton(
                            semanticsLabel:
                                'ONLINE MULTIPLAYER, Play live with room codes or quick match',
                            gradient: const [
                              Color(0xFFC81E1E),
                              Color(0xFF881313),
                            ],
                            lipColor: const Color(0xFF4C0505),
                            borderColor: const Color(0xFFFFD54F),
                            onTap: _openOnlineLobby,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                const ModeEmblem(
                                  kind: ModeEmblemKind.online,
                                  size: 46,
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
                                          fontSize: 15.5,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Live rooms, 6-letter codes & quick match',
                                        style: TextStyle(
                                          color: Color(0xFFFFE4E6),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    color: Color(0xFFFFE082),
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Tier 2: Asymmetric Split Primary Modes (Vs Computer & Pass & Play)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _TactileGameButton(
                                  semanticsLabel:
                                      'VS COMPUTER, Battle smart AI bots',
                                  gradient: const [
                                    Color(0xFFB45309),
                                    Color(0xFF78350F),
                                  ],
                                  lipColor: const Color(0xFF451A03),
                                  borderColor: const Color(0xFFFFD54F),
                                  onTap: () => _openSetup(
                                    mode: GameMode.classic,
                                    vsComputer: true,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  child: const Column(
                                    children: [
                                      ModeEmblem(
                                        kind: ModeEmblemKind.vsComputer,
                                        size: 46,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'VS COMPUTER',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13.5,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Solo vs AI',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFFFEF3C7),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _TactileGameButton(
                                  semanticsLabel:
                                      'PASS & PLAY, 2-4 local players',
                                  gradient: const [
                                    Color(0xFF15803D),
                                    Color(0xFF14532D),
                                  ],
                                  lipColor: const Color(0xFF052E16),
                                  borderColor: const Color(0xFFFFD54F),
                                  onTap: () => _openSetup(
                                    mode: GameMode.classic,
                                    vsComputer: false,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  child: const Column(
                                    children: [
                                      ModeEmblem(
                                        kind: ModeEmblemKind.passAndPlay,
                                        size: 46,
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'PASS & PLAY',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13.5,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        '2-4 on one device',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Color(0xFFDCFCE7),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Tier 3: Quick Ludo Rush (wider) + Board Themes utility chip (narrower)
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                              Expanded(
                                flex: 6,
                                child: _TactileGameButton(
                                  semanticsLabel:
                                      'QUICK LUDO, Fast 2-token rush',
                                  gradient: const [
                                    Color(0xFF6D28D9),
                                    Color(0xFF4C1D95),
                                  ],
                                  lipColor: const Color(0xFF2E1065),
                                  borderColor: const Color(0xFFFFD54F),
                                  onTap: () => _openSetup(
                                    mode: GameMode.quick,
                                    vsComputer: true,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  child: const Row(
                                    children: [
                                      ModeEmblem(
                                        kind: ModeEmblemKind.quickRush,
                                        size: 38,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'QUICK LUDO',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 13.5,
                                                letterSpacing: 0.4,
                                              ),
                                            ),
                                            SizedBox(height: 1),
                                            Text(
                                              '2-token rush',
                                              style: TextStyle(
                                                color: Color(0xFFEDE9FE),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 4,
                                child: _TactileGameButton(
                                  semanticsLabel:
                                      'BOARD THEMES, ${_boardTheme.label}',
                                  gradient: const [
                                    Color(0xFF0369A1),
                                    Color(0xFF0C4A6E),
                                  ],
                                  lipColor: const Color(0xFF082F49),
                                  borderColor: const Color(0xFFFFD54F),
                                  onTap: _openSettings,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.palette_rounded,
                                        color: Color(0xFFFFE082),
                                        size: 20,
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'BOARD THEMES',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        _boardTheme.label,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFFE0F2FE),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                          const SizedBox(height: 20),

                          // Tier 4: Bottom Embossed Primary CTA
                          _TactileGameButton(
                            semanticsLabel: 'QUICK PLAY (4P VS BOTS)',
                            gradient: const [
                              Color(0xFFFFE082),
                              Color(0xFFFFB300),
                            ],
                            lipColor: const Color(0xFFB45309),
                            borderColor: const Color(0xFFFFF8E1),
                            onTap: _quickPlay4P,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.casino_rounded,
                                  color: Color(0xFF211600),
                                  size: 24,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'QUICK PLAY (4P VS BOTS)',
                                  style: TextStyle(
                                    color: Color(0xFF211600),
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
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

class _TactileGameButton extends StatelessWidget {
  const _TactileGameButton({
    required this.semanticsLabel,
    required this.gradient,
    required this.lipColor,
    required this.borderColor,
    required this.onTap,
    required this.padding,
    required this.child,
  });

  final String semanticsLabel;
  final List<Color> gradient;
  final Color lipColor;
  final Color borderColor;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: gradient,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor, width: 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: lipColor,
                      offset: const Offset(0, 4),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.42),
                      blurRadius: 10,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                padding: padding,
                child: ExcludeSemantics(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
