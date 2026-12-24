import 'dart:math';

class PlaybackShuffleQueue {
  PlaybackShuffleQueue({Random? random}) : _random = random ?? Random();

  final Random _random;
  List<String> _locations = [];
  final List<int> _remainingIndices = [];
  bool _initialized = false;

  int? nextIndex({
    required List<String> itemLocations,
    required int currentIndex,
    required bool repeatPlaylist,
  }) {
    if (itemLocations.isEmpty ||
        currentIndex < 0 ||
        currentIndex >= itemLocations.length) {
      return null;
    }

    if (!_samePlaylist(itemLocations)) {
      _locations = List.of(itemLocations);
      _remainingIndices.clear();
      _initialized = true;
      _fill(currentIndex);
    } else {
      _remainingIndices.remove(currentIndex);
      if (_remainingIndices.isEmpty) {
        if (!repeatPlaylist) return null;
        _fill(currentIndex);
      }
    }

    if (_remainingIndices.isEmpty) return null;
    return _remainingIndices.removeAt(
      _random.nextInt(_remainingIndices.length),
    );
  }

  bool _samePlaylist(List<String> itemLocations) {
    if (!_initialized || itemLocations.length != _locations.length) {
      return false;
    }
    for (var index = 0; index < itemLocations.length; index++) {
      if (itemLocations[index] != _locations[index]) return false;
    }
    return true;
  }

  void _fill(int currentIndex) {
    _remainingIndices
      ..clear()
      ..addAll(
        List<int>.generate(_locations.length, (index) => index)
            .where((index) => index != currentIndex),
      )
      ..shuffle(_random);
  }
}
