import 'package:flutter/material.dart';
import 'package:flutter_context_menu/flutter_context_menu.dart';
import 'package:media_kit/media_kit.dart';
import 'package:get/get.dart';
import 'package:rein_player/core/playback_backend.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/features/playback/controller/audio_track_controller.dart';
import 'package:file_picker/file_picker.dart';
import 'package:rein_player/features/playback/controller/ab_loop_controller.dart';
import 'package:rein_player/features/playback/controller/bookmark_controller.dart';
import 'package:rein_player/features/playback/controller/controls_controller.dart';
import 'package:rein_player/features/playback/controller/native_playback_backend_controller.dart';
import 'package:rein_player/features/playback/controller/playlist_type_controller.dart';
import 'package:rein_player/features/playback/controller/subtitle_controller.dart';
import 'package:rein_player/features/playback/controller/video_and_controls_controller.dart';
import 'package:rein_player/features/player_frame/controller/window_actions_controller.dart';
import 'package:rein_player/features/player_frame/views/navigator_dialog.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/features/settings/views/menu/menu_item.dart';
import 'package:rein_player/features/settings/views/keyboard_bindings_modal.dart';
import 'package:rein_player/features/settings/views/about_dialog.dart';
import 'package:rein_player/features/settings/views/subtitle_settings_modal.dart';
import 'package:rein_player/features/settings/views/playback_settings_modal.dart';
import 'package:rein_player/features/settings/views/seek_settings_modal.dart';
import 'package:rein_player/features/settings/views/control_panel_modal.dart';
import 'package:rein_player/features/settings/views/playback_system_info_dialog.dart';
import 'package:rein_player/features/settings/views/open_url_dialog.dart';
import 'package:rein_player/features/settings/views/linux_media_input_dialog.dart';
import 'package:rein_player/features/settings/views/linux_dvb_dialog.dart';
import 'package:rein_player/features/settings/views/iptv_dialog.dart';
import 'package:rein_player/features/playlist/controller/album_controller.dart';
import 'package:rein_player/features/playlist/views/edit_favorites_modal.dart';
import 'package:rein_player/features/settings/views/screen_capture_settings_modal.dart';
import 'package:rein_player/features/tools/controller/tools_controller.dart';
import 'package:rein_player/utils/constants/rp_enums.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/app_languages.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

List<RpMenuItem> get defaultMenuData {
  final currentType = PlaylistTypeController.to.playlistType.value;
  final availableAudioTracks = AudioTrackController.to.availableAudioTracks;
  final currentAudioTrack = AudioTrackController.to.currentAudioTrack.value;
  final currentLanguage = SettingsController.to.settings.language;
  final defaultOpenAction = SettingsController.to.settings.defaultOpenAction;
  final openFileFilter = SettingsController.to.settings.openFileFilter;
  final playbackRepeatMode = SettingsController.to.settings.playbackRepeatMode;

  return [
    RpMenuItem(
      text: LocaleKeys.menuNavigate.tr,
      icon: Icons.explore,
      shortcut: 'F3',
      onTap: () => Get.dialog(const NavigatorDialog()),
    ),

    /// Open file
    RpMenuItem(
      text: LocaleKeys.menuOpenFile.tr,
      icon: Icons.file_open,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.tune,
          text: LocaleKeys.menuOpenFileFilter.tr,
          subMenuItems: [
            _openFileFilterItem(
              OpenFileFilter.supported,
              LocaleKeys.openFilterSupported.tr,
              openFileFilter,
            ),
            _openFileFilterItem(
              OpenFileFilter.video,
              LocaleKeys.openFilterVideo.tr,
              openFileFilter,
            ),
            _openFileFilterItem(
              OpenFileFilter.audio,
              LocaleKeys.openFilterAudio.tr,
              openFileFilter,
            ),
            _openFileFilterItem(
              OpenFileFilter.playlists,
              LocaleKeys.openFilterPlaylists.tr,
              openFileFilter,
            ),
            _openFileFilterItem(
              OpenFileFilter.all,
              LocaleKeys.openFilterAll.tr,
              openFileFilter,
            ),
          ],
        ),
        RpMenuItem(
          icon: Icons.file_open,
          text: LocaleKeys.menuOpenFile.tr,
          shortcut: 'Ctrl+O',
          onTap: ControlsController.to.open,
        ),
        RpMenuItem(
          icon: Icons.keyboard,
          text: LocaleKeys.menuDefaultOpenAction.tr,
          shortcut: 'F12',
          subMenuItems: [
            _defaultOpenActionItem(
              DefaultOpenAction.files,
              LocaleKeys.menuDefaultOpenFiles.tr,
              defaultOpenAction,
            ),
            _defaultOpenActionItem(
              DefaultOpenAction.url,
              LocaleKeys.menuDefaultOpenUrl.tr,
              defaultOpenAction,
            ),
            _defaultOpenActionItem(
              DefaultOpenAction.folder,
              LocaleKeys.menuDefaultOpenFolder.tr,
              defaultOpenAction,
            ),
            _defaultOpenActionItem(
              DefaultOpenAction.navigator,
              LocaleKeys.menuDefaultOpenNavigator.tr,
              defaultOpenAction,
            ),
          ],
        ),
        RpMenuItem(
          icon: Icons.link,
          text: LocaleKeys.menuOpenUrl.tr,
          shortcut: 'Ctrl+U',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              OpenUrlDialog.show(context);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.folder_open,
          text: LocaleKeys.menuOpenFolder.tr,
          shortcut: 'F2',
          onTap: ControlsController.to.openFolder,
        ),
        RpMenuItem(
          icon: Icons.cloud,
          text: LocaleKeys.menuOpenRemote.tr,
          shortcut: 'Alt+F12',
          onTap: PlaylistController.to.showAddRemoteNavigatorModal,
        ),
        RpMenuItem(
          icon: Icons.live_tv,
          text: LocaleKeys.menuOpenIptv.tr,
          onTap: () {
            final context = Get.context;
            if (context != null) IptvDialog.show(context);
          },
        ),
        RpMenuItem(
          icon: Icons.videocam,
          text: LocaleKeys.menuOpenVideoDevice.tr,
          shortcut: 'Ctrl+J',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxMediaInputDialog.showVideoDevices(
                context,
                analogTuner: false,
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.live_tv,
          text: LocaleKeys.menuOpenAnalogTv.tr,
          shortcut: 'Ctrl+W',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxMediaInputDialog.showVideoDevices(
                context,
                analogTuner: true,
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.live_tv,
          text: LocaleKeys.menuOpenDigitalTv.tr,
          shortcut: 'Ctrl+K',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxDvbDialog.show(context);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.settings_input_component,
          text: LocaleKeys.linuxDeviceSettings.tr,
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxMediaInputDialog.showDeviceSettings(context);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.disc_full,
          text: LocaleKeys.menuOpenDvd.tr,
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxMediaInputDialog.showOpticalDisc(context, bluRay: false);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.album,
          text: LocaleKeys.menuOpenBluRay.tr,
          shortcut: 'Ctrl+Alt+D',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              LinuxMediaInputDialog.showOpticalDisc(context, bluRay: true);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.folder_open,
          text: LocaleKeys.menuOpenDiscFolder.tr,
          onTap: () async {
            try {
              await ControlsController.to.openLinuxDiscFolder();
            } catch (error) {
              RpSnackbar.error(
                message: LocaleKeys.linuxMediaInputFailed
                    .trParams({'error': error.toString()}),
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.album,
          text: LocaleKeys.menuOpenDvdIso.tr,
          onTap: () async {
            try {
              await ControlsController.to.openLinuxDiscImage(bluRay: false);
            } catch (error) {
              RpSnackbar.error(
                message: LocaleKeys.linuxMediaInputFailed
                    .trParams({'error': error.toString()}),
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.album,
          text: LocaleKeys.menuOpenBluRayIso.tr,
          onTap: () async {
            try {
              await ControlsController.to.openLinuxDiscImage(bluRay: true);
            } catch (error) {
              RpSnackbar.error(
                message: LocaleKeys.linuxMediaInputFailed
                    .trParams({'error': error.toString()}),
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.video_file,
          text: LocaleKeys.menuOpenDvdFiles.tr,
          onTap: () async {
            try {
              await ControlsController.to.openLinuxDiscFile(bluRay: false);
            } catch (error) {
              RpSnackbar.error(
                message: LocaleKeys.linuxMediaInputFailed
                    .trParams({'error': error.toString()}),
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.playlist_play,
          text: LocaleKeys.menuOpenBluRayFiles.tr,
          onTap: () async {
            try {
              await ControlsController.to.openLinuxDiscFile(bluRay: true);
            } catch (error) {
              RpSnackbar.error(
                message: LocaleKeys.linuxMediaInputFailed
                    .trParams({'error': error.toString()}),
              );
            }
          },
        ),
        RpMenuItem(
          icon: Icons.content_paste,
          text: LocaleKeys.menuOpenClipboard.tr,
          shortcut: 'Ctrl+V',
          onTap: ControlsController.to.openFromClipboard,
        ),
        RpMenuItem(
          icon: Icons.photo_camera,
          text: LocaleKeys.menuOpenScreenCapture.tr,
          shortcut: 'Ctrl+S',
          onTap: ToolsController.to.captureFullScreen,
        ),
        RpMenuItem(
          icon: Icons.subtitles,
          text: LocaleKeys.menuLoadSubtitle.tr,
          shortcut: 'Alt+O',
          onTap: SubtitleController.to.loadSubtitle,
        ),
        RpMenuItem(
          icon: Icons.merge_type,
          text: LocaleKeys.menuCombineSubtitle.tr,
          onTap: SubtitleController.to.combineSubtitles,
        ),
        RpMenuItem(
          icon: Icons.refresh,
          text: LocaleKeys.menuReloadSubtitle.tr,
          shortcut: 'Ctrl+Alt+Y',
          onTap: SubtitleController.to.reloadSubtitle,
        ),
        RpMenuItem(
          icon: Icons.audio_file,
          text: LocaleKeys.menuLoadExternalAudio.tr,
          onTap: AudioTrackController.to.loadExternalAudio,
        ),
        RpMenuItem(
          icon: Icons.replay,
          text: LocaleKeys.menuReopenCurrentItem.tr,
          shortcut: 'Ctrl+Y',
          onTap: ControlsController.to.reopenCurrentItem,
        ),
      ],
    ),

    /// Album/Favorites
    RpMenuItem(
      text: LocaleKeys.menuAlbumFavorites.tr,
      icon: Icons.favorite_border,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.add,
          text: LocaleKeys.menuAddCurrentItemToFavorites.tr,
          shortcut: 'Alt+Insert',
          onTap: AlbumController.to.addCurrentItemToFavorites,
        ),
        RpMenuItem(
          icon: Icons.create_new_folder,
          text: LocaleKeys.menuAddCurrentFolderToFavorites.tr,
          shortcut: 'Ctrl+Insert',
          onTap: AlbumController.to.addCurrentFolderToFavorites,
        ),
        RpMenuItem(
          icon: Icons.edit,
          text: LocaleKeys.menuEditFavorites.tr,
          onTap: () {
            Get.dialog(const EditFavoritesModal());
          },
        ),
      ],
    ),

    /// Tools
    RpMenuItem(
      text: LocaleKeys.menuTools.tr,
      icon: Icons.build,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.language,
          text: LocaleKeys.menuBrowserWindow.tr,
          shortcut: 'F9',
          onTap: () {
            final context = Get.context;
            if (context != null) {
              ToolsController.to.openBrowserWindow(context);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.photo_camera,
          text: LocaleKeys.menuCaptureFullScreen.tr,
          onTap: ToolsController.to.captureFullScreen,
        ),
        RpMenuItem(
          icon: Icons.crop,
          text: LocaleKeys.menuCaptureArea1.tr,
          onTap: ToolsController.to.captureArea1,
        ),
        RpMenuItem(
          icon: Icons.crop_square,
          text: LocaleKeys.menuCaptureArea2.tr,
          onTap: ToolsController.to.captureArea2,
        ),
        RpMenuItem(
          icon: Icons.select_all,
          text: LocaleKeys.menuSelectCaptureArea1.tr,
          shortcut: 'Ctrl+Alt+F1',
          onTap: () => ToolsController.to.selectCaptureArea(1),
        ),
        RpMenuItem(
          icon: Icons.select_all,
          text: LocaleKeys.menuSelectCaptureArea2.tr,
          shortcut: 'Ctrl+Alt+F2',
          onTap: () => ToolsController.to.selectCaptureArea(2),
        ),
        RpMenuItem(
          icon: Icons.picture_in_picture_alt,
          text: LocaleKeys.menuCapturePip.tr,
          onTap: ToolsController.to.capturePip,
        ),
        RpMenuItem(
          icon: SettingsController.to.settings.capturePipPrimaryArea == 1
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
          text: LocaleKeys.menuCapturePipArea1.tr,
          shortcut: 'Ctrl+Alt+F3',
          onTap: () => ToolsController.to.setCapturePipPrimaryArea(1),
        ),
        RpMenuItem(
          icon: SettingsController.to.settings.capturePipPrimaryArea == 2
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
          text: LocaleKeys.menuCapturePipArea2.tr,
          shortcut: 'Ctrl+Alt+F4',
          onTap: () => ToolsController.to.setCapturePipPrimaryArea(2),
        ),
        RpMenuItem(
          icon: Icons.settings,
          text: LocaleKeys.menuScreenCaptureSettings.tr,
          shortcut: 'Ctrl+Alt+F5',
          onTap: () {
            Get.dialog(const ScreenCaptureSettingsModal());
          },
        ),
      ],
    ),

    /// Close Playback
    RpMenuItem(
      text: LocaleKeys.menuClosePlayback.tr,
      icon: Icons.close,
      onTap: ControlsController.to.stop,
    ),

    /// Playback
    RpMenuItem(
      text: LocaleKeys.menuPlayback.tr,
      icon: Icons.play_circle_outline,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.play_arrow,
          text: LocaleKeys.menuPlayPauseVideo.tr,
          onTap: ControlsController.to.pauseOrPlay,
        ),
        RpMenuItem(
          icon: Icons.skip_previous,
          text: LocaleKeys.menuPreviousItem.tr,
          onTap: ControlsController.to.goPreviousItemInPlaylist,
        ),
        RpMenuItem(
          icon: Icons.skip_next,
          text: LocaleKeys.menuNextItem.tr,
          onTap: ControlsController.to.goNextItemInPlaylist,
        ),
        RpMenuItem(
          icon: Icons.skip_previous,
          text: LocaleKeys.playbackPreviousChapter.tr,
          onTap: () => VideoAndControlController.to.skipChapter(forward: false),
        ),
        RpMenuItem(
          icon: Icons.skip_next,
          text: LocaleKeys.playbackNextChapter.tr,
          onTap: () => VideoAndControlController.to.skipChapter(forward: true),
        ),
        RpMenuItem(
          icon: Icons.shuffle,
          text: LocaleKeys.menuShufflePlaylist.tr,
          onTap: () {
            AlbumContentController.to.shufflePlaylistContent();
          },
        ),
        RpMenuItem(
          icon: SettingsController.to.settings.shufflePlayback
              ? Icons.check
              : Icons.shuffle,
          text: LocaleKeys.playbackShuffleMode.tr,
          onTap: () => SettingsController.to.updateShufflePlayback(
            !SettingsController.to.settings.shufflePlayback,
          ),
        ),
        RpMenuItem(
          icon: Icons.repeat,
          text: LocaleKeys.playbackRepeatMode.tr,
          subMenuItems: [
            _playbackRepeatModeItem(
              PlaybackRepeatMode.off,
              LocaleKeys.playbackRepeatOff.tr,
              playbackRepeatMode,
            ),
            _playbackRepeatModeItem(
              PlaybackRepeatMode.playlist,
              LocaleKeys.playbackRepeatPlaylist.tr,
              playbackRepeatMode,
            ),
            _playbackRepeatModeItem(
              PlaybackRepeatMode.currentItem,
              LocaleKeys.playbackRepeatCurrentItem.tr,
              playbackRepeatMode,
            ),
          ],
        ),
        RpMenuItem(
          icon: Icons.settings,
          text: LocaleKeys.playbackSettingsTitle.tr,
          onTap: () => Get.dialog(const PlaybackSettingsModal()),
        ),
      ],
    ),

    /// Subtitles
    RpMenuItem(
      text: LocaleKeys.menuSubtitles.tr,
      icon: Icons.subtitles,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.add,
          text: LocaleKeys.menuAddSubtitle.tr,
          onTap: SubtitleController.to.loadSubtitle,
        ),
        RpMenuItem(
          icon: Icons.merge_type,
          text: LocaleKeys.menuCombineSubtitle.tr,
          onTap: SubtitleController.to.combineSubtitles,
        ),
        RpMenuItem(
          icon: Icons.remove,
          text: LocaleKeys.menuDisableSubtitle.tr,
          onTap: SubtitleController.to.disableSubtitle,
        ),
        RpMenuItem(
          icon: Icons.settings,
          text: LocaleKeys.menuSubtitleSettings.tr,
          onTap: () {
            Get.dialog(const SubtitleSettingsModal());
          },
        ),
      ],
    ),

    /// Audio
    RpMenuItem(
      text: LocaleKeys.menuAudio.tr,
      icon: Icons.audiotrack,
      subMenuItems:
          _buildAudioTrackMenu(availableAudioTracks, currentAudioTrack),
    ),

    /// Window Size
    RpMenuItem(
      text: LocaleKeys.menuWindowSize.tr,
      icon: Icons.aspect_ratio,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.minimize,
          text: LocaleKeys.menuMinimize.tr,
          onTap: WindowActionsController.to.minimizeWindow,
        ),
        RpMenuItem(
          icon: Icons.open_in_full,
          text: LocaleKeys.menuMaximizeRestore.tr,
          onTap: WindowActionsController.to.toggleWindowSize,
        ),
        RpMenuItem(
          icon: Icons.fullscreen,
          text: LocaleKeys.menuFullscreen.tr,
          onTap: WindowActionsController.to.toggleFullScreenWindow,
        ),
        RpMenuItem(
          icon: Icons.fullscreen_exit,
          text: LocaleKeys.menuExitFullscreen.tr,
          onTap: WindowActionsController.to.exitFullscreen,
        ),
      ],
    ),

    // Preferences submenu
    RpMenuItem(
      text: LocaleKeys.menuPreferences.tr,
      icon: Icons.settings,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.keyboard,
          text: LocaleKeys.menuKeyboardBindings.tr,
          onTap: () {
            Get.dialog(const KeyboardBindingsModal());
          },
        ),
        RpMenuItem(
          text: LocaleKeys.menuDoubleClickAction.tr,
          icon: Icons.mouse,
          subMenuItems: [
            RpMenuItem(
              icon: SettingsController.to.settings.doubleClickAction ==
                      DoubleClickAction.toggleWindowSize
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuMaximizeMinimizeWindow.tr,
              onTap: () async {
                await SettingsController.to.updateDoubleClickAction(
                  DoubleClickAction.toggleWindowSize,
                );
              },
            ),
            RpMenuItem(
              icon: SettingsController.to.settings.doubleClickAction ==
                      DoubleClickAction.playPause
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuPlayPauseVideo.tr,
              onTap: () async {
                await SettingsController.to.updateDoubleClickAction(
                  DoubleClickAction.playPause,
                );
              },
            ),
          ],
        ),
        RpMenuItem(
          text: LocaleKeys.menuLanguage.tr,
          icon: Icons.language,
          subMenuItems: [
            for (final language in AppLanguage.values)
              RpMenuItem(
                icon: currentLanguage == language ? Icons.check : null,
                text: language.displayName,
                onTap: () async {
                  await SettingsController.to.updateLanguage(language);
                },
              ),
          ],
        ),
        RpMenuItem(
          text: LocaleKeys.menuPlaybackBackend.tr,
          icon: Icons.memory,
          subMenuItems: [
            for (final backend in PlaybackBackendKind.values)
              RpMenuItem(
                icon: SettingsController.to.settings.playbackBackend == backend
                    ? Icons.check
                    : null,
                text: _playbackBackendName(backend),
                onTap: () async {
                  if (SettingsController.to.settings.playbackBackend !=
                      backend) {
                    await ControlsController.to.stop();
                  }
                  await SettingsController.to.updatePlaybackBackend(backend);
                  await NativePlaybackBackendController.to.setBackend(backend);
                },
              ),
          ],
        ),
        RpMenuItem(
          icon: Icons.fast_forward,
          text: LocaleKeys.menuSeekIntervals.tr,
          onTap: () {
            final context = Get.context;
            if (context != null) {
              SeekSettingsModal.show(context);
            }
          },
        ),
        RpMenuItem(
          text: LocaleKeys.menuWhenPlaylistEnds.tr,
          icon: Icons.playlist_remove,
          subMenuItems: [
            RpMenuItem(
              icon: SettingsController.to.settings.playlistEndBehavior ==
                      PlaylistEndBehavior.showHomeScreen
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuShowHomeScreen.tr,
              onTap: () async {
                await SettingsController.to.updatePlaylistEndBehavior(
                  PlaylistEndBehavior.showHomeScreen,
                );
                RpSnackbar.success(
                  title: LocaleKeys.snackPlaylistEndBehaviorUpdated.tr,
                  message: LocaleKeys.snackPlaylistEndHomeMsg.tr,
                );
              },
            ),
            RpMenuItem(
              icon: SettingsController.to.settings.playlistEndBehavior ==
                      PlaylistEndBehavior.shutdown
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuShutdownApplication.tr,
              onTap: () async {
                await SettingsController.to.updatePlaylistEndBehavior(
                  PlaylistEndBehavior.shutdown,
                );
                RpSnackbar.success(
                  title: LocaleKeys.snackPlaylistEndBehaviorUpdated.tr,
                  message: LocaleKeys.snackPlaylistEndShutdownMsg.tr,
                );
              },
            ),
          ],
        ),
      ],
    ),

    /// Playlist
    RpMenuItem(
      text: LocaleKeys.menuPlaylist.tr,
      icon: Icons.playlist_play,
      subMenuItems: [
        /// Playlist Type submenu
        RpMenuItem(
          text: LocaleKeys.menuPlaylistType.tr,
          icon: Icons.featured_play_list,
          subMenuItems: [
            RpMenuItem(
              icon: currentType == PlaylistType.defaultPlaylistType
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuDefault.tr,
              onTap: () => PlaylistTypeController.to
                  .changePlaylistType(PlaylistType.defaultPlaylistType),
            ),
            RpMenuItem(
              icon: currentType == PlaylistType.potPlayerPlaylistType
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuPotPlayer.tr,
              onTap: () => PlaylistTypeController.to
                  .changePlaylistType(PlaylistType.potPlayerPlaylistType),
            ),
          ],
        ),

        /// Control Panel
        RpMenuItem(
          text: LocaleKeys.menuControlPanel.tr,
          icon: Icons.tune,
          onTap: () {
            Get.dialog(const ControlPanelModal());
          },
        ),

        /// Playback/System Info
        RpMenuItem(
          text: LocaleKeys.menuPlaybackSystemInfo.tr,
          icon: Icons.info_outline,
          onTap: () {
            Get.dialog(const PlaybackSystemInfoDialog());
          },
        ),

        /// Shuffle Playlist
        RpMenuItem(
          icon: Icons.shuffle,
          text: LocaleKeys.menuShufflePlaylist.tr,
          onTap: () {
            Get.find<AlbumContentController>().shufflePlaylistContent();
            RpSnackbar.success(
              title: LocaleKeys.snackPlaylistShuffled.tr,
              message: LocaleKeys.snackPlaylistShuffledMsg.tr,
            );
          },
        ),

        /// Playlist Load Behavior submenu
        RpMenuItem(
          text: LocaleKeys.menuWhenLoadingFiles.tr,
          icon: Icons.playlist_add,
          subMenuItems: [
            RpMenuItem(
              icon: SettingsController.to.settings.playlistLoadBehavior ==
                      PlaylistLoadBehavior.clearAndReplace
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuClearAndReplacePlaylist.tr,
              onTap: () async {
                await SettingsController.to.updatePlaylistLoadBehavior(
                  PlaylistLoadBehavior.clearAndReplace,
                );
                RpSnackbar.success(
                  title: LocaleKeys.snackPlaylistBehaviorUpdated.tr,
                  message: LocaleKeys.snackPlaylistLoadClearMsg.tr,
                );
              },
            ),
            RpMenuItem(
              icon: SettingsController.to.settings.playlistLoadBehavior ==
                      PlaylistLoadBehavior.appendToExisting
                  ? Icons.check
                  : null,
              text: LocaleKeys.menuAppendToExistingPlaylist.tr,
              onTap: () async {
                await SettingsController.to.updatePlaylistLoadBehavior(
                  PlaylistLoadBehavior.appendToExisting,
                );
                RpSnackbar.success(
                  title: LocaleKeys.snackPlaylistBehaviorUpdated.tr,
                  message: LocaleKeys.snackPlaylistLoadAppendMsg.tr,
                );
              },
            ),
          ],
        ),
      ],
    ),

    /// Bookmarks
    RpMenuItem(
      text: LocaleKeys.menuBookmarks.tr,
      icon: Icons.bookmark,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.bookmark_add,
          text: LocaleKeys.menuAddBookmark.tr,
          onTap: () async {
            await BookmarkController.to.addBookmark();
          },
        ),
        RpMenuItem(
          icon: Icons.bookmark_border,
          text: LocaleKeys.menuShowBookmarks.tr,
          onTap: () {
            BookmarkController.to.toggleBookmarkOverlay();
          },
        ),
        RpMenuItem(
          icon: Icons.skip_next,
          text: LocaleKeys.menuNextBookmark.tr,
          onTap: () async {
            await BookmarkController.to.jumpToNextBookmark();
          },
        ),
        RpMenuItem(
          icon: Icons.skip_previous,
          text: LocaleKeys.menuPreviousBookmark.tr,
          onTap: () async {
            await BookmarkController.to.jumpToPreviousBookmark();
          },
        ),
        RpMenuItem(
          icon: Icons.clear_all,
          text: LocaleKeys.menuClearAllBookmarks.tr,
          onTap: () {
            final video = VideoAndControlController.to.currentVideo.value;
            if (video != null) {
              // Show confirmation dialog before clearing
              Get.dialog(
                Builder(
                  builder: (context) => AlertDialog(
                    backgroundColor: RpColors.gray_900,
                    title: Text(
                      LocaleKeys.dialogClearAllBookmarksTitle.tr,
                      style: const TextStyle(color: RpColors.white),
                    ),
                    content: Text(
                      LocaleKeys.dialogClearAllBookmarksMessage.tr,
                      style: const TextStyle(color: RpColors.white_300),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(LocaleKeys.cancel.tr),
                      ),
                      TextButton(
                        onPressed: () {
                          BookmarkController.to
                              .clearBookmarksForVideo(video.location);
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          LocaleKeys.clearAll.tr,
                          style: const TextStyle(color: RpColors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else {
              RpSnackbar.warning(message: LocaleKeys.noVideoPlaying.tr);
            }
          },
        ),
      ],
    ),

    /// A-B Loop Segments
    RpMenuItem(
      text: LocaleKeys.menuAbLoopSegments.tr,
      icon: Icons.repeat,
      subMenuItems: [
        RpMenuItem(
          icon: Icons.add,
          text: LocaleKeys.menuAddSegmentAtCurrentPosition.tr,
          onTap: () async {
            ABLoopController.to.addSegmentAtCurrentPosition();
          },
        ),
        RpMenuItem(
          icon: Icons.list,
          text: LocaleKeys.menuShowSegments.tr,
          onTap: () {
            ABLoopController.to.toggleOverlay();
          },
        ),
        RpMenuItem(
          icon: Icons.play_circle,
          text: LocaleKeys.menuStartStopABLoopPlayback.tr,
          onTap: () {
            ABLoopController.to.toggleABLoopPlayback();
          },
        ),
        RpMenuItem(
          icon: Icons.skip_next,
          text: LocaleKeys.menuNextSegment.tr,
          onTap: () async {
            await ABLoopController.to.jumpToNextSegment();
          },
        ),
        RpMenuItem(
          icon: Icons.skip_previous,
          text: LocaleKeys.menuPreviousSegment.tr,
          onTap: () async {
            await ABLoopController.to.jumpToPreviousSegment();
          },
        ),
        RpMenuItem(
          icon: Icons.file_upload,
          text: LocaleKeys.menuImportPBF.tr,
          onTap: () async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.custom,
              allowedExtensions: ['pbf'],
            );
            if (result != null && result.files.single.path != null) {
              await ABLoopController.to
                  .importFromPBF(result.files.single.path!);
            }
          },
        ),
        RpMenuItem(
          icon: Icons.file_download,
          text: LocaleKeys.menuExportPBF.tr,
          onTap: () async {
            await ABLoopController.to.exportToPBF();
          },
        ),
        RpMenuItem(
          icon: Icons.clear_all,
          text: LocaleKeys.menuClearAllSegments.tr,
          onTap: () {
            final segments = ABLoopController.to.segments;
            if (segments.isEmpty) {
              RpSnackbar.info(message: LocaleKeys.noSegmentsToClear.tr);
              return;
            }

            // Show confirmation dialog
            Get.dialog(
              Builder(
                builder: (context) => AlertDialog(
                  backgroundColor: RpColors.gray_900,
                  title: Text(
                    LocaleKeys.dialogClearAllSegmentsTitle.tr,
                    style: const TextStyle(color: RpColors.white),
                  ),
                  content: Text(
                    LocaleKeys.dialogClearAllSegmentsMessage.tr,
                    style: const TextStyle(color: RpColors.white_300),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(LocaleKeys.cancel.tr),
                    ),
                    TextButton(
                      onPressed: () {
                        ABLoopController.to.clearSegments();
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        LocaleKeys.clearAll.tr,
                        style: const TextStyle(color: RpColors.red),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    ),

    /// About
    RpMenuItem(
      text: LocaleKeys.menuAbout.tr,
      icon: Icons.info_outline,
      onTap: () {
        Get.dialog(const RpAboutDialog());
      },
    ),

    /// Exit
    RpMenuItem(
      text: LocaleKeys.menuExit.tr,
      icon: Icons.exit_to_app,
      onTap: () {
        WindowActionsController.to.closeWindow();
      },
    ),
  ];
}

RpMenuItem _openFileFilterItem(
  OpenFileFilter filter,
  String label,
  OpenFileFilter selectedFilter,
) {
  final selected = filter == selectedFilter;
  return RpMenuItem(
    text: selected ? '$label (${LocaleKeys.openOptionSelected.tr})' : label,
    onTap: () => SettingsController.to.updateOpenFileFilter(filter),
  );
}

RpMenuItem _defaultOpenActionItem(
  DefaultOpenAction action,
  String label,
  DefaultOpenAction selectedAction,
) {
  final selected = action == selectedAction;
  return RpMenuItem(
    text: selected ? '$label (${LocaleKeys.openOptionSelected.tr})' : label,
    onTap: () => SettingsController.to.updateDefaultOpenAction(action),
  );
}

String _playbackBackendName(PlaybackBackendKind backend) {
  switch (backend) {
    case PlaybackBackendKind.mpv:
      return 'mpv';
    case PlaybackBackendKind.gstreamer:
      return 'GStreamer';
    case PlaybackBackendKind.vlc:
      return 'VLC';
  }
}

RpMenuItem _playbackRepeatModeItem(
  PlaybackRepeatMode mode,
  String text,
  PlaybackRepeatMode currentMode,
) {
  return RpMenuItem(
    icon: mode == currentMode ? Icons.check : null,
    text: text,
    onTap: () => SettingsController.to.updatePlaybackRepeatMode(mode),
  );
}

List<RpMenuItem> _buildAudioTrackMenu(
    List<AudioTrack> availableAudioTracks, AudioTrack? currentAudioTrack) {
  List<RpMenuItem> audioMenuItems = [];
  // If no tracks are available, show a message
  if (availableAudioTracks.isEmpty) {
    audioMenuItems.add(
      RpMenuItem(
        icon: null,
        text: LocaleKeys.menuNoAdditionalTracks.tr,
        enabled: false,
        onTap: () {},
      ),
    );
    return audioMenuItems;
  }

  // Add all available audio tracks
  for (int i = 0; i < availableAudioTracks.length; i++) {
    final track = availableAudioTracks[i];
    final isSelected = currentAudioTrack?.id == track.id;
    final displayName = AudioTrackController.to.getAudioTrackDisplayName(track);

    audioMenuItems.add(
      RpMenuItem(
        icon: isSelected ? Icons.check : null,
        text: displayName,
        onTap: () async {
          try {
            await AudioTrackController.to.selectAudioTrack(track);
          } catch (e) {
            //do nothing
          }
        },
      ),
    );
  }

  return audioMenuItems;
}

ContextMenu createContextMenu() {
  return ContextMenu(
    entries: convertToContextMenuEntries(defaultMenuData),
    boxDecoration: const BoxDecoration(
      color: RpColors.gray_800,
      borderRadius: BorderRadius.zero,
    ),
    padding: EdgeInsets.zero,
  );
}

List<ContextMenuEntry> convertToContextMenuEntries(List<RpMenuItem> items) {
  return items.map((item) {
    if (item.hasSubMenu) {
      return MenuItem.submenu(
        label: item.text,
        icon: item.icon,
        items: convertToContextMenuEntries(item.subMenuItems!),
      );
    } else {
      return MenuItem(
        label: item.text,
        icon: item.icon,
        enabled: item.enabled,
        value: item.text,
        onSelected: item.onTap ?? () {},
      );
    }
  }).toList();
}
