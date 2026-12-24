import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';
import '../models/ludo_models.dart';
import '../widgets/crown_logo.dart';

class MatchSetupSheet extends StatefulWidget {
  const MatchSetupSheet({
    super.key,
    required this.initialMode,
    required this.vsComputerPreset,
    required this.boardTheme,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.autoMoveSingleOption,
    required this.playerProfileName,
    required this.playerProfileAvatar,
    required this.onStartMatch,
  });

  final GameMode initialMode;
  final bool vsComputerPreset;
  final BoardTheme boardTheme;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool autoMoveSingleOption;
  final String playerProfileName;
  final int playerProfileAvatar;
  final ValueChanged<GameConfig> onStartMatch;

  @override
  State<MatchSetupSheet> createState() => _MatchSetupSheetState();
}

class _MatchSetupSheetState extends State<MatchSetupSheet> {
  late GameMode _mode;
  int _playerCount = 4;
  late List<PlayerSetupConfig> _slots;

  static const List<PlayerColor> _fourPlayerOrder = [
    PlayerColor.red,
    PlayerColor.green,
    PlayerColor.yellow,
    PlayerColor.blue,
  ];

  static const List<PlayerColor> _twoPlayerOrder = [
    PlayerColor.red,
    PlayerColor.yellow,
  ];

  static const List<PlayerColor> _threePlayerOrder = [
    PlayerColor.red,
    PlayerColor.green,
    PlayerColor.yellow,
  ];

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _rebuildSlots();
  }

  List<PlayerColor> get _activeColors => switch (_playerCount) {
        2 => _twoPlayerOrder,
        3 => _threePlayerOrder,
        _ => _fourPlayerOrder,
      };

  void _rebuildSlots() {
    final colors = _activeColors;
    _slots = List.generate(colors.length, (index) {
      final color = colors[index];
      final isFirst = index == 0;
      final isBot = widget.vsComputerPreset && !isFirst;
      return PlayerSetupConfig(
        color: color,
        name: isFirst
            ? widget.playerProfileName
            : (isBot ? 'Bot ${color.label}' : 'Player ${index + 1}'),
        type: isBot ? PlayerType.computer : PlayerType.human,
        avatarIndex: isFirst ? widget.playerProfileAvatar : (index + 1) % 8,
      );
    });
  }

  void _updatePlayerCount(int count) {
    setState(() {
      _playerCount = count;
      _rebuildSlots();
    });
  }

  void _toggleSlotType(int index) {
    setState(() {
      final current = _slots[index];
      final nextType = current.type == PlayerType.human
          ? PlayerType.computer
          : PlayerType.human;
      final defaultName = nextType == PlayerType.computer
          ? 'Bot ${current.color.label}'
          : (index == 0 ? widget.playerProfileName : 'Player ${index + 1}');
      _slots[index] = current.copyWith(type: nextType, name: defaultName);
    });
  }

  Future<void> _editPlayerName(int index) async {
    final controller = TextEditingController(text: _slots[index].name);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF10225B),
        title: Text(
          '${_slots[index].color.label} Player Name',
          style: const TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          maxLength: 14,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Enter name',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFFFD54F)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFFFD54F), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFC107),
              foregroundColor: const Color(0xFF1E1B08),
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (updated != null && updated.isNotEmpty) {
      setState(() {
        _slots[index] = _slots[index].copyWith(name: updated);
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
                          child: Text(
                            widget.vsComputerPreset
                                ? 'Play Vs Computer'
                                : 'Pass & Play Match',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          'Customize players, bots, and rules',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close setup',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 16),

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
                          onTap: () => setState(() => _mode = m),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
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
              const SizedBox(height: 16),

              Semantics(
                header: true,
                child: const Text(
                  'Number of Players',
                  style: TextStyle(
                    color: Color(0xFFFFE082),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [2, 3, 4].map((count) {
                  final selected = _playerCount == count;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: count < 4 ? 8 : 0),
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: '$count Players',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _updatePlayerCount(count),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(vertical: 10),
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
              const SizedBox(height: 16),

              ...List.generate(_slots.length, (i) {
                final slot = _slots[i];
                final pillTextColor =
                    slot.type.isBot ? Colors.white : slot.color.onPrimaryText;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: slot.color.primary.withValues(alpha: 0.75),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      AvatarBadge(
                        avatarIndex: slot.avatarIndex,
                        accentColor: slot.color.primary,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Semantics(
                          button: true,
                          label:
                              'Edit ${slot.color.label} player name, currently ${slot.name}',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _editPlayerName(i),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: ExcludeSemantics(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            slot.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.edit,
                                          size: 14,
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${slot.color.label} Corner',
                                      style: TextStyle(
                                        color: slot.color.light,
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
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label:
                            'Toggle ${slot.color.label} player type, currently ${slot.type.isBot ? 'Bot' : 'Human'}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => _toggleSlotType(i),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 88,
                            ),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: slot.type.isBot
                                      ? const Color(0xFF334155)
                                      : slot.color.primary,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: Colors.white38),
                                ),
                                child: ExcludeSemantics(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        slot.type.isBot
                                            ? Icons.smart_toy_rounded
                                            : Icons.person_rounded,
                                        size: 15,
                                        color: pillTextColor,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        slot.type.isBot ? 'Bot' : 'Human',
                                        style: TextStyle(
                                          color: pillTextColor,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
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
                    ],
                  ),
                );
              }),

              const SizedBox(height: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFC107),
                  foregroundColor: const Color(0xFF231800),
                  minimumSize: const Size.fromHeight(52),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 6,
                ),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onStartMatch(
                    GameConfig(
                      mode: _mode,
                      players: _slots,
                      boardTheme: widget.boardTheme,
                      soundEnabled: widget.soundEnabled,
                      hapticsEnabled: widget.hapticsEnabled,
                      autoMoveSingleOption: widget.autoMoveSingleOption,
                    ),
                  );
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 26),
                label: const Text(
                  'PLAY LUDO',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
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
