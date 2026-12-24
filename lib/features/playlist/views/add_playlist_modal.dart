import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/features/playlist/models/album.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import 'package:rein_player/utils/constants/rp_sizes.dart';

class RpAddPlaylistModal extends StatelessWidget {
  const RpAddPlaylistModal({
    super.key,
    this.openRemoteNavigator = false,
  });

  final bool openRemoteNavigator;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Container(
        width: 400,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// title and close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  openRemoteNavigator
                      ? LocaleKeys.menuOpenRemote.tr
                      : LocaleKeys.playlistAddNewPlaylist.tr,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () {
                    PlaylistController.to.clearForm();
                    Get.back();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            /// Album name
            GestureDetector(
              onTap: () {
                PlaylistController.to.playlistNameFocusNode.requestFocus();
              },
              child: SizedBox(
                height: RpSizes.textInputSize,
                child: TextField(
                  controller: PlaylistController.to.playlistNameController,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.normal),
                  focusNode: PlaylistController.to.playlistNameFocusNode,
                  decoration: InputDecoration(
                    labelText: openRemoteNavigator
                        ? LocaleKeys.remoteConnectionName.tr
                        : LocaleKeys.playlistName.tr,
                    labelStyle: const TextStyle(
                        color: RpColors.black_600, fontSize: 12),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: RpColors.black_500),
                    ),
                    focusedBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// Album type
            if (!openRemoteNavigator)
              Obx(() => RadioGroup<AlbumType>(
                    groupValue: PlaylistController.to.selectedAlbumType.value,
                    onChanged: (value) {
                      if (value != null) {
                        PlaylistController.to.selectedAlbumType.value = value;
                      }
                    },
                    child: const Column(
                      children: [
                        RadioListTile<AlbumType>(
                          value: AlbumType.internalPlaylist,
                          activeColor: RpColors.accent,
                          title: Text(
                            'Internal Playlist',
                            style: TextStyle(color: RpColors.white),
                          ),
                        ),
                        RadioListTile<AlbumType>(
                          value: AlbumType.localFileNavigator,
                          activeColor: RpColors.accent,
                          title: Text(
                            'Local File Navigator',
                            style: TextStyle(color: RpColors.white),
                          ),
                        ),
                        RadioListTile<AlbumType>(
                          value: AlbumType.remoteFileNavigator,
                          activeColor: RpColors.accent,
                          title: Text(
                            'Remote File Navigator',
                            style: TextStyle(color: RpColors.white),
                          ),
                        ),
                        RadioListTile<AlbumType>(
                          value: AlbumType.externalPlaylist,
                          activeColor: RpColors.accent,
                          title: Text(
                            'External Playlist (read-only)',
                            style: TextStyle(color: RpColors.white),
                          ),
                        ),
                      ],
                    ),
                  )),
            const SizedBox(height: 12),

            /// Source settings
            Obx(() {
              final type = PlaylistController.to.selectedAlbumType.value;
              if (type == AlbumType.remoteFileNavigator) {
                return const _RemoteFields();
              }
              if (type == AlbumType.externalPlaylist) {
                return const _ExternalPlaylistFields();
              }
              return const _LocalFolderFields();
            }),
            const SizedBox(height: 24),

            /// Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    PlaylistController.to.clearForm();
                    Get.back();
                  },
                  child: Text(
                    LocaleKeys.cancel.tr,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    final controller = PlaylistController.to;
                    controller.createAlbum(
                      name: controller.playlistNameController.text,
                      type: controller.selectedAlbumType.value,
                      folderPath: controller.selectedFolderPath.value,
                      openRemoteNavigator: openRemoteNavigator,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RpColors.accent,
                  ),
                  child: Text(
                    openRemoteNavigator
                        ? LocaleKeys.menuConnect.tr
                        : LocaleKeys.playlistCreatePlaylist.tr,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge!
                        .copyWith(color: Colors.black),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalFolderFields extends StatelessWidget {
  const _LocalFolderFields();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Obx(() => Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: RpColors.black_500),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      PlaylistController.to.selectedFolderPath.value.isEmpty
                          ? LocaleKeys.playlistNoFolderSelected.tr
                          : PlaylistController.to.selectedFolderPath.value,
                      style: Theme.of(context).textTheme.labelMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: PlaylistController.to.pickFolder,
              icon: const Icon(Icons.folder_open),
              label: Text(LocaleKeys.playlistBrowse.tr),
              style: ElevatedButton.styleFrom(
                backgroundColor: RpColors.black_600,
                textStyle: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        Obx(
          () => SwitchListTile(
            value: PlaylistController.to.rememberPlaybackPositions.value,
            activeThumbColor: RpColors.accent,
            title: const Text(
              'Remember playback positions within playlist',
              style: TextStyle(color: RpColors.white),
            ),
            onChanged: (value) {
              PlaylistController.to.rememberPlaybackPositions.value = value;
            },
          ),
        ),
      ],
    );
  }
}

class _RemoteFields extends StatelessWidget {
  const _RemoteFields();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final controller = PlaylistController.to;
      final protocol = controller.remoteProtocol.value;
      return Column(
        children: [
          DropdownButton<String>(
            value: protocol,
            dropdownColor: RpColors.gray_800,
            items: const [
              DropdownMenuItem(value: 'ftp', child: Text('FTP / FTPS')),
              DropdownMenuItem(value: 'webdav', child: Text('WebDAV')),
              DropdownMenuItem(value: 'http', child: Text('HTTP')),
              DropdownMenuItem(value: 's3', child: Text('S3-compatible')),
              DropdownMenuItem(value: 'rclone', child: Text('rclone remote')),
            ],
            onChanged: (value) {
              if (value != null) controller.updateRemoteProtocol(value);
            },
          ),
          if (protocol == 's3') ...[
            TextField(
              controller: controller.remoteBucketController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteS3Bucket.tr,
              ),
            ),
            TextField(
              controller: controller.remoteEndpointController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteS3Endpoint.tr,
                hintText: 'https://s3.example.com',
              ),
            ),
            TextField(
              controller: controller.remoteRegionController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteS3Region.tr,
                hintText: 'us-east-1',
              ),
            ),
            TextField(
              controller: controller.remotePathController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remotePathPrefix.tr,
              ),
            ),
            TextField(
              controller: controller.remoteUsernameController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteS3AccessKey.tr,
              ),
            ),
            TextField(
              controller: controller.remotePasswordController,
              obscureText: true,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteS3SecretKey.tr,
              ),
            ),
            Text(
              LocaleKeys.remoteS3CredentialHint.tr,
              style: const TextStyle(color: RpColors.white_300),
            ),
          ] else if (protocol == 'rclone') ...[
            TextField(
              controller: controller.remoteHostController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteRcloneName.tr,
                hintText: 'myremote',
              ),
            ),
            TextField(
              controller: controller.remotePathController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remotePathPrefix.tr,
              ),
            ),
          ] else ...[
            TextField(
              controller: controller.remoteHostController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteHostRootPath.tr,
              ),
            ),
            TextField(
              controller: controller.remoteUsernameController,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remoteUsername.tr,
              ),
            ),
            TextField(
              controller: controller.remotePortController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remotePort.tr,
              ),
            ),
            TextField(
              controller: controller.remotePasswordController,
              obscureText: true,
              style: const TextStyle(color: RpColors.white),
              decoration: InputDecoration(
                labelText: LocaleKeys.remotePassword.tr,
              ),
            ),
            SwitchListTile(
              value: controller.remoteUseSsl.value,
              activeThumbColor: RpColors.accent,
              title: Text(
                LocaleKeys.remoteSsl.tr,
                style: const TextStyle(color: RpColors.white),
              ),
              onChanged: controller.updateRemoteUseSsl,
            ),
            if (protocol == 'ftp')
              SwitchListTile(
                value: controller.remotePassive.value,
                activeThumbColor: RpColors.accent,
                title: Text(
                  LocaleKeys.remotePassive.tr,
                  style: const TextStyle(color: RpColors.white),
                ),
                onChanged: (value) => controller.remotePassive.value = value,
              ),
          ],
        ],
      );
    });
  }
}

class _ExternalPlaylistFields extends StatelessWidget {
  const _ExternalPlaylistFields();

  @override
  Widget build(BuildContext context) {
    return Obx(() => Column(
          children: [
            RadioGroup<ExternalSourceMode>(
              groupValue: PlaylistController.to.externalSourceMode.value,
              onChanged: (value) {
                if (value != null) {
                  PlaylistController.to.externalSourceMode.value = value;
                }
              },
              child: Column(
                children: [
                  for (final mode in ExternalSourceMode.values)
                    RadioListTile<ExternalSourceMode>(
                      value: mode,
                      activeColor: RpColors.accent,
                      title: Text(
                        _externalModeName(mode),
                        style: const TextStyle(color: RpColors.white),
                      ),
                    ),
                ],
              ),
            ),
            if (PlaylistController.to.externalSourceMode.value ==
                    ExternalSourceMode.fileSelection ||
                PlaylistController.to.externalSourceMode.value ==
                    ExternalSourceMode.addressInput)
              TextField(
                controller: PlaylistController.to.externalSourceController,
                style: const TextStyle(color: RpColors.white),
                decoration: InputDecoration(
                  labelText: PlaylistController.to.externalSourceMode.value ==
                          ExternalSourceMode.fileSelection
                      ? 'Playlist file'
                      : 'Playlist address',
                  suffixIcon: PlaylistController.to.externalSourceMode.value ==
                          ExternalSourceMode.fileSelection
                      ? IconButton(
                          onPressed: PlaylistController.to.pickExternalPlaylist,
                          icon: const Icon(Icons.folder_open),
                        )
                      : null,
                ),
              ),
          ],
        ));
  }

  String _externalModeName(ExternalSourceMode mode) {
    switch (mode) {
      case ExternalSourceMode.fileSelection:
        return 'File selection';
      case ExternalSourceMode.addressInput:
        return 'Address input';
      case ExternalSourceMode.playedItems:
        return 'Played items';
      case ExternalSourceMode.bookmarkedItems:
        return 'Bookmarked items';
    }
  }
}
