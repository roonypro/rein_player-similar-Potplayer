import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/models/album.dart';
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';
import 'package:rein_player/utils/constants/rp_extensions.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/helpers/media_helper.dart';
import 'package:rein_player/utils/local_storage/rp_local_storage.dart';

import 'external_playlist_parser.dart';

class ExternalPlaylistController extends GetxController {
  static ExternalPlaylistController get to => Get.find();

  static const _maxPlaylistBytes = 8 * 1024 * 1024;
  final RpLocalStorage _storage = RpLocalStorage();
  Album? currentAlbum;

  Future<void> loadAlbum(Album album) async {
    currentAlbum = album;
    final content = AlbumContentController.to;
    content.isLoading.value = true;
    try {
      final items = switch (album.externalSourceMode) {
        ExternalSourceMode.fileSelection =>
          await _loadFile(album.externalSource),
        ExternalSourceMode.addressInput =>
          await _loadAddress(album.externalSource),
        ExternalSourceMode.playedItems => _loadPlayedItems(),
        ExternalSourceMode.bookmarkedItems => _loadBookmarkedItems(),
      };
      content.currentContent.value = items;
      content.canNavigateBack.value = false;
      content.clearNavigationStack();
    } catch (error) {
      content.currentContent.clear();
      RpSnackbar.error(message: 'Could not load external playlist: $error');
    } finally {
      content.isLoading.value = false;
    }
  }

  Future<List<PlaylistItem>> _loadFile(String source) async {
    final file = File(source);
    if (!await file.exists()) {
      throw FileSystemException('Playlist file does not exist', source);
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > _maxPlaylistBytes) {
      throw const FormatException('Playlist file is too large.');
    }
    final contents = utf8.decode(bytes, allowMalformed: true);
    return ExternalPlaylistParser.parse(contents, file.absolute.uri);
  }

  Future<List<PlaylistItem>> _loadAddress(String source) async {
    final uri = Uri.tryParse(source);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw const FormatException('Playlist address must use HTTP or HTTPS.');
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      final request =
          await client.getUrl(uri).timeout(const Duration(seconds: 20));
      request.followRedirects = true;
      final response =
          await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      var effectiveUri = uri;
      for (final redirect in response.redirects) {
        effectiveUri = effectiveUri.resolveUri(redirect.location);
      }
      final builder = BytesBuilder(copy: false);
      var byteCount = 0;
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        byteCount += chunk.length;
        if (byteCount > _maxPlaylistBytes) {
          throw const FormatException('Playlist response is too large.');
        }
        builder.add(chunk);
      }
      return ExternalPlaylistParser.parse(
        utf8.decode(builder.takeBytes(), allowMalformed: true),
        effectiveUri,
      );
    } finally {
      client.close(force: true);
    }
  }

  List<PlaylistItem> _loadPlayedItems() {
    final positions =
        _storage.readData<Map>(RpKeysConstants.videoPositionsKey) ?? {};
    final entries = positions.entries.toList()
      ..sort((first, second) {
        final firstDate = DateTime.tryParse(
          first.value is Map
              ? first.value['lastWatched']?.toString() ?? ''
              : '',
        );
        final secondDate = DateTime.tryParse(
          second.value is Map
              ? second.value['lastWatched']?.toString() ?? ''
              : '',
        );
        return (secondDate ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(firstDate ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
    return entries
        .map((entry) => _playlistItem(
              path.basename(entry.key.toString()),
              entry.key.toString(),
            ))
        .whereType<PlaylistItem>()
        .toList();
  }

  List<PlaylistItem> _loadBookmarkedItems() {
    final bookmarks =
        _storage.readData<Map>(RpKeysConstants.videoBookmarksKey) ?? {};
    return bookmarks.entries
        .where(
            (entry) => entry.value is List && (entry.value as List).isNotEmpty)
        .map((entry) {
          final location = entry.key.toString();
          return _playlistItem(path.basename(location), location);
        })
        .whereType<PlaylistItem>()
        .toList();
  }

  static PlaylistItem? _playlistItem(String name, String location) {
    if (location.isEmpty) return null;
    final mediaPath = Uri.tryParse(location)?.path ?? location;
    final extension = path.extension(mediaPath).toLowerCase();
    final type = RpMediaHelper.getPlaylistItemType(mediaPath);
    return PlaylistItem(
      name: name.isEmpty ? path.basename(Uri.parse(location).path) : name,
      location: location,
      isDirectory: false,
      type: type != PlaylistItemType.unsupported
          ? type
          : (RpFileExtensions.audioExtensions.contains(extension)
              ? PlaylistItemType.audio
              : PlaylistItemType.video),
    );
  }
}
