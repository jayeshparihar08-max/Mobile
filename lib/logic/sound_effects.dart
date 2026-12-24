import 'package:flutter/services.dart';

class SoundEffects {
  SoundEffects._();

  static void playDiceRoll({required bool sound, required bool haptics}) {
    if (haptics) {
      HapticFeedback.mediumImpact();
    }
    if (sound) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  static void playHop({required bool sound, required bool haptics}) {
    if (haptics) {
      HapticFeedback.selectionClick();
    }
    if (sound) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  static void playCapture({required bool sound, required bool haptics}) {
    if (haptics) {
      HapticFeedback.heavyImpact();
    }
    if (sound) {
      SystemSound.play(SystemSoundType.alert);
    }
  }

  static void playHome({required bool sound, required bool haptics}) {
    if (haptics) {
      HapticFeedback.heavyImpact();
    }
    if (sound) {
      SystemSound.play(SystemSoundType.click);
    }
  }
}
