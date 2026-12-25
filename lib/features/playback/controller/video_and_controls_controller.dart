import 'dart:async';
import 'dart:io';

import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:rein_player/common/widgets/rp_snackbar.dart';
import 'package:rein_player/core/playback_backend.dart';
import 'package:rein_player/features/developer/controller/developer_log_controller.dart';
import 'package:rein_player/features/playback/controller/ab_loop_controller.dart';
import 'package:rein_player/features/playback/controller/bookmark_controller.dart';
import 'package:rein_player/features/playback/controller/playback_repeat_policy.dart';
import 'package:rein_player/features/playback/controller/playback_shuffle_queue.dart';
import 'package:rein_player/features/playback/controller/playback_skip_policy.dart';
import 'package:rein_player/features/playback/controller/subtitle_controller.dart';
import 'package:rein_player/features/playback/controller/native_playback_backend_controller.dart';
import 'package:rein_player/features/playback/controller/volume_controller.dart';
import 'package:rein_player/features/playback/controller/video_processing_controller.dart';
import 'package:rein_player/features/playback/controller/playback_speed_controller.dart';
import 'package:rein_player/features/playback/models/video_audio_item.dart';
import 'package:rein_player/features/player_frame/controller/window_actions_controller.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/album_controller.dart';
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/settings/controller/settings_controller.dart';
import 'package:rein_player/utils/constants/rp_enums.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/device/rp_device_utils.dart';
import 'package:rein_player/utils/extensions/media_extensions.dart';
import 'package:rein_player/utils/helpers/media_helper.dart';
import 'package:rein_player/utils/local_storage/rp_local_storage.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import '../../../core/video_player.dart';
import '../../../utils/constants/rp_sizes.dart';
import 'controls_controller.dart';

class VideoAndControlController extends GetxController {
  static VideoAndControlController get to => Get.find();

  final storage = RpLocalStorage();

  final isVideoPlaying = false.obs;
  final isVideoCompleted = false.obs;
  final isFullScreenMode = false.obs;
  Rx<String> currentVideoUrl = "".obs;
  Rx<VideoOrAudioItem?> currentVideo = Rx<VideoOrAudioItem?>(null);

  Rx<double> videoAndControlScreenSize =
      RpSizes.minWindowAndControlScreenSize.obs;

  Player player = VideoPlayer.getInstance.player;
  late final videoPlayerController = VideoController(player);
  RxDouble reloadPlayerView = 0.0.obs;

  Timer? _positionSaveTimer;
  StreamSubscription<int>? _transitionSubscription;
  final PlaybackShuffleQueue _shuffleQueue = PlaybackShuffleQueue();
  PlaylistItem? _preparedSeamlessNextItem;
  bool _hasPreparedNextSelection = false;
  int _lastNativeTransitionCount = 0;

  @override
  void dispose() async {
    await _stopPositionSaver();
    await _transitionSubscription?.cancel();
    super.dispose();
    await videoPlayerController.player.dispose();
    videoPlayerController.player.dispose();
  }

  // Load saved position for a video
  int? _getSavedPosition(String videoPath) {
    try {
      if (!AlbumController.to.shouldRememberPlaybackPositions()) {
        return null;
      }
      final positions =
          storage.readData<Map>(RpKeysConstants.videoPositionsKey);
      if (positions == null) return null;

      final position = positions[videoPath];
      return position != null ? position['position'] as int : null;
    } catch (e) {
      return null;
    }
  }

  // Save current position to storage
  Future<void> _saveCurrentPosition() async {
    try {
      if (!AlbumController.to.shouldRememberPlaybackPositions()) {
        return;
      }
      final video = currentVideo.value;
      final position = ControlsController.to.videoPosition.value;

      if (video == null || position == null) return;
      // Don't save if <5 seconds
      if (position.inSeconds < 5) return;

      final duration = ControlsController.to.videoDuration.value;
      if (duration != null && position.inSeconds > duration.inSeconds - 10) {
        // Don't save if within 10 seconds of end (video completed)
        return;
      }

      final positions =
          storage.readData<Map>(RpKeysConstants.videoPositionsKey) ?? {};
      positions[video.location] = {
        'position': position.inSeconds,
        'lastWatched': DateTime.now().toIso8601String(),
      };

      await storage.saveData(RpKeysConstants.videoPositionsKey, positions);
    } catch (e) {
      // do nothing
    }
  }

  // Start periodic position saving
  void _startPositionSaver() {
    _positionSaveTimer?.cancel();
    _positionSaveTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _saveCurrentPosition(),
    );
  }

  // Stop and save position
  Future<void> _stopPositionSaver() async {
    _positionSaveTimer?.cancel();
    await _saveCurrentPosition();
  }

  /// load media file from url
  Future<void> loadVideoFromUrl(VideoOrAudioItem media,
      {bool play = true, bool saveCurrentPosition = true}) async {
    await ControlsController.to.releaseDiscImageForPlayback(media.location);
    // Save position of previous video before switching
    if (saveCurrentPosition) await _saveCurrentPosition();
    _preparedSeamlessNextItem = null;
    _hasPreparedNextSelection = false;

    // if (currentVideo.value?.location == media.location) return;
    currentVideoUrl.value = media.location;
    currentVideo.value = media;
    ControlsController.to.resetVideoProgress();

    // Load bookmarks for new video
    BookmarkController.to.loadBookmarksForVideo(media.location);

    // Auto-load PBF file if exists
    await ABLoopController.to.autoLoadPBFForVideo(media.location);

    VolumeController.to.currentVolume.value =
        VolumeController.to.currentVolume.value == 0
            ? RpSizes.defaultVolume
            : VolumeController.to.currentVolume.value;

    final windowSize = await RpDeviceUtils.getWindowFrameSize();
    if (windowSize.height == RpSizes.initialAppWindowSize.height &&
        windowSize.width == RpSizes.initialAppWindowSize.width) {
      await RpDeviceUtils.setWindowFrameSize(
          RpSizes.initialVideoLoadedAppWidowSize);
    }

    /// Add media streams to gather info
    addMediaStreamsForInfo();
    final playbackBackend = SettingsController.to.settings.playbackBackend;
    await NativePlaybackBackendController.to.setBackend(playbackBackend);
    if (playbackBackend == PlaybackBackendKind.mpv) {
      await videoPlayerController.player.open(
        Media(media.playbackLocation ?? media.location),
      );
    } else {
      await NativePlaybackBackendController.to.open(
        media.playbackLocation ?? media.location,
        sourceDevice: media.sourceDevice,
      );
    }
    if (Get.isRegistered<VideoProcessingController>()) {
      await VideoProcessingController.to.applyToActiveBackend();
    }
    if (playbackBackend != PlaybackBackendKind.mpv) {
      await NativePlaybackBackendController.to
          .setRate(PlaybackSpeedController.to.currentSpeed.value);
    }
    await VolumeController.to.ensureVolume();

    // Restore saved position (wait a bit for player to be ready)
    final savedPosition = _getSavedPosition(media.location);
    if (savedPosition != null && savedPosition > 5) {
      // Small delay to ensure player is ready
      await Future.delayed(const Duration(milliseconds: 100));
      if (playbackBackend == PlaybackBackendKind.mpv) {
        await videoPlayerController.player
            .seek(Duration(seconds: savedPosition));
      } else {
        await NativePlaybackBackendController.to.seek(savedPosition.toDouble());
      }
    } else {
      final introSeconds = SettingsController.to.settings.skipIntroSeconds;
      if (introSeconds > 0) {
        final duration = ControlsController.to.videoDuration.value;
        final requestedPosition = Duration(seconds: introSeconds);
        final maximumPosition = duration == null
            ? requestedPosition
            : duration - const Duration(seconds: 1);
        final introPosition = requestedPosition <= maximumPosition
            ? requestedPosition
            : maximumPosition;
        if (introPosition > Duration.zero) {
          if (playbackBackend == PlaybackBackendKind.mpv) {
            await videoPlayerController.player.seek(introPosition);
          } else {
            await NativePlaybackBackendController.to
                .seek(introPosition.inMilliseconds / 1000);
          }
        }
      }
    }

    if (!SubtitleController.to.isSubtitleEnabled.value) {
      await SubtitleController.to.disableSubtitle();
    }

    if (play) {
      if (playbackBackend == PlaybackBackendKind.mpv) {
        await videoPlayerController.player.play();
      } else {
        await NativePlaybackBackendController.to.play();
      }
    } else {
      if (playbackBackend == PlaybackBackendKind.mpv) {
        await videoPlayerController.player.pause();
      } else {
        await NativePlaybackBackendController.to.pause();
      }
    }

    await _prepareSeamlessNext();

    // Start saving position periodically
    _startPositionSaver();
  }

  void addMediaStreamsForInfo() {
    final playbackBackend = SettingsController.to.settings.playbackBackend;
    if (playbackBackend != PlaybackBackendKind.mpv) {
      final nativeController = NativePlaybackBackendController.to;
      _lastNativeTransitionCount = nativeController.transitionCount.value;
      _transitionSubscription ??=
          nativeController.transitionCount.listen(_handleNativeTransition);
      nativeController.isPlaying.listen((playing) {
        isVideoPlaying.value = playing;
      });
      nativeController.duration.listen((duration) {
        ControlsController.to.videoDuration.value = duration;
      });
      nativeController.position.listen((position) {
        ControlsController.to.videoPosition.value = position;
        ControlsController.to.updateProgressFromPosition();
        if (position != null) _handleOutroSkip(position);
      });
      nativeController.completed.listen((completed) async {
        if (completed) {
          await _handlePlaybackCompleted();
        }
      });
      return;
    }

    /// playing listener
    player.stream.playing.listen((playing) {
      isVideoPlaying.value = playing;
    });

    /// duration listener
    player.stream.duration.listen((duration) {
      ControlsController.to.videoDuration.value = duration;
    });

    /// current video position listener
    player.stream.position.listen((position) {
      ControlsController.to.videoPosition.value = position;
      ControlsController.to.updateProgressFromPosition();
      _handleOutroSkip(position);
    });

    /// current video completion status
    player.stream.completed.listen((isCompleted) async {
      if (isCompleted && !isVideoCompleted.value) {
        await _handlePlaybackCompleted();
      }
    });
  }

  Future<void> skipChapter({required bool forward}) async {
    if (currentVideo.value == null) return;
    final backend = SettingsController.to.settings.playbackBackend;
    if (backend == PlaybackBackendKind.mpv) {
      final platform = player.platform;
      if (platform is! NativePlayer) {
        throw UnsupportedError('Chapter navigation is unavailable.');
      }
      final chapterCount =
          int.tryParse(await platform.getProperty('chapter-list/count'));
      final currentChapter =
          int.tryParse(await platform.getProperty('chapter'));
      if (chapterCount == null ||
          chapterCount < 2 ||
          currentChapter == null ||
          (forward && currentChapter >= chapterCount - 1) ||
          (!forward && currentChapter <= 0)) {
        RpSnackbar.error(message: LocaleKeys.playbackChapterUnavailable.tr);
        return;
      }
      await platform.command(['add', 'chapter', forward ? '1' : '-1']);
      return;
    }

    final skipped =
        await NativePlaybackBackendController.to.skipChapter(forward: forward);
    if (!skipped) {
      RpSnackbar.error(message: LocaleKeys.playbackChapterUnavailable.tr);
    }
  }

  Future<void> refreshSeamlessQueue() => _prepareSeamlessNext();

  Future<void> _prepareSeamlessNext() async {
    final settings = SettingsController.to.settings;
    final nativeController = NativePlaybackBackendController.to;
    if (settings.playbackBackend != PlaybackBackendKind.gstreamer ||
        !nativeController.hasOpenedMedia) {
      _preparedSeamlessNextItem = null;
      _hasPreparedNextSelection = false;
      return;
    }
    if (!settings.seamlessPlayback) {
      await nativeController.setNextMedia(null);
      return;
    }

    final currentIndex =
        AlbumContentController.to.getIndexOfCurrentItemInPlaylist();
    if (currentIndex < 0) {
      _preparedSeamlessNextItem = null;
      _hasPreparedNextSelection = false;
      await nativeController.setNextMedia(null);
      return;
    }

    final nextIndex = _chooseNextPlaylistIndex(currentIndex);
    final nextItem = nextIndex == null
        ? null
        : AlbumContentController.to.currentContent[nextIndex];
    _preparedSeamlessNextItem = nextItem;
    _hasPreparedNextSelection = true;
    final nextMedia = nextItem?.toVideoOrAudioItem();
    final location = nextMedia?.playbackLocation ?? nextMedia?.location;
    await nativeController.setNextMedia(location);
  }

  int? _chooseNextPlaylistIndex(int currentIndex) {
    final settings = SettingsController.to.settings;
    final playlist = AlbumContentController.to;
    return settings.shufflePlayback
        ? _shuffleQueue.nextIndex(
            itemLocations:
                playlist.currentContent.map((item) => item.location).toList(),
            currentIndex: currentIndex,
            repeatPlaylist:
                settings.playbackRepeatMode == PlaybackRepeatMode.playlist,
          )
        : nextPlaybackIndex(
            repeatMode: settings.playbackRepeatMode,
            currentIndex: currentIndex,
            itemCount: playlist.currentContent.length,
          );
  }

  void _handleNativeTransition(int count) {
    if (count <= _lastNativeTransitionCount) return;
    _lastNativeTransitionCount = count;
    final nextItem = _preparedSeamlessNextItem;
    if (nextItem != null) unawaited(_adoptSeamlessNextItem(nextItem));
  }

  Future<void> _adoptSeamlessNextItem(PlaylistItem nextItem) async {
    final previousVideo = currentVideo.value;
    if (previousVideo != null) {
      final positions =
          storage.readData<Map>(RpKeysConstants.videoPositionsKey) ?? {};
      positions.remove(previousVideo.location);
      await storage.saveData(RpKeysConstants.videoPositionsKey, positions);
    }

    _preparedSeamlessNextItem = null;
    _hasPreparedNextSelection = false;
    final media = nextItem.toVideoOrAudioItem();
    currentVideoUrl.value = media.location;
    currentVideo.value = media;
    ControlsController.to.resetVideoProgress();
    BookmarkController.to.loadBookmarksForVideo(media.location);
    await ABLoopController.to.autoLoadPBFForVideo(media.location);
    AlbumController.to.updateAlbumCurrentItemToPlay(nextItem.location);
    await AlbumController.to.dumpAllAlbumsToStorage();
    await _prepareSeamlessNext();
  }

  Future<void> _handlePlaybackCompleted() async {
    if (isVideoCompleted.value) return;
    isVideoCompleted.value = true;

    final video = currentVideo.value;
    if (video != null) {
      final positions =
          storage.readData<Map>(RpKeysConstants.videoPositionsKey) ?? {};
      positions.remove(video.location);
      await storage.saveData(RpKeysConstants.videoPositionsKey, positions);
    }

    final settings = SettingsController.to.settings;
    final repeatMode = settings.playbackRepeatMode;
    if (repeatMode == PlaybackRepeatMode.currentItem && video != null) {
      await loadVideoFromUrl(video, saveCurrentPosition: false);
    } else {
      final playlist = AlbumContentController.to;
      final currentVideoIndex = playlist.getIndexOfCurrentItemInPlaylist();
      final preparedItem = _preparedSeamlessNextItem;
      final hadPreparedSelection = _hasPreparedNextSelection;
      _preparedSeamlessNextItem = null;
      _hasPreparedNextSelection = false;
      var nextIndex = hadPreparedSelection
          ? preparedItem == null
              ? null
              : playlist.currentContent.indexOf(preparedItem)
          : _chooseNextPlaylistIndex(currentVideoIndex);
      if (hadPreparedSelection &&
          preparedItem != null &&
          (nextIndex == null || nextIndex < 0)) {
        nextIndex = _chooseNextPlaylistIndex(currentVideoIndex);
      }

      if (nextIndex != null && nextIndex >= 0) {
        final nextItem = preparedItem != null &&
                preparedItem == playlist.currentContent[nextIndex]
            ? preparedItem
            : playlist.currentContent[nextIndex];
        await loadVideoFromUrl(
          nextItem.toVideoOrAudioItem(),
          saveCurrentPosition: false,
        );
        AlbumController.to.updateAlbumCurrentItemToPlay(nextItem.location);
        await AlbumController.to.dumpAllAlbumsToStorage();
      } else {
        final behavior = settings.playlistEndBehavior;
        if (behavior == PlaylistEndBehavior.showHomeScreen) {
          currentVideoUrl.value = '';
          currentVideo.value = null;
        } else if (behavior == PlaylistEndBehavior.shutdown) {
          WindowActionsController.to.closeWindow();
        }
      }
    }

    isVideoCompleted.value = false;
  }

  void _handleOutroSkip(Duration position) {
    final video = currentVideo.value;
    final duration = ControlsController.to.videoDuration.value;
    final skipOutroSeconds = SettingsController.to.settings.skipOutroSeconds;
    if (video == null ||
        isVideoCompleted.value ||
        !shouldSkipOutro(
          position: position,
          duration: duration,
          skipSeconds: skipOutroSeconds,
        )) {
      return;
    }

    unawaited(_handlePlaybackCompleted());
  }

  Future<void> handleCommandLineArgs(List<String> args) async {
    if (args.isEmpty) return;

    String filePath = args.first.trim();
    ControlsController.to.resetPlayer();

    if (filePath.isNotEmpty) {
      try {
        final media = VideoOrAudioItem(
          filePath.split('/').last,
          filePath,
        );

        await AlbumController.to.setDefaultAlbum(
          filePath,
          currentItemToPlay: filePath,
        );
        await AlbumController.to.dumpAllAlbumsToStorage();

        final playlistItem = PlaylistItem(
          name: filePath.split('/').last,
          location: filePath,
          isDirectory: await FileSystemEntity.isDirectory(filePath),
          type: RpMediaHelper.getPlaylistItemType(filePath),
        );

        final shouldClear =
            SettingsController.to.settings.playlistLoadBehavior ==
                PlaylistLoadBehavior.clearAndReplace;
        AlbumContentController.to.addItemsToPlaylistContent([playlistItem],
            clearBefore: shouldClear);

        await loadVideoFromUrl(media);
        WindowActionsController.to.maximizeWindow();
      } catch (e) {
        DeveloperLogController.to.log("Error handling file: $e");
      }
    }
  }
}
