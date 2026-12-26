import 'package:material_ui/material_ui.dart';

import '../models/ludo_models.dart';
import 'crown_logo.dart';

class PlayerHudCard extends StatelessWidget {
  const PlayerHudCard({
    super.key,
    required this.player,
    required this.isActive,
    required this.tokensRequiredToWin,
    required this.alignRight,
    this.emoteText,
  });

  final LudoPlayer? player;
  final bool isActive;
  final int tokensRequiredToWin;
  final bool alignRight;
  final String? emoteText;

  @override
  Widget build(BuildContext context) {
    if (player == null) {
      return const SizedBox(height: 62);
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
                      Container(
                        margin: const EdgeInsets.only(right: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'BOT',
                          style: TextStyle(
                            color: Color(0xFFFFE082),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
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
                const SizedBox(height: 5),
                if (p.hasFinished)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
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
                      const SizedBox(width: 5),
                      Text(
                        '${p.tokensHomeCount}/$tokensRequiredToWin',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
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
    ];

    final cardContent = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          gradient: isActive
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    p.color.primary.withValues(alpha: 0.45),
                    p.color.dark.withValues(alpha: 0.55),
                  ],
                )
              : null,
          color: isActive ? null : Colors.black.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? const Color(0xFFFFD54F)
                : p.color.primary.withValues(alpha: 0.55),
            width: isActive ? 2.2 : 1.2,
          ),
          boxShadow: [
            if (isActive)
              BoxShadow(
                color: const Color(0xFFFFD54F).withValues(alpha: 0.24),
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
        if (isActive && !p.hasFinished)
          Positioned(
            top: -8,
            left: alignRight ? 10 : null,
            right: alignRight ? null : 10,
            child: ExcludeSemantics(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC107),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF3E2008), width: 1),
                ),
                child: const Text(
                  'TURN',
                  style: TextStyle(
                    color: Color(0xFF211600),
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ),
          ),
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
