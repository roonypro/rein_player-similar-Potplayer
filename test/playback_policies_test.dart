import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/playback/controller/playback_repeat_policy.dart';
import 'package:rein_player/features/playback/controller/playback_skip_policy.dart';
import 'package:rein_player/features/playback/controller/playback_shuffle_queue.dart';
import 'package:rein_player/utils/constants/rp_enums.dart';

void main() {
  group('nextPlaybackIndex', () {
    test('advances normally when repeat is disabled', () {
      expect(
        nextPlaybackIndex(
          repeatMode: PlaybackRepeatMode.off,
          currentIndex: 0,
          itemCount: 3,
        ),
        1,
      );
    });

    test('wraps to the first playlist item when playlist repeat is enabled',
        () {
      expect(
        nextPlaybackIndex(
          repeatMode: PlaybackRepeatMode.playlist,
          currentIndex: 2,
          itemCount: 3,
        ),
        0,
      );
    });

    test('keeps the current item in current-item repeat mode', () {
      expect(
        nextPlaybackIndex(
          repeatMode: PlaybackRepeatMode.currentItem,
          currentIndex: 1,
          itemCount: 3,
        ),
        1,
      );
    });

    test('does not invent a playlist item for empty or invalid indices', () {
      expect(
        nextPlaybackIndex(
          repeatMode: PlaybackRepeatMode.playlist,
          currentIndex: 0,
          itemCount: 0,
        ),
        isNull,
      );
      expect(
        nextPlaybackIndex(
          repeatMode: PlaybackRepeatMode.off,
          currentIndex: 3,
          itemCount: 3,
        ),
        isNull,
      );
    });
  });

  group('shouldSkipOutro', () {
    test('starts skipping at the configured tail threshold', () {
      expect(
        shouldSkipOutro(
          position: const Duration(seconds: 90),
          duration: const Duration(seconds: 100),
          skipSeconds: 10,
        ),
        isTrue,
      );
    });

    test('does not skip before the threshold or when disabled', () {
      expect(
        shouldSkipOutro(
          position: const Duration(seconds: 89),
          duration: const Duration(seconds: 100),
          skipSeconds: 10,
        ),
        isFalse,
      );
      expect(
        shouldSkipOutro(
          position: const Duration(seconds: 99),
          duration: const Duration(seconds: 100),
          skipSeconds: 0,
        ),
        isFalse,
      );
    });
  });

  group('PlaybackShuffleQueue', () {
    test('plays every other playlist item once before ending', () {
      final queue = PlaybackShuffleQueue();
      const items = ['/a.mp4', '/b.mp4', '/c.mp4', '/d.mp4'];
      const currentIndex = 0;
      final played = <int>{};
      var index = currentIndex;

      for (var count = 0; count < items.length - 1; count++) {
        final next = queue.nextIndex(
          itemLocations: items,
          currentIndex: index,
          repeatPlaylist: false,
        );
        expect(next, isNotNull);
        expect(next, isNot(currentIndex));
        expect(played.add(next!), isTrue);
        index = next;
      }

      expect(
        queue.nextIndex(
          itemLocations: items,
          currentIndex: index,
          repeatPlaylist: false,
        ),
        isNull,
      );
    });

    test('restarts the shuffled sequence when playlist repeat is enabled', () {
      final queue = PlaybackShuffleQueue();
      const items = ['/a.mp4', '/b.mp4'];

      expect(
        queue.nextIndex(
          itemLocations: items,
          currentIndex: 0,
          repeatPlaylist: true,
        ),
        1,
      );
      expect(
        queue.nextIndex(
          itemLocations: items,
          currentIndex: 1,
          repeatPlaylist: true,
        ),
        0,
      );
    });
  });
}
