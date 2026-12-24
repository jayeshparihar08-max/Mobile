import 'package:material_ui/material_ui.dart';

import '../models/ludo_models.dart';
import 'crown_logo.dart';
import 'ludo_dice.dart';

class PlayerHudCard extends StatelessWidget {
  const PlayerHudCard({
    super.key,
    required this.player,
    required this.isActive,
    required this.isRolling,
    required this.canRoll,
    required this.diceValue,
    required this.tokensRequiredToWin,
    required this.alignRight,
    required this.onRollDice,
    this.emoteText,
  });

  final LudoPlayer? player;
  final bool isActive;
  final bool isRolling;
  final bool canRoll;
  final int diceValue;
  final int tokensRequiredToWin;
  final bool alignRight;
  final VoidCallback onRollDice;
  final String? emoteText;

  @override
  Widget build(BuildContext context) {
    if (player == null) {
      return const SizedBox(height: 64);
    }

    final p = player!;
    final statusText = p.hasFinished
        ? 'Rank #${p.finishRank}'
        : '${p.tokensHomeCount} of $tokensRequiredToWin home';

    final rowChildren = <Widget>[
      AvatarBadge(
        avatarIndex: p.avatarIndex,
        accentColor: p.color.primary,
        size: 36,
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Semantics(
          container: true,
          label:
              '${p.name} (${p.color.label}${p.type.isBot ? ', Bot' : ''}), $statusText${isActive ? ', active turn' : ''}',
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment:
                  alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (p.type.isBot)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(
                          Icons.smart_toy_rounded,
                          size: 13,
                          color: Color(0xFFFFE082),
                        ),
                      ),
                    Flexible(
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (p.hasFinished)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFC107),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Rank #${p.finishRank}',
                      style: const TextStyle(
                        color: Color(0xFF211600),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...List.generate(tokensRequiredToWin, (i) {
                        final done = i < p.tokensHomeCount;
                        return Container(
                          width: 9,
                          height: 9,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done
                                ? const Color(0xFFFFD54F)
                                : Colors.white.withValues(alpha: 0.22),
                            border: Border.all(
                              color: done ? Colors.white : p.color.light,
                              width: 1,
                            ),
                          ),
                        );
                      }),
                      const SizedBox(width: 4),
                      Text(
                        '${p.tokensHomeCount}/$tokensRequiredToWin',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
      if (isActive && !p.hasFinished) ...[
        const SizedBox(width: 6),
        LudoDice(
          value: diceValue,
          isRolling: isRolling,
          canRoll: canRoll,
          accentColor: p.color.primary,
          onTap: onRollDice,
          size: 48,
        ),
      ],
    ];

    final cardContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? p.color.primary.withValues(alpha: 0.34)
              : Colors.black.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? const Color(0xFFFFD54F)
                : p.color.primary.withValues(alpha: 0.65),
            width: isActive ? 2.4 : 1.2,
          ),
          boxShadow: [
            if (isActive)
              BoxShadow(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.28),
                blurRadius: 10,
              ),
          ],
        ),
        child: Row(
          children: alignRight ? rowChildren.reversed.toList() : rowChildren,
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        cardContent,
        if (emoteText != null)
          Positioned(
            top: -26,
            left: alignRight ? null : 10,
            right: alignRight ? 10 : null,
            child: Semantics(
              container: true,
              liveRegion: true,
              label: '${p.name} says $emoteText',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Text(
                    emoteText!,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontWeight: FontWeight.w800,
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
