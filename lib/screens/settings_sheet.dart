import 'package:material_ui/material_ui.dart';

import '../models/ludo_enums.dart';

class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.boardTheme,
    required this.soundEnabled,
    required this.hapticsEnabled,
    required this.autoMoveSingleOption,
    required this.onThemeChanged,
    required this.onSoundChanged,
    required this.onHapticsChanged,
    required this.onAutoMoveChanged,
  });

  final BoardTheme boardTheme;
  final bool soundEnabled;
  final bool hapticsEnabled;
  final bool autoMoveSingleOption;
  final ValueChanged<BoardTheme> onThemeChanged;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onHapticsChanged;
  final ValueChanged<bool> onAutoMoveChanged;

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
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                  const Icon(
                    Icons.tune_rounded,
                    color: Color(0xFFFFD54F),
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: const Text(
                        'Game Settings',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close settings',
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: const Text(
                  'Board Theme',
                  style: TextStyle(
                    color: Color(0xFFFFE082),
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: BoardTheme.values.map((theme) {
                  final selected = theme == boardTheme;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: theme != BoardTheme.values.last ? 8 : 0,
                      ),
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: '${theme.label} board theme',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onThemeChanged(theme),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 62),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: theme.backgroundGradient,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFFFD54F)
                                      : Colors.white24,
                                  width: selected ? 2.5 : 1,
                                ),
                              ),
                              child: ExcludeSemantics(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.grid_view_rounded,
                                      color: theme.boardFrameColor,
                                      size: 20,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      theme.label,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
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
              const SizedBox(height: 14),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: const Color(0xFFFFC107),
                title: const Text(
                  'Sound Effects',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Play tactile clicks on dice rolls and token hops',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                value: soundEnabled,
                onChanged: onSoundChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: const Color(0xFFFFC107),
                title: const Text(
                  'Haptic Vibration',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Vibrate on dice roll, captures, and home arrival',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                value: hapticsEnabled,
                onChanged: onHapticsChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: const Color(0xFFFFC107),
                title: const Text(
                  'Auto-Move Single Choice',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Automatically move when only one token option is valid',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
                value: autoMoveSingleOption,
                onChanged: onAutoMoveChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
