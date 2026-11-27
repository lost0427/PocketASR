import 'dart:io';

enum ProxyMode { system, off, manual }

/// App-wide HTTP proxy selection.
///
/// Dart's [HttpClient] never reads the Windows system proxy on its own, so the
/// value is resolved once and handed to `findProxy`.
class ProxySettings {
  static ProxyMode mode = ProxyMode.system;
  static String systemProxy = '';
  static String manualProxy = '';

  /// Enabled by [main] in the real app; tests stay direct.
  static bool autoDetect = false;
  static bool _probed = false;

  static Future<void> ensureSystemProxy() async {
    if (!autoDetect || _probed) return;
    await refreshSystemProxy();
  }

  static Future<String> refreshSystemProxy() async {
    _probed = true;
    systemProxy = await readSystemProxy();
    return systemProxy;
  }

  static String activeProxy() {
    if (mode == ProxyMode.off) return '';
    final value = mode == ProxyMode.manual ? manualProxy : systemProxy;
    return value.trim();
  }

  static String forUri(Uri uri) {
    final value = activeProxy();
    return value.isEmpty ? 'DIRECT' : 'PROXY $value';
  }

  static HttpClient createClient() => HttpClient()..findProxy = forUri;

  static Future<String> readSystemProxy() async {
    if (!Platform.isWindows) return '';
    const key =
        r'HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings';
    try {
      final enabled = await Process.run('reg', [
        'query',
        key,
        '/v',
        'ProxyEnable',
      ]);
      if (!RegExp(
        r'ProxyEnable\s+REG_DWORD\s+0x1',
      ).hasMatch(enabled.stdout.toString())) {
        return '';
      }
      final server = await Process.run('reg', [
        'query',
        key,
        '/v',
        'ProxyServer',
      ]);
      final match = RegExp(
        r'ProxyServer\s+REG_SZ\s+(.+)',
      ).firstMatch(server.stdout.toString());
      return normalizeProxy(match?.group(1) ?? '');
    } on Object {
      return '';
    }
  }

  /// `127.0.0.1:7890`, or `http=...;https=...` as Windows stores it.
  static String normalizeProxy(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    if (value.contains('=')) {
      final entries = <String, String>{};
      for (final part in value.split(';')) {
        final index = part.indexOf('=');
        if (index <= 0) continue;
        entries[part.substring(0, index).trim().toLowerCase()] = part
            .substring(index + 1)
            .trim();
      }
      return entries['https'] ?? entries['http'] ?? '';
    }
    return value
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/$'), '');
  }
}
