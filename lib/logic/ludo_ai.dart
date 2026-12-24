import 'dart:math';

import '../models/board_coordinates.dart';
import '../models/ludo_models.dart';

class LudoAI {
  const LudoAI._();

  static MoveOption chooseBestMove({
    required LudoPlayer player,
    required List<MoveOption> options,
    required List<LudoPlayer> allPlayers,
    required Random random,
  }) {
    if (options.length == 1) return options.first;

    MoveOption best = options.first;
    double bestScore = double.negativeInfinity;

    for (final option in options) {
      double score = 0;

      // 1. Reaching Home is top priority (also grants a bonus roll).
      if (option.willReachHome) {
        score += 1200;
      }

      // 2. Capturing an opponent token (grants bonus roll + sets opponent back).
      if (option.willCapture) {
        final maxVictimProgress = option.capturedTokens
            .map((t) => t.progress)
            .fold<int>(0, max);
        score += 950 + maxVictimProgress * 4.0;
      }

      // 3. Leaving yard on a 6.
      if (option.isLeavingYard) {
        final outCount = player.tokensOutCount;
        score += outCount == 0 ? 750 : (outCount == 1 ? 520 : 340);
      }

      // 4. Entering own safe home column.
      if (option.fromProgress <= 50 &&
          option.toProgress >= 51 &&
          option.toProgress < 56) {
        score += 560;
      }

      // 5. Landing on a safe square (Star or Start).
      if (option.toProgress >= 0 && option.toProgress <= 50) {
        final targetTrack =
            BoardGeometry.globalTrackIndex(player.color, option.toProgress);
        if (BoardGeometry.safeTrackIndices.contains(targetTrack)) {
          score += 360;
        }
      }

      // 6. Danger assessment: is the token currently threatened?
      final currentlyThreatened =
          _isSquareThreatened(player, option.fromProgress, allPlayers);
      final targetThreatened =
          _isSquareThreatened(player, option.toProgress, allPlayers);

      if (currentlyThreatened && !targetThreatened) {
        score += 320;
      } else if (!currentlyThreatened && targetThreatened) {
        score -= 220 + option.fromProgress * 2.0;
      }

      // 7. Leaving a safe square when another good move exists is slightly penalized.
      if (option.fromProgress >= 0 && option.fromProgress <= 50) {
        final currentTrack =
            BoardGeometry.globalTrackIndex(player.color, option.fromProgress);
        if (BoardGeometry.safeTrackIndices.contains(currentTrack) &&
            !option.willCapture &&
            !option.willReachHome) {
          score -= 110;
        }
      }

      // 8. Progress preference + slight jitter for natural play.
      score += option.toProgress * 2.2;
      score += random.nextDouble() * 18.0;

      if (score > bestScore) {
        bestScore = score;
        best = option;
      }
    }

    return best;
  }

  static bool _isSquareThreatened(
    LudoPlayer self,
    int progress,
    List<LudoPlayer> allPlayers,
  ) {
    if (progress < 0 || progress > 50) return false;
    final trackIndex = BoardGeometry.globalTrackIndex(self.color, progress);
    if (BoardGeometry.safeTrackIndices.contains(trackIndex)) return false;

    for (final other in allPlayers) {
      if (other.color == self.color || other.hasFinished) continue;
      for (final oppToken in other.tokens) {
        if (!oppToken.isOnMainTrack) continue;
        final oppTrack = oppToken.globalTrackIndex!;
        final distance = (trackIndex - oppTrack + 52) % 52;
        if (distance >= 1 && distance <= 6) {
          return true;
        }
      }
    }
    return false;
  }
}
