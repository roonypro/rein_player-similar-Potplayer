import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/playback/controller/controls_controller.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/album_controller.dart';
import 'package:rein_player/features/playlist/models/album.dart';
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/helpers/media_helper.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

class EditFavoritesModal extends StatefulWidget {
  const EditFavoritesModal({super.key});

  @override
  State<EditFavoritesModal> createState() => _EditFavoritesModalState();
}

class _EditFavoritesModalState extends State<EditFavoritesModal> {
  final AlbumController _albumController = AlbumController.to;
  late final List<Album> _favorites;
  final List<PlaylistItem> _pendingPlaylistItems = [];
  String? _selectedFavoriteId;

  @override
  void initState() {
    super.initState();
    _favorites = _albumController.albums
        .where((album) =>
            album.type == AlbumType.favoriteItem ||
            album.type == AlbumType.favoriteFolder)
        .map(_copyFavorite)
        .toList();
  }

  Album _copyFavorite(Album album) => Album(
        name: album.name,
        location: album.location,
        id: album.id,
        currentItemToPlay: album.currentItemToPlay,
        type: album.type,
        rememberPlaybackPositions: album.rememberPlaybackPositions,
      );

  Album? get _selectedFavorite {
    final index = _favorites.indexWhere(
      (favorite) => favorite.id == _selectedFavoriteId,
    );
    return index == -1 ? null : _favorites[index];
  }

  void _addFavorite(Album favorite) {
    if (_favorites.any((item) =>
        item.type == favorite.type && item.location == favorite.location)) {
      RpSnackbar.info(message: LocaleKeys.favoriteAlreadyExists.tr);
      return;
    }
    setState(() {
      _favorites.add(favorite);
      _selectedFavoriteId = favorite.id;
    });
  }

  Future<void> _addFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: true);
      if (result == null || !mounted) return;
      final selectedFiles = result.files;
      final files =
          selectedFiles.map((file) => file.path).whereType<String>().toList();
      if (files.length != selectedFiles.length) {
        throw StateError('The file picker did not return every selected path.');
      }
      setState(() {
        for (final file in files) {
          final name = path.basename(file);
          final favorite = Album(
            name: name,
            location: file,
            type: AlbumType.favoriteItem,
            currentItemToPlay: file,
            rememberPlaybackPositions: true,
          );
          if (!_favorites.any((item) =>
              item.type == favorite.type &&
              item.location == favorite.location)) {
            _favorites.add(favorite);
            _selectedFavoriteId = favorite.id;
          }
        }
      });
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.favoriteActionFailed
            .trParams({'error': error.toString()}),
      );
    }
  }

  Future<void> _addFolder() async {
    try {
      final folder = await FilePicker.platform.getDirectoryPath();
      if (folder == null || folder.isEmpty || !mounted) return;
      _addFavorite(
        Album(
          name: path.basename(folder),
          location: folder,
          type: AlbumType.favoriteFolder,
          rememberPlaybackPositions: true,
        ),
      );
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.favoriteActionFailed
            .trParams({'error': error.toString()}),
      );
    }
  }

  Future<void> _addUrl() async {
    final url = await _showAddUrlDialog();
    if (url == null || !mounted) return;
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme.isEmpty ||
        (uri.hasAuthority && uri.host.isEmpty)) {
      RpSnackbar.error(message: LocaleKeys.favoriteInvalidUrl.tr);
      return;
    }
    final name = uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : uri.host.isNotEmpty
            ? uri.host
            : url;
    _addFavorite(
      Album(
        name: name,
        location: uri.toString(),
        type: AlbumType.favoriteItem,
        currentItemToPlay: uri.toString(),
        rememberPlaybackPositions: true,
      ),
    );
  }

  Future<String?> _showAddUrlDialog() async {
    final urlController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final history = SettingsController.to.settings.urlHistory;
    var showFileUrls = false;

    final url = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: RpColors.gray_900,
          title: Text(
            LocaleKeys.favoriteAddUrl.tr,
            style: const TextStyle(color: RpColors.white),
          ),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Form(
                  key: formKey,
                  child: TextFormField(
                    controller: urlController,
                    autofocus: true,
                    keyboardType: TextInputType.url,
                    style: const TextStyle(color: RpColors.white),
                    decoration: InputDecoration(
                      labelText: LocaleKeys.navigatorMediaUrl.tr,
                      hintText: 'https://example.com/video.mp4',
                    ),
                    validator: (value) {
                      final uri = Uri.tryParse(value?.trim() ?? '');
                      if (uri == null ||
                          uri.scheme.isEmpty ||
                          (uri.hasAuthority && uri.host.isEmpty)) {
                        return LocaleKeys.favoriteInvalidUrl.tr;
                      }
                      return null;
                    },
                    onFieldSubmitted: (_) {
                      if (formKey.currentState?.validate() == true) {
                        Navigator.pop(dialogContext, urlController.text.trim());
                      }
                    },
                  ),
                ),
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(LocaleKeys.openUrlRecentList.tr),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(LocaleKeys.openUrlFileList.tr),
                      ),
                    ],
                    selected: {showFileUrls},
                    onSelectionChanged: (selection) => setDialogState(
                      () => showFileUrls = selection.single,
                    ),
                  ),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: null,
                    hint: Text(LocaleKeys.openUrlRecent.tr),
                    items: history
                        .where(
                          (entry) =>
                              (Uri.tryParse(entry)?.scheme == 'file') ==
                              showFileUrls,
                        )
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry,
                            child: Text(
                              entry,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (entry) {
                      if (entry == null) return;
                      urlController
                        ..text = entry
                        ..selection = TextSelection.collapsed(
                          offset: entry.length,
                        );
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(LocaleKeys.cancel.tr),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() == true) {
                  Navigator.pop(dialogContext, urlController.text.trim());
                }
              },
              child: Text(LocaleKeys.ok.tr),
            ),
          ],
        ),
      ),
    );
    urlController.dispose();
    return url;
  }

  Future<void> _renameFavorite(Album favorite) async {
    final nameController = TextEditingController(text: favorite.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: RpColors.gray_900,
        title: Text(
          LocaleKeys.favoriteRename.tr,
          style: const TextStyle(color: RpColors.white),
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          style: const TextStyle(color: RpColors.white),
          decoration: InputDecoration(labelText: LocaleKeys.favoriteName.tr),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(LocaleKeys.cancel.tr),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, nameController.text),
            child: Text(LocaleKeys.save.tr),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (newName == null || !mounted) return;
    if (newName.trim().isEmpty) {
      RpSnackbar.error(message: LocaleKeys.favoriteNameRequired.tr);
      return;
    }
    setState(() => favorite.name = newName.trim());
  }

  void _removeSelected() {
    final favorite = _selectedFavorite;
    if (favorite == null) return;
    setState(() {
      final index = _favorites.indexWhere((item) => item.id == favorite.id);
      _favorites.removeAt(index);
      _selectedFavoriteId = _favorites.isEmpty
          ? null
          : _favorites[index.clamp(0, _favorites.length - 1).toInt()].id;
    });
  }

  void _moveSelected(int offset) {
    final index = _favorites.indexWhere(
      (favorite) => favorite.id == _selectedFavoriteId,
    );
    final destination = index + offset;
    if (index < 0 || destination < 0 || destination >= _favorites.length) {
      return;
    }
    setState(() {
      final favorite = _favorites.removeAt(index);
      _favorites.insert(destination, favorite);
    });
  }

  void _addSelectedToPlaylist() {
    final favorite = _selectedFavorite;
    if (favorite == null) return;
    final isFolder = favorite.type == AlbumType.favoriteFolder;
    final hasUriScheme = Uri.tryParse(favorite.location)?.hasScheme == true;
    final item = PlaylistItem(
      name: favorite.name,
      location: favorite.location,
      isDirectory: isFolder,
      type: isFolder
          ? PlaylistItemType.DIRECTORY
          : hasUriScheme
              ? PlaylistItemType.VIDEO
              : RpMediaHelper.getPlaylistItemType(favorite.location),
    );
    AlbumContentController.to.addToCurrentPlaylistContent(item);
    _pendingPlaylistItems.add(item);
  }

  Future<void> _playSelected() async {
    final favorite = _selectedFavorite;
    if (favorite == null) return;
    try {
      if (favorite.type == AlbumType.favoriteFolder) {
        final files = await RpMediaHelper.getMediaFilesInDirectory(
          favorite.location,
        );
        final firstMedia = files.firstWhereOrNull(
          (item) =>
              !item.isDirectory && RpMediaHelper.isMediaFile(item.location),
        );
        if (firstMedia == null) {
          throw StateError('The selected folder contains no supported media.');
        }
        await ControlsController.to.openFilePath(firstMedia.location);
      } else if (Uri.tryParse(favorite.location)?.hasScheme == true) {
        await ControlsController.to.openUrl(favorite.location);
      } else {
        await ControlsController.to.openFilePath(favorite.location);
      }
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.favoriteActionFailed
            .trParams({'error': error.toString()}),
      );
    }
  }

  Future<void> _saveAndClose() async {
    try {
      await _albumController.replaceFavorites(_favorites);
      for (final item in _pendingPlaylistItems) {
        AlbumContentController.to.addToCurrentPlaylistContent(item);
      }
      if (mounted) Navigator.pop(context);
    } catch (error) {
      RpSnackbar.error(
        message: LocaleKeys.favoriteActionFailed
            .trParams({'error': error.toString()}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selectedFavorite;
    return Dialog(
      backgroundColor: RpColors.gray_900,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 600),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      LocaleKeys.favoriteEditorTitle.tr,
                      style: const TextStyle(
                        color: RpColors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: RpColors.white),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const SizedBox(width: 40),
                    Expanded(
                      flex: 2,
                      child: Text(
                        LocaleKeys.favoriteTitle.tr,
                        style: const TextStyle(color: RpColors.white_300),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        LocaleKeys.favoritePath.tr,
                        style: const TextStyle(color: RpColors.white_300),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 8),
              Expanded(
                child: _favorites.isEmpty
                    ? Center(
                        child: Text(
                          LocaleKeys.favoriteEditorEmpty.tr,
                          style: const TextStyle(color: RpColors.white_300),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _favorites.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final favorite = _favorites[index];
                          final isSelected = favorite.id == _selectedFavoriteId;
                          final isFolder =
                              favorite.type == AlbumType.favoriteFolder;
                          return ListTile(
                            selected: isSelected,
                            selectedTileColor: RpColors.gray_800,
                            leading: Icon(
                              isFolder ? Icons.folder : Icons.video_file,
                              color: RpColors.accent,
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    favorite.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: RpColors.white,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    favorite.location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: RpColors.white_300,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => setState(
                              () => _selectedFavoriteId = favorite.id,
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _addFiles,
                    icon: const Icon(Icons.insert_drive_file),
                    label: Text(LocaleKeys.favoriteAddFiles.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: _addFolder,
                    icon: const Icon(Icons.create_new_folder),
                    label: Text(LocaleKeys.favoriteAddFolder.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: _addUrl,
                    icon: const Icon(Icons.link),
                    label: Text(LocaleKeys.favoriteAddUrl.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: selected == null ? null : _removeSelected,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(LocaleKeys.delete.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: selected == null
                        ? null
                        : () => _renameFavorite(selected),
                    icon: const Icon(Icons.edit),
                    label: Text(LocaleKeys.favoriteEdit.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        selected == null ? null : () => _moveSelected(-1),
                    icon: const Icon(Icons.arrow_upward),
                    label: Text(LocaleKeys.favoriteMoveUp.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: selected == null ? null : () => _moveSelected(1),
                    icon: const Icon(Icons.arrow_downward),
                    label: Text(LocaleKeys.favoriteMoveDown.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: selected == null ? null : _addSelectedToPlaylist,
                    icon: const Icon(Icons.playlist_add),
                    label: Text(LocaleKeys.favoriteAddToPlaylist.tr),
                  ),
                  OutlinedButton.icon(
                    onPressed: selected == null ? null : _playSelected,
                    icon: const Icon(Icons.play_arrow),
                    label: Text(LocaleKeys.favoritePlay.tr),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _saveAndClose,
                    child: Text(LocaleKeys.ok.tr),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(LocaleKeys.cancel.tr),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
