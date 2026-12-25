import 'package:rein_player/utils/constants/rp_enums.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';
import 'package:rein_player/utils/localization/app_languages.dart';
import 'package:rein_player/core/playback_backend.dart';

class Settings {
  bool isSubtitleEnabled;
  PlaylistType playlistType;
  DoubleClickAction doubleClickAction;
  PlaylistLoadBehavior playlistLoadBehavior;
  PlaylistEndBehavior playlistEndBehavior;
  PlaybackRepeatMode playbackRepeatMode;
  bool shufflePlayback;
  int skipIntroSeconds;
  int skipOutroSeconds;
  bool hideMouseCursorDuringPlayback;
  bool seamlessPlayback;
  PlaybackBackendKind playbackBackend;
  double videoBrightness;
  double videoContrast;
  double videoSaturation;
  double videoHue;
  int captureArea1X;
  int captureArea1Y;
  int captureArea1Width;
  int captureArea1Height;
  int captureArea2X;
  int captureArea2Y;
  int captureArea2Width;
  int captureArea2Height;
  String captureOutputDirectory;
  bool capturePipEnabled;
  int capturePipPrimaryArea;
  int capturePipSizePercent;
  int capturePipHorizontalPosition;
  int capturePipVerticalPosition;
  AppLanguage language;
  OpenFileFilter openFileFilter;
  DefaultOpenAction defaultOpenAction;
  List<String> urlHistory;
  bool rememberUrlHistory;
  bool autoPasteUrlFromClipboard;

  Settings({
    this.isSubtitleEnabled = true,
    this.playlistType = PlaylistType.defaultPlaylistType,
    this.doubleClickAction = DoubleClickAction.toggleWindowSize,
    this.playlistLoadBehavior = PlaylistLoadBehavior.clearAndReplace,
    this.playlistEndBehavior = PlaylistEndBehavior.showHomeScreen,
    this.playbackRepeatMode = PlaybackRepeatMode.off,
    this.shufflePlayback = false,
    this.skipIntroSeconds = 0,
    this.skipOutroSeconds = 0,
    this.hideMouseCursorDuringPlayback = false,
    this.seamlessPlayback = false,
    this.playbackBackend = PlaybackBackendKind.mpv,
    this.videoBrightness = 0,
    this.videoContrast = 0,
    this.videoSaturation = 0,
    this.videoHue = 0,
    this.captureArea1X = 0,
    this.captureArea1Y = 0,
    this.captureArea1Width = 0,
    this.captureArea1Height = 0,
    this.captureArea2X = 0,
    this.captureArea2Y = 0,
    this.captureArea2Width = 0,
    this.captureArea2Height = 0,
    this.captureOutputDirectory = '',
    this.capturePipEnabled = false,
    this.capturePipPrimaryArea = 1,
    this.capturePipSizePercent = 50,
    this.capturePipHorizontalPosition = 50,
    this.capturePipVerticalPosition = 50,
    this.language = AppLanguage.english,
    this.openFileFilter = OpenFileFilter.supported,
    this.defaultOpenAction = DefaultOpenAction.files,
    this.urlHistory = const [],
    this.rememberUrlHistory = true,
    this.autoPasteUrlFromClipboard = false,
  });

  factory Settings.fromJson(Map<String, dynamic> json) {
    PlaylistType savedPlaylistType = PlaylistType.values.byName(
        json[RpKeysConstants.playlistTypeStorageKey] ??
            PlaylistType.defaultPlaylistType.name);

    DoubleClickAction savedDoubleClickAction = DoubleClickAction.values.byName(
        json[RpKeysConstants.doubleClickActionKey] ??
            DoubleClickAction.toggleWindowSize.name);

    PlaylistLoadBehavior savedPlaylistLoadBehavior = PlaylistLoadBehavior.values
        .byName(json[RpKeysConstants.playlistLoadBehaviorKey] ??
            PlaylistLoadBehavior.clearAndReplace.name);

    PlaylistEndBehavior savedPlaylistEndBehavior = PlaylistEndBehavior.values
        .byName(json[RpKeysConstants.playlistEndBehaviorKey] ??
            PlaylistEndBehavior.showHomeScreen.name);

    final playbackRepeatMode = _enumSetting(
      PlaybackRepeatMode.values,
      json[RpKeysConstants.playbackRepeatModeKey],
      PlaybackRepeatMode.off,
    );

    PlaybackBackendKind savedPlaybackBackend = PlaybackBackendKind.values
        .byName(json[RpKeysConstants.playbackBackendKey] ??
            PlaybackBackendKind.mpv.name);

    return Settings(
      isSubtitleEnabled:
          json[RpKeysConstants.subtitleEnabledStorageKey] as bool? ?? false,
      playlistType: savedPlaylistType,
      doubleClickAction: savedDoubleClickAction,
      playlistLoadBehavior: savedPlaylistLoadBehavior,
      playlistEndBehavior: savedPlaylistEndBehavior,
      playbackRepeatMode: playbackRepeatMode,
      shufflePlayback:
          json[RpKeysConstants.shufflePlaybackKey] as bool? ?? false,
      skipIntroSeconds: _nonNegativeSeconds(
        json[RpKeysConstants.skipIntroSecondsKey],
      ),
      skipOutroSeconds: _nonNegativeSeconds(
        json[RpKeysConstants.skipOutroSecondsKey],
      ),
      hideMouseCursorDuringPlayback:
          json[RpKeysConstants.hideMouseCursorDuringPlaybackKey] as bool? ??
              false,
      seamlessPlayback:
          json[RpKeysConstants.seamlessPlaybackKey] as bool? ?? false,
      playbackBackend: savedPlaybackBackend,
      videoBrightness:
          (json[RpKeysConstants.videoBrightnessKey] as num?)?.toDouble() ?? 0,
      videoContrast:
          (json[RpKeysConstants.videoContrastKey] as num?)?.toDouble() ?? 0,
      videoSaturation:
          (json[RpKeysConstants.videoSaturationKey] as num?)?.toDouble() ?? 0,
      videoHue: (json[RpKeysConstants.videoHueKey] as num?)?.toDouble() ?? 0,
      captureArea1X:
          (json[RpKeysConstants.captureArea1XKey] as num?)?.toInt() ?? 0,
      captureArea1Y:
          (json[RpKeysConstants.captureArea1YKey] as num?)?.toInt() ?? 0,
      captureArea1Width:
          (json[RpKeysConstants.captureArea1WidthKey] as num?)?.toInt() ?? 0,
      captureArea1Height:
          (json[RpKeysConstants.captureArea1HeightKey] as num?)?.toInt() ?? 0,
      captureArea2X:
          (json[RpKeysConstants.captureArea2XKey] as num?)?.toInt() ?? 0,
      captureArea2Y:
          (json[RpKeysConstants.captureArea2YKey] as num?)?.toInt() ?? 0,
      captureArea2Width:
          (json[RpKeysConstants.captureArea2WidthKey] as num?)?.toInt() ?? 0,
      captureArea2Height:
          (json[RpKeysConstants.captureArea2HeightKey] as num?)?.toInt() ?? 0,
      captureOutputDirectory:
          json[RpKeysConstants.captureOutputDirectoryKey] as String? ?? '',
      capturePipEnabled:
          json[RpKeysConstants.capturePipEnabledKey] as bool? ?? false,
      capturePipPrimaryArea:
          (json[RpKeysConstants.capturePipPrimaryAreaKey] as num?)?.toInt() ??
              1,
      capturePipSizePercent:
          (json[RpKeysConstants.capturePipSizePercentKey] as num?)?.toInt() ??
              50,
      capturePipHorizontalPosition:
          (json[RpKeysConstants.capturePipHorizontalPositionKey] as num?)
                  ?.toInt() ??
              50,
      capturePipVerticalPosition:
          (json[RpKeysConstants.capturePipVerticalPositionKey] as num?)
                  ?.toInt() ??
              50,
      language:
          AppLanguage.fromCode(json[RpKeysConstants.languageKey] as String?),
      openFileFilter: _enumSetting(
        OpenFileFilter.values,
        json[RpKeysConstants.openFileFilterKey],
        OpenFileFilter.supported,
      ),
      defaultOpenAction: _enumSetting(
        DefaultOpenAction.values,
        json[RpKeysConstants.defaultOpenActionKey],
        DefaultOpenAction.files,
      ),
      urlHistory: (json[RpKeysConstants.urlHistoryKey] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
      rememberUrlHistory:
          json[RpKeysConstants.rememberUrlHistoryKey] as bool? ?? true,
      autoPasteUrlFromClipboard:
          json[RpKeysConstants.autoPasteUrlFromClipboardKey] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      RpKeysConstants.subtitleEnabledStorageKey: isSubtitleEnabled,
      RpKeysConstants.playlistTypeStorageKey: playlistType.name,
      RpKeysConstants.doubleClickActionKey: doubleClickAction.name,
      RpKeysConstants.playlistLoadBehaviorKey: playlistLoadBehavior.name,
      RpKeysConstants.playlistEndBehaviorKey: playlistEndBehavior.name,
      RpKeysConstants.playbackRepeatModeKey: playbackRepeatMode.name,
      RpKeysConstants.shufflePlaybackKey: shufflePlayback,
      RpKeysConstants.skipIntroSecondsKey: skipIntroSeconds,
      RpKeysConstants.skipOutroSecondsKey: skipOutroSeconds,
      RpKeysConstants.hideMouseCursorDuringPlaybackKey:
          hideMouseCursorDuringPlayback,
      RpKeysConstants.seamlessPlaybackKey: seamlessPlayback,
      RpKeysConstants.playbackBackendKey: playbackBackend.name,
      RpKeysConstants.videoBrightnessKey: videoBrightness,
      RpKeysConstants.videoContrastKey: videoContrast,
      RpKeysConstants.videoSaturationKey: videoSaturation,
      RpKeysConstants.videoHueKey: videoHue,
      RpKeysConstants.captureArea1XKey: captureArea1X,
      RpKeysConstants.captureArea1YKey: captureArea1Y,
      RpKeysConstants.captureArea1WidthKey: captureArea1Width,
      RpKeysConstants.captureArea1HeightKey: captureArea1Height,
      RpKeysConstants.captureArea2XKey: captureArea2X,
      RpKeysConstants.captureArea2YKey: captureArea2Y,
      RpKeysConstants.captureArea2WidthKey: captureArea2Width,
      RpKeysConstants.captureArea2HeightKey: captureArea2Height,
      RpKeysConstants.captureOutputDirectoryKey: captureOutputDirectory,
      RpKeysConstants.capturePipEnabledKey: capturePipEnabled,
      RpKeysConstants.capturePipPrimaryAreaKey: capturePipPrimaryArea,
      RpKeysConstants.capturePipSizePercentKey: capturePipSizePercent,
      RpKeysConstants.capturePipHorizontalPositionKey:
          capturePipHorizontalPosition,
      RpKeysConstants.capturePipVerticalPositionKey: capturePipVerticalPosition,
      RpKeysConstants.languageKey: language.code,
      RpKeysConstants.openFileFilterKey: openFileFilter.name,
      RpKeysConstants.defaultOpenActionKey: defaultOpenAction.name,
      RpKeysConstants.urlHistoryKey: urlHistory,
      RpKeysConstants.rememberUrlHistoryKey: rememberUrlHistory,
      RpKeysConstants.autoPasteUrlFromClipboardKey: autoPasteUrlFromClipboard,
    };
  }

  Map<String, dynamic> defaultSettings() {
    return toJson();
  }
}

T _enumSetting<T extends Enum>(List<T> values, dynamic value, T fallback) {
  for (final item in values) {
    if (item.name == value) return item;
  }
  return fallback;
}

int _nonNegativeSeconds(dynamic value) {
  if (value is! num || !value.isFinite) return 0;
  return value.toInt().clamp(0, 3600).toInt();
}
