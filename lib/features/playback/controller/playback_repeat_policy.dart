import 'package:rein_player/utils/constants/rp_enums.dart';

int? nextPlaybackIndex({
  required PlaybackRepeatMode repeatMode,
  required int currentIndex,
  required int itemCount,
}) {
  if (itemCount <= 0 || currentIndex < 0 || currentIndex >= itemCount) {
    return null;
  }

  if (repeatMode == PlaybackRepeatMode.currentItem) return currentIndex;
  if (currentIndex + 1 < itemCount) return currentIndex + 1;
  if (repeatMode == PlaybackRepeatMode.playlist) return 0;
  return null;
}
