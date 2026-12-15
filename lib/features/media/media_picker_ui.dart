import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/components.dart';
import '../../core/audio/audio_picker.dart';
import '../../l10n/app_localizations.dart';

/// Picks one audio or video file.
///
/// Windows and other desktops keep the single combined media dialog. Android
/// first asks for the media kind, then opens `audio/*` or `video/*`
/// separately: several OEM document pickers ignore a mixed MIME filter and
/// would otherwise show audio only.
Future<PickedAudio?> pickMediaOne(
  BuildContext context, {
  required String typeLabel,
}) async {
  if (!Platform.isAndroid) {
    return const AudioPicker().pickOne(typeLabel: typeLabel);
  }
  final kind = await _chooseAndroidKind(context);
  if (kind == null) return null;
  return const AudioPicker().pickOne(typeLabel: typeLabel, kind: kind);
}

/// Picks multiple audio or video files for the queue.
Future<List<PickedAudio>> pickMediaMany(
  BuildContext context, {
  required String typeLabel,
}) async {
  if (!Platform.isAndroid) {
    return const AudioPicker().pickMany(typeLabel: typeLabel);
  }
  final kind = await _chooseAndroidKind(context);
  if (kind == null) return const [];
  return const AudioPicker().pickMany(typeLabel: typeLabel, kind: kind);
}

Future<MediaPickKind?> _chooseAndroidKind(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showAppDialog<MediaPickKind>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(l10n.mediaPickTitle),
      actions: [
        ActionButton.text(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.modelsCancel),
        ),
        ActionButton.secondary(
          onPressed: () => Navigator.of(context).pop(MediaPickKind.audio),
          child: Text(l10n.fileTypeAudio),
        ),
        ActionButton.primary(
          onPressed: () => Navigator.of(context).pop(MediaPickKind.video),
          child: Text(l10n.fileTypeVideo),
        ),
      ],
    ),
  );
}
