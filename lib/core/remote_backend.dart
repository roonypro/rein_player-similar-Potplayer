import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import '../features/playlist/models/album.dart';
import '../features/playlist/models/playlist_item.dart';
import '../features/playlist/models/playlist_item_type.dart';
import '../utils/helpers/media_helper.dart';

class RemoteBackend {
  static const _keyringService = 'rein-player-remote';
  static const _maxListingBytes = 8 * 1024 * 1024;

  Future<void> storePassword(String account, String password) async {
    final process = await _startSecretTool([
      'store',
      '--label=Rein Player remote album',
      'service',
      _keyringService,
      'account',
      account,
    ]);
    final stderrFuture = process.stderr.transform(utf8.decoder).join();
    final stdoutFuture = process.stdout.transform(utf8.decoder).join();
    process.stdin.writeln(password);
    await process.stdin.close();
    final exitCode = await process.exitCode;
    final stderr = await stderrFuture;
    await stdoutFuture;
    if (exitCode != 0) {
      throw StateError('Could not store remote password in the system keyring: '
          '${stderr.trim()}');
    }
  }

  Future<String?> readPassword(String account) async {
    final result = await Process.run(
      'secret-tool',
      ['lookup', 'service', _keyringService, 'account', account],
      runInShell: false,
    );
    if (result.exitCode != 0) {
      throw StateError('Could not read the remote password from the system '
          'keyring: ${(result.stderr as String).trim()}');
    }
    final value = result.stdout as String;
    return value.endsWith('\n') ? value.substring(0, value.length - 1) : value;
  }

  Future<void> deletePassword(String account) async {
    final result = await Process.run(
      'secret-tool',
      ['clear', 'service', _keyringService, 'account', account],
      runInShell: false,
    );
    if (result.exitCode != 0) {
      throw StateError('Could not remove the remote password from the system '
          'keyring: ${(result.stderr as String).trim()}');
    }
  }

  Future<Process> _startSecretTool(List<String> arguments) async {
    try {
      return await Process.start('secret-tool', arguments, runInShell: false);
    } on ProcessException catch (error) {
      throw StateError('The system keyring tool secret-tool is unavailable. '
          'Install the libsecret-tools package. $error');
    }
  }

  static Uri buildRootUri(Album album) {
    final protocol = album.remoteProtocol.toLowerCase();
    final rawHost = album.remoteHost.trim();
    if (protocol == 's3') {
      final bucket = album.remoteBucket.trim();
      if (!RegExp(r'^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$').hasMatch(bucket) ||
          bucket.contains('..')) {
        throw const FormatException('Enter a valid S3 bucket name.');
      }
      if (!RegExp(r'^[a-z0-9-]+$')
          .hasMatch(album.remoteRegion.trim().toLowerCase())) {
        throw const FormatException('Enter a valid S3 region.');
      }
      if (album.remoteEndpoint.isNotEmpty) {
        final endpoint = Uri.tryParse(album.remoteEndpoint);
        if (endpoint == null ||
            !const {'http', 'https'}.contains(endpoint.scheme) ||
            endpoint.host.isEmpty ||
            endpoint.userInfo.isNotEmpty ||
            endpoint.hasQuery ||
            endpoint.hasFragment) {
          throw const FormatException(
            'Enter a valid S3-compatible endpoint URL.',
          );
        }
      }
      return Uri(
        scheme: 's3',
        host: bucket,
        path: _normalizeRemotePath(album.remotePath),
      );
    }
    if (protocol == 'rclone') {
      if (!RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(rawHost)) {
        throw const FormatException(
          'Enter a configured rclone remote name.',
        );
      }
      return Uri(
        scheme: 'rclone',
        host: rawHost,
        path: _normalizeRemotePath(album.remotePath),
      );
    }
    if (rawHost.isEmpty) {
      throw const FormatException('Remote host is required.');
    }
    if (protocol != 'ftp' && protocol != 'webdav' && protocol != 'http') {
      throw const FormatException('Unsupported remote protocol.');
    }

    final scheme = protocol == 'ftp'
        ? (album.remoteUseSsl ? 'ftps' : 'ftp')
        : (album.remoteUseSsl ? 'https' : 'http');
    var candidate = Uri.parse(
      rawHost.contains('://') ? rawHost : '$scheme://$rawHost',
    );
    if (album.remoteUseSsl) {
      candidate = candidate.replace(
        scheme: protocol == 'ftp' ? 'ftps' : 'https',
      );
    }
    final acceptedSchemes =
        protocol == 'ftp' ? const {'ftp', 'ftps'} : const {'http', 'https'};
    if (!acceptedSchemes.contains(candidate.scheme.toLowerCase()) ||
        candidate.host.isEmpty ||
        candidate.userInfo.isNotEmpty ||
        candidate.hasQuery ||
        candidate.hasFragment) {
      throw const FormatException(
        'Enter a valid remote host/path without credentials, query, or fragment.',
      );
    }

    final port = album.remotePort;
    if (port < 1 || port > 65535) {
      throw const FormatException('Remote port must be between 1 and 65535.');
    }
    final uri = candidate.replace(
      port: candidate.hasPort ? candidate.port : port,
      path: candidate.path.isEmpty ? '/' : candidate.path,
    );
    return uri.path.endsWith('/') ? uri : uri.replace(path: '${uri.path}/');
  }

  Future<List<PlaylistItem>> listDirectory(
    Uri directory,
    Album album,
  ) async {
    if (album.remoteProtocol == 's3' || album.remoteProtocol == 'rclone') {
      return _listRcloneDirectory(directory, album);
    }
    final password = album.remoteKeyringAccount.isEmpty
        ? null
        : await readPassword(album.remoteKeyringAccount);
    final body = await _curl(
      directory,
      album,
      password: password,
      method: album.remoteProtocol == 'webdav' ? 'PROPFIND' : null,
    );
    final items = switch (album.remoteProtocol) {
      'ftp' => _parseFtpListing(body, directory),
      'webdav' => _parseWebDavListing(body, directory),
      'http' => _parseHttpListing(body, directory),
      _ => throw const FormatException('Unsupported remote protocol.'),
    };
    items.sort(RpMediaHelper.sortMediaFiles);
    return items;
  }

  Future<File> downloadToFile(Uri uri, Album album, File destination) async {
    if (album.remoteProtocol == 's3' || album.remoteProtocol == 'rclone') {
      return _downloadRcloneFile(uri, album, destination);
    }
    final password = album.remoteKeyringAccount.isEmpty
        ? null
        : await readPassword(album.remoteKeyringAccount);
    await destination.parent.create(recursive: true);
    final arguments = [
      '--silent',
      '--show-error',
      '--fail',
      '--location',
      '--connect-timeout',
      '20',
      '--speed-limit',
      '1',
      '--speed-time',
      '60',
      '--output',
      destination.path,
      uri.toString(),
    ];
    arguments.insertAll(0, [
      '--proto-redir',
      _allowedRedirectProtocols(album),
    ]);
    if (album.remoteProtocol == 'ftp' && !album.remotePassive) {
      arguments.insert(0, '--ftp-port');
      arguments.insert(1, '-');
    }
    await _runCurl(arguments, album, password: password);
    return destination;
  }

  Future<List<PlaylistItem>> _listRcloneDirectory(
    Uri directory,
    Album album,
  ) async {
    final remotePath = _rclonePath(directory, album);
    final environment = await _rcloneEnvironment(album);
    final result = await _runRclone(
      [
        'lsjson',
        remotePath,
        '--max-depth',
        '1',
        '--no-mimetype',
        '--contimeout',
        '15s',
        '--timeout',
        '1m',
      ],
      environment,
    );
    if (utf8.encode(result).length > _maxListingBytes) {
      throw const FormatException('Remote directory listing is too large.');
    }
    final decoded = jsonDecode(result);
    if (decoded is! List) {
      throw const FormatException('rclone returned an invalid listing.');
    }
    final items = <PlaylistItem>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final name = entry['Name'];
      final isDirectory = entry['IsDir'] == true;
      if (name is! String || name.isEmpty) continue;
      if (!isDirectory && !RpMediaHelper.isMediaFile(_extension(name))) {
        continue;
      }
      final itemUri = directory.resolve(
        '${Uri.encodeComponent(name)}${isDirectory ? '/' : ''}',
      );
      items.add(_item(name, itemUri, isDirectory));
    }
    items.sort(RpMediaHelper.sortMediaFiles);
    return items;
  }

  Future<File> _downloadRcloneFile(
    Uri uri,
    Album album,
    File destination,
  ) async {
    await destination.parent.create(recursive: true);
    final environment = await _rcloneEnvironment(album);
    await _runRclone(
      [
        'copyto',
        _rclonePath(uri, album),
        destination.path,
        '--no-traverse',
        '--contimeout',
        '15s',
        '--timeout',
        '1m',
      ],
      environment,
    );
    return destination;
  }

  Future<Map<String, String>> _rcloneEnvironment(Album album) async {
    if (album.remoteProtocol != 's3') return Platform.environment;
    if (album.remoteUsername.isEmpty || album.remoteKeyringAccount.isEmpty) {
      throw const FormatException('S3 access key credentials are required.');
    }
    final secret = await readPassword(album.remoteKeyringAccount);
    if (secret == null || secret.isEmpty) {
      throw StateError('The S3 secret key is missing from the keyring.');
    }
    final provider = album.remoteEndpoint.isEmpty ? 'AWS' : 'Other';
    final environment = Map<String, String>.of(Platform.environment)
      ..addAll({
        'RCLONE_CONFIG_REINPLAYER_TYPE': 's3',
        'RCLONE_CONFIG_REINPLAYER_PROVIDER': provider,
        'RCLONE_CONFIG_REINPLAYER_ACCESS_KEY_ID': album.remoteUsername,
        'RCLONE_CONFIG_REINPLAYER_SECRET_ACCESS_KEY': secret,
        'RCLONE_CONFIG_REINPLAYER_REGION':
            album.remoteRegion.trim().toLowerCase(),
        'RCLONE_CONFIG_REINPLAYER_ENV_AUTH': 'false',
        'RCLONE_CONFIG_REINPLAYER_FORCE_PATH_STYLE':
            album.remoteEndpoint.isNotEmpty ? 'true' : 'false',
      });
    if (album.remoteEndpoint.isNotEmpty) {
      environment['RCLONE_CONFIG_REINPLAYER_ENDPOINT'] = album.remoteEndpoint;
    }
    return environment;
  }

  Future<String> _runRclone(
    List<String> arguments,
    Map<String, String> environment,
  ) async {
    late final ProcessResult result;
    try {
      result = await Process.run(
        'rclone',
        arguments,
        environment: environment,
        runInShell: false,
      );
    } on ProcessException catch (error) {
      throw StateError('rclone is unavailable. Install the rclone package. '
          '$error');
    }
    if (result.exitCode != 0) {
      final error = (result.stderr as String).trim();
      throw HttpException(
        'rclone failed: ${error.isEmpty ? 'exit code ${result.exitCode}' : error}',
      );
    }
    return result.stdout as String;
  }

  String _rclonePath(Uri uri, Album album) {
    if (uri.scheme != (album.remoteProtocol == 's3' ? 's3' : 'rclone') ||
        uri.host !=
            (album.remoteProtocol == 's3'
                ? album.remoteBucket
                : album.remoteHost)) {
      throw const FormatException('Remote location is outside its root.');
    }
    final path = uri.pathSegments.join('/');
    if (album.remoteProtocol == 's3') {
      return 'reinplayer:${album.remoteBucket}/$path';
    }
    return '${album.remoteHost}:$path';
  }

  static String _normalizeRemotePath(String value) {
    final segments = value
        .split('/')
        .where((segment) => segment.isNotEmpty && segment != '.')
        .toList();
    if (segments.any((segment) => segment == '..')) {
      throw const FormatException('Remote path cannot contain "..".');
    }
    return segments.isEmpty ? '/' : '/${segments.join('/')}/';
  }

  Future<String> _curl(
    Uri uri,
    Album album, {
    String? password,
    String? method,
  }) async {
    final arguments = [
      '--silent',
      '--show-error',
      '--fail',
      '--location',
      '--connect-timeout',
      '15',
      '--max-time',
      '60',
    ];
    arguments.addAll([
      '--proto-redir',
      _allowedRedirectProtocols(album),
    ]);
    if (method == 'PROPFIND') {
      arguments.addAll([
        '--request',
        'PROPFIND',
        '--header',
        'Depth: 1',
        '--header',
        'Content-Type: application/xml; charset=utf-8',
        '--data-binary',
        '<?xml version="1.0" encoding="utf-8"?>'
            '<d:propfind xmlns:d="DAV:"><d:prop>'
            '<d:resourcetype/><d:displayname/></d:prop></d:propfind>',
      ]);
    }
    if (album.remoteProtocol == 'ftp' && !album.remotePassive) {
      arguments.addAll(['--ftp-port', '-']);
    }
    arguments.add(uri.toString());
    return _runCurl(
      arguments,
      album,
      password: password,
      maxOutputBytes: _maxListingBytes,
    );
  }

  Future<String> _runCurl(
    List<String> arguments,
    Album album, {
    String? password,
    int? maxOutputBytes,
  }) async {
    late final Process process;
    try {
      process = await Process.start('curl', ['--config', '-', ...arguments],
          runInShell: false);
    } on ProcessException catch (error) {
      throw StateError('curl is unavailable. Install the curl package. $error');
    }

    final output = BytesBuilder(copy: false);
    var outputSize = 0;
    var outputTooLarge = false;
    final outputFuture = process.stdout.listen((chunk) {
      outputSize += chunk.length;
      if (maxOutputBytes != null && outputSize > maxOutputBytes) {
        outputTooLarge = true;
        process.kill();
      } else {
        output.add(chunk);
      }
    }).asFuture<void>();
    final errorFuture = process.stderr.transform(utf8.decoder).join();
    final config = StringBuffer();
    if (album.remoteUsername.isNotEmpty) {
      config.writeln(
        'user = "${_escapeCurlConfig('${album.remoteUsername}:${password ?? ''}')}"',
      );
    }
    process.stdin.write(config);
    await process.stdin.close();

    final exitCode = await process.exitCode;
    await outputFuture;
    final error = await errorFuture;
    if (outputTooLarge) {
      throw const FormatException('Remote directory listing is too large.');
    }
    if (exitCode != 0) {
      throw HttpException(
        'Remote request failed: ${error.trim().isEmpty ? 'curl exited with code $exitCode' : error.trim()}',
      );
    }
    return utf8.decode(output.takeBytes(), allowMalformed: true);
  }

  static String _escapeCurlConfig(String value) => value
      .replaceAll('\\', '\\\\')
      .replaceAll('"', '\\"')
      .replaceAll('\r', r'\r')
      .replaceAll('\n', r'\n');

  static String _allowedRedirectProtocols(Album album) {
    if (album.remoteUseSsl) {
      return album.remoteProtocol == 'ftp' ? '=ftps' : '=https';
    }
    return album.remoteProtocol == 'ftp' ? '=ftp,ftps' : '=http,https';
  }

  static List<PlaylistItem> _parseFtpListing(String listing, Uri directory) {
    final items = <PlaylistItem>[];
    for (final rawLine in const LineSplitter().convert(listing)) {
      final line = rawLine.trimRight();
      if (line.isEmpty) continue;

      String? name;
      var isDirectory = false;
      final mlsd = RegExp(
        r'^(?:[A-Za-z0-9.-]+=[^;]*;)+\s+(.+)$',
      ).firstMatch(line);
      final unix = RegExp(
        r'^([bcdlps-])[rwxstST-]{9}\s+\d+\s+\S+\s+\S+\s+\d+\s+\w{3}\s+\d{1,2}\s+(?:\d{2}:\d{2}|\d{4})\s+(.+)$',
      ).firstMatch(line);
      final dos = RegExp(
        r'^\d{2}-\d{2}-\d{4}\s+\d{1,2}:\d{2}(?:AM|PM)\s+(<DIR>|\d+)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(line);
      if (mlsd != null) {
        final facts = line.split(RegExp(r'\s+', multiLine: false)).first;
        final type = RegExp(r'(?:^|;)type=([^;]+)', caseSensitive: false)
            .firstMatch(facts)
            ?.group(1)
            ?.toLowerCase();
        isDirectory = type == 'dir' || type == 'cdir' || type == 'pdir';
        name = mlsd.group(1);
        if (type == 'file' && !RpMediaHelper.isMediaFile(_extension(name!))) {
          continue;
        }
        if (type != 'file' && !isDirectory) continue;
      } else if (unix != null) {
        isDirectory = unix.group(1) == 'd';
        name = unix.group(2);
        if (unix.group(1) == 'l') name = name?.split(' -> ').first;
      } else if (dos != null) {
        isDirectory = dos.group(1)!.toUpperCase() == '<DIR>';
        name = dos.group(2);
      } else {
        name = line;
        final extension = _extension(name);
        if (extension.isEmpty) {
          isDirectory = true;
        } else if (!RpMediaHelper.isMediaFile(extension)) {
          continue;
        }
      }

      if (name == null || name.isEmpty || name == '.' || name == '..') {
        continue;
      }
      if (!isDirectory && !RpMediaHelper.isMediaFile(_extension(name))) {
        continue;
      }
      final itemUri = directory.resolve(
        '${Uri.encodeComponent(name)}${isDirectory ? '/' : ''}',
      );
      items.add(_item(name, itemUri, isDirectory));
    }
    return items;
  }

  static List<PlaylistItem> _parseWebDavListing(String body, Uri directory) {
    final document = XmlDocument.parse(body);
    final items = <PlaylistItem>[];
    for (final response in document.descendants.whereType<XmlElement>().where(
          (element) => element.name.local == 'response',
        )) {
      final elements = response.descendants.whereType<XmlElement>().toList();
      final hrefs = elements
          .where((element) => element.name.local == 'href')
          .map((element) => element.innerText.trim())
          .toList();
      if (hrefs.isEmpty || hrefs.first.isEmpty) continue;
      final href = hrefs.first;
      final uri = directory.resolve(href);
      if (!_sameOrigin(uri, directory)) continue;
      if (uri.path == directory.path) continue;
      final isDirectory =
          elements.any((element) => element.name.local == 'collection');
      final name = Uri.decodeComponent(
          uri.pathSegments.isEmpty ? '' : uri.pathSegments.last);
      if (name.isEmpty ||
          (!isDirectory && !RpMediaHelper.isMediaFile(_extension(uri.path)))) {
        continue;
      }
      items.add(_item(name, uri, isDirectory));
    }
    return items;
  }

  static List<PlaylistItem> _parseHttpListing(String body, Uri directory) {
    final items = <PlaylistItem>[];
    final hrefPattern = RegExp(
      r'''<a\b[^>]*\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))''',
      caseSensitive: false,
    );
    for (final match in hrefPattern.allMatches(body)) {
      final rawHref =
          _decodeHtml(match.group(1) ?? match.group(2) ?? match.group(3) ?? '');
      if (rawHref.isEmpty ||
          rawHref.startsWith('#') ||
          rawHref.startsWith('?')) {
        continue;
      }
      final uri = directory.resolve(rawHref);
      if (!_sameOrigin(uri, directory) ||
          uri.path == directory.path ||
          uri.pathSegments.isEmpty) {
        continue;
      }
      final isDirectory = rawHref.endsWith('/');
      final name = Uri.decodeComponent(uri.pathSegments.last);
      if (name == '..' || name == '.' || name.isEmpty) continue;
      if (!isDirectory && !RpMediaHelper.isMediaFile(_extension(uri.path))) {
        continue;
      }
      items.add(_item(name, uri, isDirectory));
    }
    return items;
  }

  static PlaylistItem _item(String name, Uri uri, bool isDirectory) =>
      PlaylistItem(
        name: name,
        location: uri.toString(),
        isDirectory: isDirectory,
        type: isDirectory
            ? PlaylistItemType.directory
            : RpMediaHelper.getPlaylistItemType(uri.path),
      );

  static String _extension(String value) {
    final path = Uri.tryParse(value)?.path ?? value;
    final index = path.lastIndexOf('.');
    return index < 0 ? '' : path.substring(index).toLowerCase();
  }

  static String _decodeHtml(String value) => value
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static bool _sameOrigin(Uri first, Uri second) =>
      first.scheme == second.scheme &&
      first.host == second.host &&
      first.port == second.port;
}
