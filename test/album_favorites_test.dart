import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/album_controller.dart';
import 'package:rein_player/features/playlist/models/album.dart';
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory storageDirectory;

  setUpAll(() async {
    storageDirectory =
        await Directory.systemTemp.createTemp('rein-player-favorites-tests-');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => storageDirectory.path,
    );
    await GetStorage.init();
  });

  setUp(() {
    Get.put(AlbumContentController());
  });

  tearDown(() async {
    Get.reset();
    await GetStorage().erase();
  });

  tearDownAll(() async {
    await storageDirectory.delete(recursive: true);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
  });

  test('playlist recognizes URL favorites as playable items', () {
    final controller = AlbumContentController.to;
    expect(
      controller.isPlayableItem(
        PlaylistItem(
          name: 'Stream',
          location: 'https://example.com/live',
          isDirectory: false,
        ),
      ),
      isTrue,
    );
    expect(
      controller.isPlayableItem(
        PlaylistItem(
          name: 'Folder',
          location: '/tmp/media',
          isDirectory: true,
        ),
      ),
      isFalse,
    );
  });

  test('favorite removal uses ID and replacement preserves requested order',
      () async {
    final controller = AlbumController();
    final defaultAlbum = Album(
      name: 'Default',
      location: '',
      id: RpKeysConstants.defaultAlbumKey,
      rememberPlaybackPositions: true,
    );
    final firstFavorite = Album(
      name: 'First',
      location: '/shared/location',
      id: 'favorite-first',
      type: AlbumType.favoriteItem,
    );
    final secondFavorite = Album(
      name: 'Second',
      location: '/shared/location',
      id: 'favorite-second',
      type: AlbumType.favoriteItem,
    );
    controller.albums.assignAll([defaultAlbum, firstFavorite, secondFavorite]);
    controller.selectedAlbumIndex.value = 2;

    await controller.removeAlbumFromList(firstFavorite);

    expect(controller.albums.map((album) => album.id), [
      RpKeysConstants.defaultAlbumKey,
      'favorite-second',
    ]);
    expect(controller.selectedAlbumIndex.value, 1);
    AlbumContentController.to.addToCurrentPlaylistContent(
      PlaylistItem(
        name: 'Queued',
        location: '/queued',
        isDirectory: false,
      ),
    );

    final replacement = Album(
      name: 'Renamed second',
      location: '/shared/location',
      id: 'favorite-second',
      type: AlbumType.favoriteItem,
    );
    final addedFavorite = Album(
      name: 'Added',
      location: '/added',
      id: 'favorite-added',
      type: AlbumType.favoriteItem,
    );
    await controller.replaceFavorites([addedFavorite, replacement]);

    expect(controller.albums.map((album) => album.id), [
      RpKeysConstants.defaultAlbumKey,
      'favorite-added',
      'favorite-second',
    ]);
    expect(controller.selectedAlbumIndex.value, 2);
    expect(
      AlbumContentController.to.currentContent.map((item) => item.location),
      contains('/queued'),
    );
    final storedAlbums =
        GetStorage().read<List<dynamic>>(RpKeysConstants.allAlbumsKey);
    expect(
      storedAlbums!.map((album) => album['id']),
      controller.albums.map((album) => album.id),
    );
  });
}
