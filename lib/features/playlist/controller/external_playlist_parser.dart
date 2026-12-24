import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';
import 'package:rein_player/utils/constants/rp_extensions.dart';
import 'package:rein_player/utils/helpers/media_helper.dart';

class ExternalPlaylistParser {
  static List<PlaylistItem> parse(String contents, Uri source) {
    final text = contents.replaceFirst('\uFEFF', '');
    final lines = const LineSplitter().convert(text);
    final isPls = path.extension(source.path).toLowerCase() == '.pls' ||
        lines.any((line) => line.trim().toLowerCase() == '[playlist]');
    final entries = isPls ? _parsePls(lines) : _parseM3u(lines);
    final items = <PlaylistItem>[];
    final locations = <String>{};
    for (final entry in entries) {
      final location = _resolve(entry.location.trim(), source);
      if (location == null || !locations.add(location)) continue;
      final uri = Uri.tryParse(location);
      final mediaPath = uri?.path ?? location;
      final extension = path.extension(mediaPath).toLowerCase();
      const networkSchemes = {
        'http',
        'https',
        'ftp',
        'ftps',
        'rtsp',
        'rtmp',
        'mms',
      };
      final isKnownMedia = [
        ...RpFileExtensions.audioExtensions,
        ...RpFileExtensions.videoExtensions,
      ].contains(extension);
      final isSupportedNetworkLocation = uri != null &&
          uri.hasAuthority &&
          networkSchemes.contains(uri.scheme);
      final isSupportedLocation = uri != null &&
          (uri.scheme == 'file' ? isKnownMedia : isSupportedNetworkLocation);
      if (!isSupportedLocation) continue;

      final detectedType = RpMediaHelper.getPlaylistItemType(mediaPath);
      final itemType = detectedType != PlaylistItemType.unsupported
          ? detectedType
          : (RpFileExtensions.audioExtensions.contains(extension)
              ? PlaylistItemType.audio
              : PlaylistItemType.video);
      items.add(PlaylistItem(
        name: entry.title?.trim().isNotEmpty == true
            ? entry.title!.trim()
            : _displayName(uri, location),
        location: location,
        isDirectory: false,
        type: itemType,
      ));
    }
    return items;
  }

  static List<_PlaylistEntry> _parseM3u(List<String> lines) {
    final entries = <_PlaylistEntry>[];
    String? pendingTitle;
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        if (line.toUpperCase().startsWith('#EXTINF:')) {
          final comma = line.indexOf(',');
          if (comma >= 0 && comma + 1 < line.length) {
            pendingTitle = line.substring(comma + 1).trim();
          }
        }
        continue;
      }
      entries.add(_PlaylistEntry(line, pendingTitle));
      pendingTitle = null;
    }
    return entries;
  }

  static List<_PlaylistEntry> _parsePls(List<String> lines) {
    final entries = <int, _PlaylistEntry>{};
    final filePattern = RegExp(r'^File(\d+)=(.*)$', caseSensitive: false);
    final titlePattern = RegExp(r'^Title(\d+)=(.*)$', caseSensitive: false);
    final titles = <int, String>{};
    for (final rawLine in lines) {
      final line = rawLine.trim();
      final fileMatch = filePattern.firstMatch(line);
      final titleMatch = titlePattern.firstMatch(line);
      if (fileMatch != null) {
        final index = int.tryParse(fileMatch.group(1)!);
        if (index != null) {
          entries[index] = _PlaylistEntry(fileMatch.group(2)!, null);
        }
      } else if (titleMatch != null) {
        final index = int.tryParse(titleMatch.group(1)!);
        if (index != null) titles[index] = titleMatch.group(2)!;
      }
    }
    final indexes = entries.keys.toList()..sort();
    return indexes
        .map((index) => _PlaylistEntry(entries[index]!.location, titles[index]))
        .toList();
  }

  static String? _resolve(String entry, Uri source) {
    if (entry.isEmpty) return null;
    final parsed = Uri.tryParse(entry);
    if (parsed?.hasScheme == true) return parsed.toString();
    if (source.scheme == 'file') {
      final filePath = entry.startsWith('/')
          ? entry
          : path.join(path.dirname(source.toFilePath()), entry);
      return File(path.normalize(filePath)).absolute.uri.toString();
    }
    return source.resolveUri(parsed ?? Uri(path: entry)).toString();
  }

  static String _displayName(Uri? uri, String location) {
    final uriPath = uri?.path ?? location;
    final basename = path.basename(uriPath);
    return basename.isEmpty ? location : basename;
  }
}

class _PlaylistEntry {
  const _PlaylistEntry(this.location, this.title);

  final String location;
  final String? title;
}
