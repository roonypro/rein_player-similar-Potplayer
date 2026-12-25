import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/settings/models/settings.dart';
import 'package:rein_player/utils/constants/rp_enums.dart';

void main() {
  test('playback preferences default to behavior-preserving values', () {
    final settings = Settings();

    expect(settings.playbackRepeatMode, PlaybackRepeatMode.off);
    expect(settings.shufflePlayback, isFalse);
    expect(settings.skipIntroSeconds, 0);
    expect(settings.skipOutroSeconds, 0);
    expect(settings.hideMouseCursorDuringPlayback, isFalse);
    expect(settings.seamlessPlayback, isFalse);
  });

  test('playback preferences survive settings serialization', () {
    final settings = Settings(
      playbackRepeatMode: PlaybackRepeatMode.playlist,
      shufflePlayback: true,
      skipIntroSeconds: 12,
      skipOutroSeconds: 30,
      hideMouseCursorDuringPlayback: true,
      seamlessPlayback: true,
    );

    final restored = Settings.fromJson(settings.toJson());

    expect(restored.playbackRepeatMode, PlaybackRepeatMode.playlist);
    expect(restored.shufflePlayback, isTrue);
    expect(restored.skipIntroSeconds, 12);
    expect(restored.skipOutroSeconds, 30);
    expect(restored.hideMouseCursorDuringPlayback, isTrue);
    expect(restored.seamlessPlayback, isTrue);
  });

  test('invalid saved repeat and skip values fall back safely', () {
    final restored = Settings.fromJson({
      'playbackRepeatModeKey': 'unknown',
      'skipIntroSecondsKey': -4,
      'skipOutroSecondsKey': 9000,
    });

    expect(restored.playbackRepeatMode, PlaybackRepeatMode.off);
    expect(restored.skipIntroSeconds, 0);
    expect(restored.skipOutroSeconds, 3600);
  });
}
