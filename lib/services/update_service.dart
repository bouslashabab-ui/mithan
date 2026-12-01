import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class UpdateInfo {
  final int code, size;
  final String name, url, sha256, changelog;
  const UpdateInfo(this.code, this.name, this.url, this.size, this.sha256, this.changelog);

  static UpdateInfo? parse(String body) {
    final j = jsonDecode(body);
    if (j is! Map) return null;
    final code = j['versionCode'];
    final url = j['apkUrl'];
    if (code is! int || url is! String || !url.startsWith('https://')) return null;
    return UpdateInfo(code, '${j['versionName'] ?? ''}', url, (j['size'] as num?)?.toInt() ?? 0,
        '${j['sha256'] ?? ''}'.toLowerCase(), '${j['changelogAr'] ?? ''}');
  }
}

class UpdateException implements Exception {
  final String message;
  UpdateException(this.message);
  @override
  String toString() => message;
}

/// In-app updater: reads version.json, downloads the new APK, verifies it, and
/// hands it to the system installer. Same package id + same signing key means it
/// installs over the old app and keeps all data.
class UpdateService {
  static const _ch = MethodChannel('com.mithan/system');
  static const manifestUrl = 'https://github.com/bouslashabab-ui/mithan/releases/download/v1.0.0/version.json';
  static bool get supported => !kIsWeb && Platform.isAndroid;

  static Future<int> currentCode() async {
    final v = await _ch.invokeMethod('versionCode');
    return (v as num?)?.toInt() ?? -1;
  }

  /// Returns the newer release, or null when up to date. Throws on network/format errors.
  static Future<UpdateInfo?> check() async {
    if (!supported) return null;
    final r = await http.get(Uri.parse('$manifestUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw UpdateException('HTTP ${r.statusCode}');
    final info = UpdateInfo.parse(utf8.decode(r.bodyBytes));
    if (info == null) throw UpdateException('bad manifest');
    final cur = await currentCode();
    return info.code > cur ? info : null;
  }

  static Future<bool> canInstall() async => (await _ch.invokeMethod('canInstall')) == true;
  static Future<void> openInstallSettings() async => _ch.invokeMethod('installSettings');

  static Future<File> download(UpdateInfo i, void Function(double) onProgress) async {
    // Android needs room for the downloaded file plus the installed copy and optimised code.
    final free = (await _ch.invokeMethod('freeBytes')) as int? ?? -1;
    final need = (i.size > 0 ? i.size : 110 * 1024 * 1024) * 5 ~/ 2;
    if (free >= 0 && free < need) {
      final needMb = (need / 1048576).ceil();
      final freeMb = (free / 1048576).floor();
      throw UpdateException('المساحة الفارغة على الهاتف غير كافية. المتاح $freeMb م.ب والمطلوب حوالي $needMb م.ب. احذف بعض الملفات أو التطبيقات ثم حاول مرة أخرى.');
    }
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/sadaqa-update-${i.code}.apk');
    if (await f.exists()) await f.delete();
    final client = http.Client();
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(i.url))).timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) throw UpdateException('HTTP ${resp.statusCode}');
      final total = resp.contentLength ?? i.size;
      final sink = f.openWrite();
      var got = 0;
      try {
        await for (final chunk in resp.stream) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) onProgress((got / total).clamp(0.0, 1.0));
        }
      } finally {
        await sink.close();
      }
    } finally {
      client.close();
    }
    final len = await f.length();
    if (i.size > 0 && len != i.size) {
      await f.delete();
      throw UpdateException('size mismatch ($len / ${i.size})');
    }
    if (i.sha256.isNotEmpty) {
      final d = await sha256.bind(f.openRead()).first;
      if (d.toString() != i.sha256) {
        await f.delete();
        throw UpdateException('checksum mismatch');
      }
    }
    return f;
  }

  static Future<void> install(File f) async => _ch.invokeMethod('installApk', {'path': f.path});
}
