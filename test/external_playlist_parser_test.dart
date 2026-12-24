import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/playlist/controller/external_playlist_parser.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';

void main() {
  group('ExternalPlaylistParser', () {
    test('parses M3U titles, relative media paths, and network streams', () {
      final items = ExternalPlaylistParser.parse(
        '#EXTM3U\n'
        '#EXTINF:120,Episode One\n'
        '../media/one.mp4\n'
        '../media/two.mp3\n'
        'notes.txt\n'
        'https://radio.example/live?channel=one\n',
        Uri.file('/tmp/lists/sample.m3u'),
      );

      expect(items, hasLength(3));
      expect(items.first.name, 'Episode One');
      expect(items.first.location, 'file:///tmp/media/one.mp4');
      expect(items[0].type, PlaylistItemType.video);
      expect(items[1].type, PlaylistItemType.audio);
      expect(items.last.location, 'https://radio.example/live?channel=one');
    });

    test('parses PLS entries in numeric order with relative URLs', () {
      final items = ExternalPlaylistParser.parse(
        '[playlist]\n'
        'File2=two.mp4\n'
        'Title2=Second\n'
        'File1=one.mp3\n'
        'Title1=First\n'
        'NumberOfEntries=2\n',
        Uri.parse('https://example.com/lists/sample.pls'),
      );

      expect(items, hasLength(2));
      expect(items.first.name, 'First');
      expect(items.first.location, 'https://example.com/lists/one.mp3');
      expect(items.last.location, 'https://example.com/lists/two.mp4');
    });
  });
}
