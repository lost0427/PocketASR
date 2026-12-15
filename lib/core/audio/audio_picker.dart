import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

const audioPickerChannel = MethodChannel('pocket_asr/audio_picker');

bool _isAndroid() => Platform.isAndroid;

/// Media kind requested from the Android system picker.
///
/// Android opens separate `audio/*` and `video/*` documents providers; a
/// mixed MIME filter is not honoured by every OEM picker. Desktop ignores this
/// and offers one combined media picker.
enum MediaPickKind { audio, video }

class PickedAudio {
  const PickedAudio({required this.source, required this.name, this.size});

  /// A local path on desktop, and a persisted content URI on Android.
  final String source;
  final String name;
  final int? size;
}

class AudioPicker {
  const AudioPicker({
    this.channel = audioPickerChannel,
    this.usesUriPicker = _isAndroid,
  });

  final MethodChannel channel;
  final bool Function() usesUriPicker;

  Future<PickedAudio?> pickOne({
    String typeLabel = 'Media',
    MediaPickKind? kind,
  }) async {
    if (usesUriPicker()) {
      final result = await channel.invokeMethod<Object?>('pickMedia', {
        'kind': kind?.name ?? 'any',
      });
      return result == null ? null : _fromNative(result);
    }
    final file = await openFile(acceptedTypeGroups: [mediaTypes(typeLabel)]);
    return file == null
        ? null
        : PickedAudio(source: file.path, name: file.name);
  }

  Future<List<PickedAudio>> pickMany({
    String typeLabel = 'Media',
    MediaPickKind? kind,
  }) async {
    if (usesUriPicker()) {
      final result = await channel.invokeMethod<Object?>('pickMedias', {
        'kind': kind?.name ?? 'any',
      });
      if (result is! List) {
        throw const FormatException('Invalid Android media picker response');
      }
      return [for (final item in result) _fromNative(item)];
    }
    final files = await openFiles(acceptedTypeGroups: [mediaTypes(typeLabel)]);
    return [
      for (final file in files) PickedAudio(source: file.path, name: file.name),
    ];
  }

  /// Desktop file-dialog extensions. A selected video is handled by FFmpeg
  /// like any other container: it extracts the first audio track and drops the
  /// video stream before transcription.
  static const desktopMediaExtensions = [
    'wav',
    'm4a',
    'mp3',
    'flac',
    'mp4',
    'mkv',
    'mov',
    'webm',
    'avi',
    'm4v',
  ];

  static XTypeGroup mediaTypes(String label) =>
      XTypeGroup(label: label, extensions: desktopMediaExtensions);

  static PickedAudio _fromNative(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid Android media picker response');
    }
    final source = value['uri'];
    final name = value['name'];
    final size = value['size'];
    if (source is! String ||
        source.isEmpty ||
        !source.startsWith('content://') ||
        name is! String ||
        name.isEmpty ||
        (size != null && (size is! int || size < 0))) {
      throw const FormatException('Invalid Android media picker response');
    }
    return PickedAudio(source: source, name: name, size: size as int?);
  }
}
