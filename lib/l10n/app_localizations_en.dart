// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get remoteRequired => 'Required';

  @override
  String get remoteInvalidCode => 'The pairing code must contain six digits.';

  @override
  String get remoteInvalidPort => 'Enter a port from 1 to 65535.';

  @override
  String get modelLanguageZh => 'Chinese';

  @override
  String get modelLanguageEn => 'English';

  @override
  String get modelLanguageYue => 'Cantonese';

  @override
  String get modelLanguageJa => 'Japanese';

  @override
  String get modelLanguageKo => 'Korean';

  @override
  String get settingsInterfaceStyle => 'Interface style';

  @override
  String get settingsMonet => 'Enable Monet colors';

  @override
  String get settingsColors => 'Colors';

  @override
  String get settingsColorsSummary => 'Monet, accent color and palette';

  @override
  String get themeColorSpec => 'Color standard';

  @override
  String get themeAmoled => 'AMOLED dark';

  @override
  String get settingsAccent => 'Accent color';

  @override
  String get themeAccentYellow => 'Yellow';

  @override
  String get themeAccentOrange => 'Orange';

  @override
  String get themeAccentRed => 'Red';

  @override
  String get themeAccentMagenta => 'Magenta';

  @override
  String get themeAccentPurple => 'Purple';

  @override
  String get themeAccentBlue => 'Blue';

  @override
  String get themeAccentTeal => 'Teal';

  @override
  String get themeAccentGreen => 'Green';

  @override
  String get themeDefaultColor => 'Default';

  @override
  String get themeWallpaperColor => 'Wallpaper';

  @override
  String get themeCustomColor => 'Custom';

  @override
  String get themeWallpaperUnavailable =>
      'This device uses a fallback color in place of the wallpaper color.';

  @override
  String get themeEditColor => 'Custom color';

  @override
  String get themeApplyColor => 'Apply color';

  @override
  String get themeHexColor => 'Hex color';

  @override
  String get themeInvalidColor => 'Enter six hexadecimal digits.';

  @override
  String get themePalette => 'Palette style';

  @override
  String get themePaletteTonal => 'Tonal spot';

  @override
  String get themePaletteNeutral => 'Neutral';

  @override
  String get themePaletteVibrant => 'Vibrant';

  @override
  String get themePaletteExpressive => 'Expressive';

  @override
  String get themePaletteRainbow => 'Rainbow';

  @override
  String get themePaletteFruit => 'Fruit salad';

  @override
  String get themePaletteMonochrome => 'Monochrome';

  @override
  String get themePaletteFidelity => 'Fidelity';

  @override
  String get themePaletteContent => 'Content';

  @override
  String get themePreview => 'Preview';

  @override
  String get recordStart => 'Record audio';

  @override
  String get recordStop => 'Stop and use recording';

  @override
  String get recordDiscard => 'Discard recording';

  @override
  String get recordDiscardConfirm => 'The current recording will be deleted.';

  @override
  String get recordInProgress => 'Recording';

  @override
  String get recordEmpty => 'No audio was recorded. Cancel and try again.';

  @override
  String get recordPermissionDenied =>
      'Microphone access was denied. Enable it in system settings and try again.';

  @override
  String recordElapsed(int seconds) {
    return 'Recording ${seconds}s';
  }

  @override
  String modelsParameterCount(String count) {
    return '${count}M parameters';
  }

  @override
  String get modelsEngine => 'Engine';

  @override
  String get modelsFamily => 'Model series';

  @override
  String get modelsQuant => 'Quant';

  @override
  String get modelsLanguages => 'Languages';

  @override
  String get modelsSize => 'Size';

  @override
  String get appTitle => 'PocketASR';

  @override
  String get navTranscribe => 'Transcribe';

  @override
  String get navQueue => 'Queue';

  @override
  String get navHistory => 'History';

  @override
  String get navModels => 'Models';

  @override
  String get navSettings => 'Settings';

  @override
  String get transcribeTitle => 'Transcribe';

  @override
  String get transcribeBody =>
      'Pick an audio or video file, run it through the on-device engine, and copy the text out. Nothing leaves the device.';

  @override
  String get transcribeChooseFile => 'Choose audio or video file';

  @override
  String get transcribeChangeFile => 'Change file';

  @override
  String get transcribeNoFile => 'No audio or video selected';

  @override
  String get transcribeFileHint => 'WAV, M4A, MP3, MP4, MKV, decoded on-device';

  @override
  String get fileTypeAudio => 'Audio';

  @override
  String get fileTypeVideo => 'Video';

  @override
  String get fileTypeMedia => 'Audio or video';

  @override
  String get mediaPickTitle => 'Choose media type';

  @override
  String get transcribePickerUnavailable => 'File picking is not wired up yet.';

  @override
  String get transcribeEngineUnavailableTitle => 'On-device engine unavailable';

  @override
  String get transcribeEngineUnavailableBody =>
      'This build does not include the native speech engine, so transcription is unavailable. The interface shows no placeholder text, and audio stays on this device.';

  @override
  String get transcribeEngineSection => 'Engine';

  @override
  String get transcribeModel => 'Model';

  @override
  String get transcribeModelNone => 'Not selected';

  @override
  String get transcribeBackend => 'Backend';

  @override
  String get transcribeBackendCpu => 'CPU';

  @override
  String get transcribeStart => 'Start transcription';

  @override
  String get transcribeStartUnavailable =>
      'Transcription is not available in this build.';

  @override
  String get transcribeProgress => 'Progress';

  @override
  String get transcribeProgressIdle => 'Waiting to start';

  @override
  String get transcribeStageDecoding => 'Decoding audio';

  @override
  String get transcribeStageAnalyzing => 'Preparing audio';

  @override
  String get transcribeStageSegmenting => 'Segmenting audio';

  @override
  String get transcribeStageLoadingModel => 'Loading model';

  @override
  String get transcribeStageTranscribing => 'Transcribing';

  @override
  String get transcribeStageFinalizing => 'Finalizing';

  @override
  String get transcribeMetrics => 'Live metrics';

  @override
  String get transcribeResult => 'Result';

  @override
  String get transcribeResultEmpty => 'The transcript will appear here.';

  @override
  String get transcribeCopy => 'Copy';

  @override
  String get transcribeCopied => 'Copied to clipboard';

  @override
  String get transcribeExportTxt => 'Export TXT';

  @override
  String get transcribeExported => 'Transcript exported';

  @override
  String get transcribeExportFailed => 'TXT export failed';

  @override
  String get transcribeChooseModel => 'Choose downloaded model';

  @override
  String get transcribeChangeModel => 'Change model';

  @override
  String get transcribeModelRequired =>
      'Select a downloaded speech model before starting.';

  @override
  String get modelNeedsDecoder =>
      'The selected model bundle is incomplete. Download it again from Models.';

  @override
  String get modelNeedsVerifiedMnnBundle =>
      'MNN models can only run from a verified download in Models. Select or download the complete MNN bundle there.';

  @override
  String get modelNeedsMnnTokens =>
      'The verified MNN model bundle is missing its tokens file. Download it again from Models.';

  @override
  String get modelUnsupportedFormat =>
      'This model format is no longer supported for speech recognition. Choose a sherpa-onnx or MNN model from Models.';

  @override
  String get modelSelectionMissing =>
      'The downloaded model selected last time is no longer on this device. Choose another one.';

  @override
  String get modelPickerTitle => 'Choose speech model';

  @override
  String get modelPickerEmpty =>
      'No downloaded speech models. Download one from Models first.';

  @override
  String get modelPickerManage => 'Open Models';

  @override
  String get metricCharsPerSec => 'chars/s';

  @override
  String get metricRtf => 'RTF';

  @override
  String get metricElapsed => 'Elapsed';

  @override
  String get metricCpu => 'Device CPU';

  @override
  String get metricMemory => 'Device memory';

  @override
  String get metricDecoder => 'Decoder';

  @override
  String get decoderHardware => 'Hardware';

  @override
  String get decoderSoftware => 'Software';

  @override
  String get decoderUnknown => 'Unknown';

  @override
  String get metricUnavailable => '—';

  @override
  String get queueTitle => 'Queue';

  @override
  String get queueBody =>
      'Line up several files at once, reorder them, and watch each one finish in turn.';

  @override
  String get queueAddAudio => 'Add audio';

  @override
  String get queueChooseModel => 'Choose model';

  @override
  String get queueRun => 'Run queue';

  @override
  String get queueEmpty => 'Queue is empty';

  @override
  String get queueModelRequired =>
      'Select a downloaded speech model before running.';

  @override
  String get queueStatusPending => 'Pending';

  @override
  String get queueChooseTask => 'Choose a queue task';

  @override
  String get queueFollowTask => 'Follow current task';

  @override
  String get queueOpen => 'Open queue';

  @override
  String get queueStatusRunning => 'Running';

  @override
  String get queueStatusCancelling => 'Cancelling';

  @override
  String get queueStatusDone => 'Done';

  @override
  String get queueStatusFailed => 'Failed';

  @override
  String get queueStatusCancelled => 'Cancelled';

  @override
  String get queueCancel => 'Cancel';

  @override
  String get queueRetry => 'Retry';

  @override
  String get queueRemove => 'Remove';

  @override
  String get queueMoveUp => 'Move up';

  @override
  String get queueMoveDown => 'Move down';

  @override
  String get queueColumnFile => 'File';

  @override
  String get queueColumnStatus => 'Status';

  @override
  String get engineBusyNote =>
      'Another transcription is running. Wait for it to finish first.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyBody =>
      'Every transcript is stored locally, so you can search it, copy it again, or restore it from the trash.';

  @override
  String get historySearchHint => 'Search transcripts';

  @override
  String get historyScopeHistory => 'History';

  @override
  String get historyScopeTrash => 'Trash';

  @override
  String get historyEmpty => 'No transcripts';

  @override
  String get historyTrashEmpty => 'Trash is empty';

  @override
  String get historyCopy => 'Copy';

  @override
  String get historyCopied => 'Copied to clipboard';

  @override
  String historySelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get historySelectAll => 'Select all';

  @override
  String get historySelectMultiple => 'Select multiple';

  @override
  String get historyDeselectAll => 'Deselect all';

  @override
  String historyCopiedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copied $count transcripts to clipboard',
      one: 'Copied 1 transcript to clipboard',
    );
    return '$_temp0';
  }

  @override
  String get historyExportTxt => 'Export TXT';

  @override
  String historyExportedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exported $count transcripts',
      one: 'Exported 1 transcript',
    );
    return '$_temp0';
  }

  @override
  String get historyExportFailed => 'TXT export failed';

  @override
  String get historyMoveToTrash => 'Move to trash';

  @override
  String get historyRestore => 'Restore';

  @override
  String get historyDeletePermanently => 'Delete permanently';

  @override
  String get historyDeleteConfirmTitle => 'Delete permanently?';

  @override
  String get historyDeleteConfirmBody =>
      'This transcript will be erased from this device and cannot be recovered.';

  @override
  String historyDeleteManyConfirmBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'These $count transcripts will be erased from this device and cannot be recovered.',
      one: 'This transcript will be erased from this device and cannot be recovered.',
    );
    return '$_temp0';
  }

  @override
  String get historyDetailTitle => 'Transcript';

  @override
  String get historyDetailCreated => 'Created';

  @override
  String get historyDetailAudio => 'Audio';

  @override
  String get historySearchLiteral => 'Literal';

  @override
  String get historySearchSemantic => 'Semantic';

  @override
  String get historySearchHybrid => 'Hybrid';

  @override
  String get historySearchSemanticOff =>
      'Select a downloaded embedding model to enable semantic search.';

  @override
  String get historyIndexing => 'Indexing transcripts…';

  @override
  String get historyIndexFailed => 'Indexing failed';

  @override
  String get historyIndexRetry => 'Retry';

  @override
  String get historyIndexRebuild => 'Rebuild index';

  @override
  String historyIndexChunks(int done, int total) {
    return '$done/$total chunks';
  }

  @override
  String historyIndexSpeed(int rate) {
    return '$rate chars/s';
  }

  @override
  String historyIndexEta(String clock) {
    return '~$clock left';
  }

  @override
  String get modelsTitle => 'Models';

  @override
  String get modelsBody =>
      'Manage the speech models kept on the device, with size and quantization shown before you download.';

  @override
  String get modelsDownload => 'Download';

  @override
  String get modelsDownloading => 'Downloading';

  @override
  String get modelsCancel => 'Cancel';

  @override
  String get modelsNotDownloadable => 'Not available for download';

  @override
  String get modelsDownloaded => 'Downloaded';

  @override
  String get modelsNotDownloaded => 'Not downloaded';

  @override
  String get modelsDelete => 'Delete';

  @override
  String get modelsDeleteConfirmTitle => 'Delete downloaded model?';

  @override
  String modelsDeleteConfirmBody(String name) {
    return '$name will be removed from this device. You can download it again later.';
  }

  @override
  String get modelsDownloadFailed => 'Download failed';

  @override
  String get modelsTotalUsage => 'On this device';

  @override
  String get modelsNoModels => 'No models available';

  @override
  String get modelsAsrSection => 'Speech models';

  @override
  String get modelsEmbeddingSection => 'Embedding models';

  @override
  String get modelsEmbeddingNote =>
      'Embedding models power semantic search in History. They cannot transcribe audio.';

  @override
  String get modelsEmbeddingError => 'Could not load the embedding model:';

  @override
  String get modelsUse => 'Use';

  @override
  String get modelsInUse => 'In use';

  @override
  String get modelsClose => 'Close';

  @override
  String get modelsBusyNote =>
      'A transcription is running. Stop it before switching models.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsWindowsBackdrop => 'Window material';

  @override
  String get windowsBackdropSolid => 'Solid';

  @override
  String get windowsBackdropMica => 'Mica';

  @override
  String get windowsBackdropAcrylic => 'Acrylic';

  @override
  String get windowsBackdropUnavailable =>
      'This system is using a solid window background.';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageSystem => 'System';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '中文';

  @override
  String get settingsModel => 'Model';

  @override
  String get settingsActiveModel => 'Active model';

  @override
  String get settingsActiveModelNone => 'None selected';

  @override
  String get settingsPerformance => 'Performance';

  @override
  String get settingsThreads => 'Threads';

  @override
  String settingsThreadsValue(int used, int max) {
    return '$used of $max';
  }

  @override
  String get settingsThreadsHint => 'Defaults to half the CPU cores.';

  @override
  String get settingsDecoderPreference => 'Audio decoder';

  @override
  String get decoderPreferenceAutomatic => 'Automatic';

  @override
  String get decoderPreferenceHardware => 'Prefer hardware';

  @override
  String get decoderPreferenceSoftware => 'Prefer software';

  @override
  String get settingsDecoderPreferenceHint =>
      'Applies only to the formats Android\'s MediaCodec handles, such as AAC/M4A. MP3, WAV and FLAC use the built-in decoders. The codec actually used is shown after decoding.';

  @override
  String get settingsChunking => 'Chunking';

  @override
  String get settingsChunkMode => 'Mode';

  @override
  String get settingsChunkParameters => 'Mode parameters';

  @override
  String get settingsConfigure => 'Configure';

  @override
  String get settingsChunkFixed => 'Fixed length';

  @override
  String get settingsChunkEnergy => 'Energy detection';

  @override
  String get settingsChunkSeconds => 'Chunk length';

  @override
  String settingsChunkSecondsValue(int seconds) {
    return '$seconds s';
  }

  @override
  String get settingsEnergyThreshold => 'Energy threshold';

  @override
  String get settingsSpeechPad => 'Speech padding';

  @override
  String settingsSpeechPadValue(int ms) {
    return '$ms ms';
  }

  @override
  String get settingsChunkHint =>
      'Energy detection is a loudness gate over the audio, not a neural VAD. Overlap is off, and this build does not merge repeated text at chunk seams.';

  @override
  String get settingsChunkReset => 'Reset chunking';

  @override
  String get settingsTextCorrection => 'Text correction';

  @override
  String get settingsMergePeriods => 'Merge consecutive periods';

  @override
  String get settingsMergePeriodsHint =>
      'Collapse runs of Chinese and English periods into one Chinese full stop (。). Single periods are left alone.';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsAboutHint =>
      'Audio and text stay on this device during local transcription.';

  @override
  String get settingsPersistenceHint =>
      'Settings are saved on this device and restored on restart.';

  @override
  String get settingsData => 'Data';

  @override
  String get settingsExportBackup => 'Export data and models';

  @override
  String get settingsExportBackupHint =>
      'Write transcripts, settings and downloaded models to a zip.';

  @override
  String get settingsImportBackup => 'Import backup';

  @override
  String get settingsImportBackupHint =>
      'Replace this device\'s data and models from a zip.';

  @override
  String get settingsBackupConfirmTitle => 'Export backup?';

  @override
  String settingsBackupConfirmBody(String size) {
    return 'Includes all transcripts, settings and $size of downloaded models.';
  }

  @override
  String get settingsBackupOverwriteTitle => 'Import backup?';

  @override
  String get settingsBackupOverwriteBody =>
      'This replaces all transcripts, settings and downloaded models on this device.';

  @override
  String get settingsBackupExported => 'Backup saved';

  @override
  String get settingsBackupRestartTitle => 'Restart required';

  @override
  String get settingsBackupRestartBody =>
      'The backup is ready. Close the app to finish restoring.';

  @override
  String get settingsBackupRestartLater => 'Later';

  @override
  String get settingsBackupRestartNow => 'Close app';

  @override
  String get settingsBackupFailed => 'Backup failed';

  @override
  String get settingsUpdates => 'Updates';

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String get settingsCheckUpdatesHint => 'Look for a newer GitHub release.';

  @override
  String get settingsUpToDate => 'You are up to date';

  @override
  String get settingsUpdateAvailableTitle => 'Update available';

  @override
  String settingsUpdateAvailableBody(String version) {
    return 'Version $version is available.';
  }

  @override
  String get settingsUpdateNotes => 'Release notes';

  @override
  String get settingsUpdateDownload => 'Download APK';

  @override
  String get settingsUpdateFailed => 'Update check failed';

  @override
  String get benchTitle => 'Benchmark';

  @override
  String get benchIntro =>
      'Runs every downloaded speech model three times on one audio file you pick, so the numbers stay comparable. Each row uses the same engine path and metrics as the transcribe page.';

  @override
  String get benchUnavailableTitle => 'Nothing can run in this build';

  @override
  String get benchUnavailableEngine =>
      'The native speech engine is not available, so no run could produce real numbers.';

  @override
  String get benchHonesty =>
      'No performance figure is shown until a real run produces one.';

  @override
  String get benchSample => 'Fixed input';

  @override
  String get benchNoAudio => 'No audio selected';

  @override
  String get benchSampleHint =>
      'The whole matrix uses one file, so the rows can be compared. No tracking model runs.';

  @override
  String get benchChooseAudio => 'Choose audio';

  @override
  String get benchChangeAudio => 'Change audio';

  @override
  String get benchAudioRequired => 'Choose an audio file before running.';

  @override
  String get benchMatrix => 'CPU matrix';

  @override
  String get benchCpuOnly =>
      'This build benchmarks on CPU only. GPU and NPU are not benchmarked.';

  @override
  String get benchFamily => 'Family';

  @override
  String get benchQuant => 'Quant';

  @override
  String get benchStatus => 'Status';

  @override
  String get benchStatusNotRun => 'Not run';

  @override
  String get benchStatusRunning => 'Running';

  @override
  String get benchStatusDone => 'Done';

  @override
  String get benchStatusFailed => 'Failed';

  @override
  String get benchStatusCancelled => 'Cancelled';

  @override
  String get benchNoModelsTitle => 'No downloaded speech models';

  @override
  String get benchNoModelsBody =>
      'Download a speech model in the Models tab first. Only models already on this device are benchmarked.';

  @override
  String get benchResults => 'Results';

  @override
  String get benchRun => 'Run benchmark';

  @override
  String get benchCancel => 'Cancel';

  @override
  String get benchRuns => 'Successful runs';

  @override
  String get benchNoResultsTitle => 'No results yet';

  @override
  String get benchNoResultsBody =>
      'A run fills this list with the median wall clock, RTF and chars/s of three runs per model. Until then it stays empty.';

  @override
  String get benchExportJson => 'Export JSON';

  @override
  String get benchExportCsv => 'Export CSV';

  @override
  String get benchExportFailed => 'Export failed';

  @override
  String get benchDecodeTitle => 'Decode speed';

  @override
  String get benchDecodeHint =>
      'Decodes the same file three times with the built-in and the platform decoder and reports the median. No speech model runs.';

  @override
  String get benchDecodeRun => 'Compare decoders';

  @override
  String get benchDecodeBuiltin => 'Built-in (dr_libs)';

  @override
  String get benchDecodePlatform => 'Platform (MediaCodec)';

  @override
  String get benchDecodeElapsed => 'Decode';

  @override
  String get benchDecodeRealtime => 'Speed';

  @override
  String get benchDecodeAudioRequired =>
      'Choose an audio file before comparing.';

  @override
  String get benchEmbedTitle => 'Embedding speed';

  @override
  String get benchEmbedHint =>
      'Embeds generated sample text with the loaded embedding model, three runs per input size. This is the cost the History index pays per chunk: a smaller budget is faster per character but reads less context around each match.';

  @override
  String get benchEmbedRun => 'Measure embedding';

  @override
  String get benchEmbedUnavailable =>
      'No embedding model is loaded. Pick one on the Models tab to measure it.';

  @override
  String benchEmbedTier(int tokens) {
    return '~$tokens tokens';
  }

  @override
  String get benchExitHint => 'Tap the title seven times to leave.';

  @override
  String get settingsChunkNeural => 'Neural VAD';

  @override
  String get settingsVadHint =>
      'Neural VAD runs the selected VAD model on a separate sherpa-onnx worker, so speech is cut by what the model hears, not by loudness. This model does not perform ASR.';

  @override
  String get settingsVadModel => 'VAD model';

  @override
  String get settingsVadModelNone => 'None selected';

  @override
  String get settingsVadThreshold => 'Speech threshold';

  @override
  String get settingsVadMinSilence => 'Min silence';

  @override
  String get settingsVadMinSpeech => 'Min speech';

  @override
  String get settingsVadMaxSeconds => 'Max speech';

  @override
  String settingsVadSecondsValue(String seconds) {
    return '$seconds s';
  }

  @override
  String get vadModelRequired =>
      'Select a downloaded VAD model in the Models tab to use neural VAD.';

  @override
  String get modelsVadSection => 'VAD models';

  @override
  String get modelsVadNote =>
      'A VAD model detects speech boundaries for the neural chunking mode. It cannot transcribe audio.';

  @override
  String get vadPreview => 'Speech preview';

  @override
  String get vadPreviewRun => 'Preview';

  @override
  String get vadPreviewAgain => 'Preview again';

  @override
  String get vadPreviewing => 'Analysing speech…';

  @override
  String vadPreviewSummary(int windows, String speech) {
    return '$windows window(s), $speech s of speech';
  }

  @override
  String vadPreviewWindow(int index) {
    return 'Window $index';
  }

  @override
  String vadPreviewSegment(String start, String end) {
    return '$start – $end s';
  }

  @override
  String get vadPreviewStale =>
      'Settings changed since this preview. Preview again.';

  @override
  String get transcribeCancel => 'Cancel';

  @override
  String get transcribeCancelling => 'Cancelling…';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get remoteThisDevice => 'This phone';

  @override
  String get remoteSend => 'Send to computer';

  @override
  String get remoteSendAll => 'Send all to computer';

  @override
  String get remoteSending => 'Sending…';

  @override
  String get remoteComputerHint =>
      'The computer transcribes this file with the model you pick there. The text comes back to this phone.';

  @override
  String get remoteLink => 'Computer link';

  @override
  String get remoteLinkHint =>
      'Pair with the desktop app over the local network or Tailscale.';

  @override
  String get remoteAddComputer => 'Add computer';

  @override
  String get remoteScanHint =>
      'Scan the QR code on the computer with the system camera, or type the address and pairing code.';

  @override
  String get remoteAddress => 'Address';

  @override
  String get remotePort => 'Port';

  @override
  String get remotePairCode => 'Pairing code';

  @override
  String get remotePair => 'Pair';

  @override
  String get remotePairing => 'Pairing…';

  @override
  String remotePaired(String name) {
    return 'Paired with $name';
  }

  @override
  String remotePairFailed(String error) {
    return 'Pairing failed: $error';
  }

  @override
  String get remoteOnline => 'Online';

  @override
  String get remoteOffline => 'Offline';

  @override
  String get remoteUnpair => 'Unpair';

  @override
  String get remoteNoComputer => 'No computer paired.';

  @override
  String get remoteServer => 'Phone connection';

  @override
  String get remoteServerEnable => 'Accept files from phones';

  @override
  String get remoteServerEnableHint =>
      'Off by default. Only the local network and Tailscale are accepted.';

  @override
  String get remoteAutoRun => 'Run phone files automatically';

  @override
  String get remoteAutoRunHint =>
      'Start as soon as a file arrives, using this computer\'s current model.';

  @override
  String get remoteServerAddresses => 'Addresses';

  @override
  String remoteServerPort(String port) {
    return 'Port $port';
  }

  @override
  String get remoteShowCode => 'Show pairing code';

  @override
  String get remoteCodeHint => 'Valid for 2 minutes and one phone.';

  @override
  String get remoteCodeInactive => 'The pairing code is no longer valid.';

  @override
  String get remoteDevices => 'Paired phones';

  @override
  String get remoteNoDevices => 'No phones paired.';

  @override
  String get remoteFirewallHint =>
      'If the phone cannot connect, allow PocketASR through the Windows firewall.';

  @override
  String get remoteInbox => 'From phone';

  @override
  String get remoteOutbox => 'Sent to computer';

  @override
  String get remoteViewAll => 'View all tasks';

  @override
  String get remoteStatusPending => 'Waiting to run';

  @override
  String get remoteStatusRunning => 'Transcribing';

  @override
  String get remoteStatusDone => 'Done';

  @override
  String get remoteStatusFailed => 'Failed';

  @override
  String get remoteStatusCancelled => 'Cancelled';

  @override
  String get remoteRun => 'Run';

  @override
  String get remoteCancel => 'Cancel';

  @override
  String get remoteDelete => 'Delete';

  @override
  String get remoteViewText => 'Text';

  @override
  String get remoteModelRequired => 'Select a model';

  @override
  String remoteUploading(int percent) {
    return 'Uploading $percent%';
  }

  @override
  String get remoteWaiting => 'Sent, waiting for the computer';

  @override
  String get remoteSaved => 'Saved to this phone';

  @override
  String get remoteWithdraw => 'Withdraw';

  @override
  String get remoteWithdrawFailed => 'Withdrawal failed. Try again.';

  @override
  String get remoteRetry => 'Retry';

  @override
  String get remoteDismiss => 'Dismiss';

  @override
  String remoteMore(int count) {
    return '$count more';
  }

  @override
  String get updateLater => 'Later';

  @override
  String get updateDownloadAndInstall => 'Download and update';

  @override
  String updateInstallPath(String path) {
    return 'It replaces files in $path and restarts the app.';
  }

  @override
  String get updateInProgress => 'Updating';

  @override
  String updateDownloading(int percent) {
    return 'Downloading $percent%';
  }

  @override
  String get updateDownloadingUnknown => 'Downloading…';

  @override
  String get updateExtracting => 'Unpacking…';

  @override
  String get updateRestarting => 'Restarting to finish…';

  @override
  String get updateFailed => 'Update failed';

  @override
  String get updateStartupCheck => 'Check for updates on launch';

  @override
  String get sidebarCollapse => 'Collapse sidebar';

  @override
  String get sidebarExpand => 'Expand sidebar';

  @override
  String get settingsDownloads => 'Downloads';

  @override
  String get downloadModelsSource => 'Model source';

  @override
  String get downloadOfficial => 'Official';

  @override
  String get downloadHfMirror => 'hf-mirror';

  @override
  String get downloadCustom => 'Custom';

  @override
  String get downloadCustomHost => 'Custom host';

  @override
  String get downloadGithubPrefix => 'GitHub mirror prefix';

  @override
  String get downloadSourceHint =>
      'Mirrors only change the download URL. Files are still checked against the built-in SHA-256 or GitHub digest.';

  @override
  String downloadSourceActive(String source) {
    return 'Active: $source';
  }

  @override
  String get settingsNetwork => 'Network';

  @override
  String get proxySystem => 'System';

  @override
  String get proxyOff => 'Off';

  @override
  String get proxyManualMode => 'Manual';

  @override
  String get proxyManualHint => '127.0.0.1:7890';

  @override
  String get proxyModeLabel => 'Proxy mode';

  @override
  String get proxyAddressLabel => 'Proxy address';

  @override
  String proxyActive(String value) {
    return 'Active: $value';
  }

  @override
  String get proxyDirect => 'Active: direct';

  @override
  String get proxySystemMissing =>
      'No system proxy found, so the app connects directly.';

  @override
  String get proxyRefresh => 'Check again';

  @override
  String get proxyHint =>
      'HTTP proxies only. For SOCKS, use a TUN-mode client.';

  @override
  String get historySelectPrompt => 'Select a transcript';

  @override
  String get modelQwen3WindowsOnly =>
      'Qwen3 TensorRT is available on Windows only.';

  @override
  String get modelsQwen3Hint =>
      'Downloads the prebuilt runtime and builds the TensorRT engine once for this GPU. Later transcriptions reuse the installed files.';

  @override
  String get modelsQwen3NoGpu => 'No supported NVIDIA GPU';

  @override
  String get modelsQwen3Install => 'Install';

  @override
  String get modelsQwen3Preparing => 'Preparing';

  @override
  String get modelsQwen3DownloadingRuntime => 'Downloading runtime';

  @override
  String get modelsQwen3DownloadingModel => 'Downloading model files';

  @override
  String get modelsQwen3Building => 'Building TensorRT engine for this GPU';

  @override
  String get modelsQwen3Verifying => 'Verifying installation';

  @override
  String get modelsQwen3Ready => 'Ready';

  @override
  String get modelsQwen3NeedsRebuild => 'Needs rebuild for this GPU or runtime';

  @override
  String modelsQwen3DeleteConfirmBody(String name) {
    return '$name will be removed with its model files and GPU engines. The shared runtime is kept for other Qwen models.';
  }

  @override
  String modelsQwen3UsageBreakdown(
    String model,
    String engine,
    String runtime,
  ) {
    return 'Model $model · Engines $engine · Shared runtime $runtime';
  }

  @override
  String modelsQwen3RuntimeTitle(String size) {
    return 'Qwen3 TensorRT shared runtime ($size)';
  }

  @override
  String modelsQwen3BuilderRemove(String size) {
    return 'Remove engine builder ($size)';
  }

  @override
  String get modelsQwen3BuilderRemoveShort => 'Remove builder';

  @override
  String get modelsQwen3BuilderRemoved =>
      'Engine builder removed. Installing or rebuilding a Qwen model downloads the runtime again.';

  @override
  String get modelsQwen3BuilderConfirmTitle => 'Remove engine builder?';

  @override
  String modelsQwen3BuilderConfirmBody(String size) {
    return 'Frees $size. Installed models and engines keep working. Installing or rebuilding a Qwen model downloads the runtime package again.';
  }
}
