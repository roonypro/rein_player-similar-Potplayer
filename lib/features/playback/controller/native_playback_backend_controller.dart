import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rein_player/core/playback_backend.dart';

class NativePlaybackBackendController extends GetxController {
  static NativePlaybackBackendController get to => Get.find();

  static const MethodChannel _channel =
      MethodChannel('rein_player/native_playback');
  static const Duration _statePollInterval = Duration(milliseconds: 200);

  final isPlaying = false.obs;
  final completed = false.obs;
  final position = Rx<Duration?>(null);
  final duration = Rx<Duration?>(null);
  final textureId = RxnInt();
  final lastError = ''.obs;
  final transitionCount = 0.obs;

  PlaybackBackendKind? _backend;
  bool hasOpenedMedia = false;
  Future<int>? _initialization;
  Timer? _stateTimer;

  Future<int> _ensureInitialized() {
    if (!Platform.isLinux) {
      throw UnsupportedError(
        'The GStreamer and VLC playback backends are available on Linux only.',
      );
    }
    return _initialization ??= _initialize();
  }

  Future<int> _initialize() async {
    try {
      final id = await _channel.invokeMethod<int>('initialize');
      if (id == null || id < 0) {
        throw StateError('The native playback texture was not registered.');
      }
      textureId.value = id;
      _stateTimer ??= Timer.periodic(
        _statePollInterval,
        (_) => unawaited(_refreshState()),
      );
      return id;
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> setBackend(PlaybackBackendKind backend) async {
    try {
      if (backend == PlaybackBackendKind.mpv) {
        if (Platform.isLinux && _initialization != null) {
          await _channel.invokeMethod<void>(
            'setBackend',
            {'backend': backend.name},
          );
        }
        _backend = backend;
        hasOpenedMedia = false;
        return;
      }
      await _ensureInitialized();
      await _channel.invokeMethod<void>(
        'setBackend',
        {'backend': backend.name},
      );
      _backend = backend;
      hasOpenedMedia = false;
      lastError.value = '';
    } catch (error) {
      lastError.value = error.toString();
      rethrow;
    }
  }

  Future<void> open(String location, {String? sourceDevice}) async {
    try {
      await _ensureInitialized();
      await _channel.invokeMethod<void>('open', {
        'location': location,
        if (sourceDevice != null) 'sourceDevice': sourceDevice,
      });
      hasOpenedMedia = true;
      completed.value = false;
      lastError.value = '';
      await _refreshState();
    } catch (error) {
      hasOpenedMedia = false;
      lastError.value = error.toString();
      rethrow;
    }
  }

  Future<bool> setNextMedia(String? location) async {
    if (_backend != PlaybackBackendKind.gstreamer || !hasOpenedMedia) {
      return false;
    }
    final result = await _channel.invokeMethod<bool>('setNextMedia', {
      'location': location ?? '',
    });
    return result ?? false;
  }

  Future<bool> skipChapter({required bool forward}) async {
    if (_backend == null || _backend == PlaybackBackendKind.mpv) {
      return false;
    }
    final result = await _channel.invokeMethod<bool>('skipChapter', {
      'direction': forward ? 'next' : 'previous',
    });
    return result ?? false;
  }

  Future<void> setDvbChannelsFile(String filePath) async {
    if (!Platform.isLinux) {
      throw UnsupportedError('DVB playback is supported on Linux only.');
    }
    await _channel.invokeMethod<void>(
      'setDvbChannelsFile',
      {'path': filePath},
    );
  }

  Future<void> play() async {
    await _invokePlayerCommand('play');
  }

  Future<void> pause() async {
    await _invokePlayerCommand('pause');
  }

  Future<void> stop() async {
    await _invokePlayerCommand('stop');
    hasOpenedMedia = false;
    isPlaying.value = false;
    completed.value = false;
    position.value = Duration.zero;
  }

  Future<void> seek(double seconds) async {
    await _invokePlayerCommand('seek', {'seconds': seconds});
  }

  Future<void> setVolume(double volume) async {
    if (_backend == PlaybackBackendKind.mpv) return;
    if (!hasOpenedMedia) return;
    await _invokePlayerCommand('setVolume', {'volume': volume});
  }

  Future<void> setRate(double rate) async {
    if (_backend == PlaybackBackendKind.mpv) return;
    if (!hasOpenedMedia) return;
    await _invokePlayerCommand('setRate', {'rate': rate});
  }

  Future<void> moveToTrash(String location) async {
    if (!Platform.isLinux) {
      throw UnsupportedError(
          'Moving files to Trash is supported on Linux only.');
    }
    try {
      await _channel.invokeMethod<void>('moveToTrash', {'location': location});
      lastError.value = '';
    } catch (error) {
      lastError.value = error.toString();
      rethrow;
    }
  }

  Future<void> setVideoProperties({
    required double brightness,
    required double contrast,
    required double saturation,
    required double hue,
  }) async {
    if (_backend == PlaybackBackendKind.mpv || !hasOpenedMedia) return;
    await _invokePlayerCommand('setVideoProperties', {
      'brightness': brightness,
      'contrast': contrast,
      'saturation': saturation,
      'hue': hue,
    });
  }

  Future<void> _invokePlayerCommand(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    if (_backend == PlaybackBackendKind.mpv) return;
    try {
      await _ensureInitialized();
      await _channel.invokeMethod<void>(method, arguments);
    } catch (error) {
      lastError.value = error.toString();
      rethrow;
    }
  }

  Future<void> _refreshState() async {
    if (_backend == null || _backend == PlaybackBackendKind.mpv) return;
    try {
      final state = await _channel.invokeMapMethod<String, dynamic>('getState');
      if (state == null) {
        throw StateError('The native playback backend returned no state.');
      }
      isPlaying.value = state['isPlaying'] == true;
      completed.value = state['completed'] == true;
      position.value = _durationFromSeconds(state['position']);
      duration.value = _durationFromSeconds(state['duration']);
      final count = state['transitionCount'];
      if (count is int && count > transitionCount.value) {
        transitionCount.value = count;
      }
      final error = state['error'];
      if (error is String && error.isNotEmpty) {
        lastError.value = error;
      }
    } catch (error, stackTrace) {
      lastError.value = 'Could not read native playback state: $error';
      debugPrintStack(
        label: 'Native playback state polling failed',
        stackTrace: stackTrace,
      );
    }
  }

  Duration? _durationFromSeconds(dynamic value) {
    if (value is! num || !value.isFinite || value < 0) return null;
    return Duration(milliseconds: (value * 1000).round());
  }

  @override
  void onClose() {
    _stateTimer?.cancel();
    final initialized = _initialization;
    if (initialized != null) {
      unawaited(_disposePlayer(initialized));
    }
    super.onClose();
  }

  Future<void> _disposePlayer(Future<int> initialized) async {
    try {
      await initialized;
      await _channel.invokeMethod<void>('dispose');
    } catch (error, stackTrace) {
      lastError.value = 'Could not dispose native playback: $error';
      debugPrintStack(
        label: 'Native playback disposal failed',
        stackTrace: stackTrace,
      );
    }
  }
}
