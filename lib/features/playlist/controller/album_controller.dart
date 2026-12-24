import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:rein_player/features/playback/controller/video_and_controls_controller.dart';
import 'package:rein_player/features/playback/models/video_audio_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';
import 'package:rein_player/features/playlist/controller/remote_playlist_controller.dart';
import 'package:rein_player/features/playlist/controller/external_playlist_controller.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/constants/rp_text.dart';
import 'package:rein_player/utils/helpers/media_helper.dart';
import 'package:rein_player/utils/local_storage/rp_local_storage.dart';

import '../models/album.dart';
import 'album_content_controller.dart';

class AlbumController extends GetxController {
  static AlbumController get to => Get.find();

  final storage = RpLocalStorage();

  RxList<Album> albums = <Album>[].obs;

  RxInt selectedAlbumIndex = 0.obs;

  @override
  onInit() async {
    super.onInit();
    Get.put(AlbumContentController());
    await loadAllAlbumsFromStorage();
    await loadDefaultAlbumPlaylistContentAndPlay();
  }

  Future<void> updateSelectedAlbumIndex(int index) async {
    if (index < 0 || index >= albums.length) return;
    if (index == selectedAlbumIndex.value &&
        AlbumContentController.to.currentContent.isNotEmpty) {
      return;
    }

    AlbumContentController.to.clearNavigationStack();
    selectedAlbumIndex.value = index;
    AlbumContentController.to.currentContent.value = [];
    if (index == 0) {
      await loadDefaultAlbumPlaylistContent();
    } else if (albums[index].type == AlbumType.remoteFileNavigator) {
      await RemotePlaylistController.to.loadAlbum(albums[index]);
    } else if (albums[index].type == AlbumType.externalPlaylist) {
      await ExternalPlaylistController.to.loadAlbum(albums[index]);
    } else if (albums[index].type == AlbumType.favoriteItem) {
      final album = albums[index];
      AlbumContentController.to.currentContent.value = [
        PlaylistItem(
          name: album.name,
          location: album.location,
          isDirectory: false,
          type: Uri.tryParse(album.location)?.hasScheme == true
              ? PlaylistItemType.video
              : RpMediaHelper.getPlaylistItemType(album.location),
        ),
      ];
    } else if (albums[index].type == AlbumType.localFileNavigator ||
        albums[index].type == AlbumType.internalPlaylist ||
        albums[index].type == AlbumType.favoriteFolder) {
      await AlbumContentController.to.loadDirectory(albums[index].location);
    }
    AlbumContentController.to.isReadOnly.value =
        albums[index].type == AlbumType.externalPlaylist ||
            albums[index].type == AlbumType.remoteFileNavigator;
  }

  Future<void> setDefaultAlbum(String filePath,
      {String currentItemToPlay = "", makeDirectoryPath = true}) async {
    final location = makeDirectoryPath ? path.dirname(filePath) : filePath;
    AlbumController.to.albums.value = AlbumController.to.albums.map(
      (album) {
        if (album.id == 'default_album') {
          return Album(
              name: album.name,
              location: location,
              id: album.id,
              currentItemToPlay: currentItemToPlay.isEmpty
                  ? album.currentItemToPlay
                  : currentItemToPlay);
        }
        return album;
      },
    ).toList();
    await dumpAllAlbumsToStorage();
  }

  Future<void> dumpAllAlbumsToStorage() async {
    final albumJson = albums.map((album) => album.toJson()).toList();
    await storage.saveData(RpKeysConstants.allAlbumsKey, albumJson);
  }

  Future<void> loadAllAlbumsFromStorage() async {
    List<dynamic> albumJson =
        storage.readData(RpKeysConstants.allAlbumsKey) ?? [];
    final loadedAlbums = albumJson.map((el) => Album.fromJson(el)).map((album) {
      if (album.id == RpKeysConstants.defaultAlbumKey) {
        album.rememberPlaybackPositions = true;
      }
      return album;
    }).toList();

    albums([
      if (!(loadedAlbums
          .any((item) => item.id == RpKeysConstants.defaultAlbumKey)))
        Album(
          name: RpText.defaultAlbumName,
          location: "",
          id: RpKeysConstants.defaultAlbumKey,
          rememberPlaybackPositions: true,
        ),
      ...loadedAlbums
    ]);

    if (albumJson.isEmpty) {
      await dumpAllAlbumsToStorage();
    }
  }

  bool isMediaInDefaultAlbumLocation() {
    List<dynamic> albumJson =
        storage.readData(RpKeysConstants.allAlbumsKey) ?? [];
    final albums = albumJson.map((el) => Album.fromJson(el)).toList();
    final defaultAlbum = albums
        .where((album) => album.id == RpKeysConstants.defaultAlbumKey)
        .firstOrNull;
    return defaultAlbum == null;
  }

  Future<void> loadDefaultAlbumPlaylistContentAndPlay() async {
    final defaultAlbum = albums
        .where((album) => album.id == RpKeysConstants.defaultAlbumKey)
        .firstOrNull;
    if (defaultAlbum == null ||
        defaultAlbum.location.isEmpty ||
        defaultAlbum.location == ".") {
      return;
    }

    AlbumContentController.to.clearNavigationStack();
    AlbumContentController.to.currentContent.value = [];
    final mediaInDirectory =
        await RpMediaHelper.getMediaFilesInDirectory(defaultAlbum.location);
    final currentItemToPlay = mediaInDirectory.firstWhereOrNull(
        (media) => media.location == defaultAlbum.currentItemToPlay);
    if (currentItemToPlay != null) {
      final media =
          VideoOrAudioItem(currentItemToPlay.name, currentItemToPlay.location);
      await VideoAndControlController.to.loadVideoFromUrl(media, play: false);
      await AlbumContentController.to.loadSimilarContentInDefaultAlbum(
          path.basename(defaultAlbum.currentItemToPlay), defaultAlbum.location,
          excludeCurrentFile: false);
    } else {
      await AlbumContentController.to.loadDirectory(defaultAlbum.location);
    }
  }

  Future<void> addCurrentItemToFavorites() async {
    final current = VideoAndControlController.to.currentVideo.value;
    if (current == null || current.location.isEmpty) return;

    final favorite = Album(
      name: current.name,
      location: current.location,
      type: AlbumType.favoriteItem,
      currentItemToPlay: current.location,
      rememberPlaybackPositions: true,
    );
    await _addFavorite(favorite);
  }

  Future<void> addCurrentFolderToFavorites() async {
    final current = VideoAndControlController.to.currentVideo.value;
    if (current == null ||
        current.location.isEmpty ||
        Uri.tryParse(current.location)?.hasScheme == true) {
      return;
    }

    final folder = path.dirname(current.location);
    final favorite = Album(
      name: path.basename(folder),
      location: folder,
      type: AlbumType.favoriteFolder,
      currentItemToPlay: current.location,
      rememberPlaybackPositions: true,
    );
    await _addFavorite(favorite);
  }

  Future<void> _addFavorite(Album favorite) async {
    if (albums.any((album) =>
        album.type == favorite.type && album.location == favorite.location)) {
      return;
    }

    albums.add(favorite);
    await dumpAllAlbumsToStorage();
  }

  Future<void> renameFavorite(Album favorite, String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return;

    final index = albums.indexWhere((album) => album.id == favorite.id);
    if (index == -1) return;

    albums[index].name = trimmedName;
    albums.refresh();
    await dumpAllAlbumsToStorage();
  }

  bool shouldRememberPlaybackPositions() {
    final index = selectedAlbumIndex.value;
    if (index < 0 || index >= albums.length) return true;
    return albums[index].rememberPlaybackPositions;
  }

  Future<void> loadDefaultAlbumPlaylistContent() async {
    final defaultAlbum = albums
        .where((album) => album.id == RpKeysConstants.defaultAlbumKey)
        .firstOrNull;
    if (defaultAlbum == null ||
        defaultAlbum.location.isEmpty ||
        defaultAlbum.location == ".") {
      return;
    }

    AlbumContentController.to.clearNavigationStack();
    AlbumContentController.to.currentContent.value = [];
    await AlbumContentController.to.loadDirectory(defaultAlbum.location);
  }

  Future<void> removeAlbumFromList(Album albumToRemove) async {
    if (albumToRemove.id == RpKeysConstants.defaultAlbumKey) return;
    final albumIndex = albums.indexWhere(
      (album) => album.id == albumToRemove.id,
    );
    if (albumIndex == -1) return;

    final selectedAlbumId = selectedAlbumIndex.value >= 0 &&
            selectedAlbumIndex.value < albums.length
        ? albums[selectedAlbumIndex.value].id
        : null;
    albums.removeAt(albumIndex);
    if (albums.isEmpty) {
      albums.add(
        Album(
          name: RpText.defaultAlbumName,
          location: '',
          id: RpKeysConstants.defaultAlbumKey,
          rememberPlaybackPositions: true,
        ),
      );
    }
    await dumpAllAlbumsToStorage();

    final retainedSelection = selectedAlbumId == albumToRemove.id
        ? -1
        : albums.indexWhere((album) => album.id == selectedAlbumId);
    if (retainedSelection >= 0) {
      if (AlbumContentController.to.currentContent.isEmpty) {
        await updateSelectedAlbumIndex(retainedSelection);
      } else {
        selectedAlbumIndex.value = retainedSelection;
      }
      return;
    }

    final selectedIndex = albumIndex.clamp(0, albums.length - 1).toInt();
    selectedAlbumIndex.value = -1;
    await updateSelectedAlbumIndex(selectedIndex);
  }

  Future<void> replaceFavorites(List<Album> favorites) async {
    final selectedAlbumId = selectedAlbumIndex.value >= 0 &&
            selectedAlbumIndex.value < albums.length
        ? albums[selectedAlbumIndex.value].id
        : null;
    final otherAlbums = albums
        .where((album) =>
            album.type != AlbumType.favoriteItem &&
            album.type != AlbumType.favoriteFolder)
        .toList();
    albums.assignAll([
      ...otherAlbums,
      ...favorites.where((album) =>
          album.type == AlbumType.favoriteItem ||
          album.type == AlbumType.favoriteFolder),
    ]);
    if (albums.isEmpty) {
      albums.add(
        Album(
          name: RpText.defaultAlbumName,
          location: '',
          id: RpKeysConstants.defaultAlbumKey,
          rememberPlaybackPositions: true,
        ),
      );
    }
    if (!albums.any((album) => album.id == RpKeysConstants.defaultAlbumKey)) {
      albums.insert(
        0,
        Album(
          name: RpText.defaultAlbumName,
          location: '',
          id: RpKeysConstants.defaultAlbumKey,
          rememberPlaybackPositions: true,
        ),
      );
    }
    await dumpAllAlbumsToStorage();

    final retainedSelection =
        albums.indexWhere((album) => album.id == selectedAlbumId);
    if (retainedSelection >= 0) {
      if (AlbumContentController.to.currentContent.isEmpty) {
        await updateSelectedAlbumIndex(retainedSelection);
      } else {
        selectedAlbumIndex.value = retainedSelection;
      }
      return;
    }

    final defaultAlbumIndex = albums.indexWhere(
      (album) => album.id == RpKeysConstants.defaultAlbumKey,
    );
    selectedAlbumIndex.value = -1;
    await updateSelectedAlbumIndex(defaultAlbumIndex);
  }

  void updateAlbumCurrentItemToPlay(String currentMediaUrl) {
    final currentAlbum = albums[selectedAlbumIndex.value];
    currentAlbum.currentItemToPlay = currentMediaUrl;

    albums.value = albums.map((album) {
      if (album.location == currentAlbum.location) {
        album.currentItemToPlay = currentMediaUrl;
        return album;
      }
      return album;
    }).toList();
  }
}
