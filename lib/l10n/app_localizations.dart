// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @remoteRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get remoteRequired;

  /// No description provided for @remoteInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'The pairing code must contain six digits.'**
  String get remoteInvalidCode;

  /// No description provided for @remoteInvalidPort.
  ///
  /// In en, this message translates to:
  /// **'Enter a port from 1 to 65535.'**
  String get remoteInvalidPort;

  /// No description provided for @modelLanguageZh.
  ///
  /// In en, this message translates to:
  /// **'Chinese'**
  String get modelLanguageZh;

  /// No description provided for @modelLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get modelLanguageEn;

  /// No description provided for @modelLanguageYue.
  ///
  /// In en, this message translates to:
  /// **'Cantonese'**
  String get modelLanguageYue;

  /// No description provided for @modelLanguageJa.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get modelLanguageJa;

  /// No description provided for @modelLanguageKo.
  ///
  /// In en, this message translates to:
  /// **'Korean'**
  String get modelLanguageKo;

  /// No description provided for @settingsInterfaceStyle.
  ///
  /// In en, this message translates to:
  /// **'Interface style'**
  String get settingsInterfaceStyle;

  /// No description provided for @settingsMonet.
  ///
  /// In en, this message translates to:
  /// **'Enable Monet colors'**
  String get settingsMonet;

  /// No description provided for @settingsColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get settingsColors;

  /// No description provided for @settingsColorsSummary.
  ///
  /// In en, this message translates to:
  /// **'Monet, accent color and palette'**
  String get settingsColorsSummary;

  /// No description provided for @themeColorSpec.
  ///
  /// In en, this message translates to:
  /// **'Color standard'**
  String get themeColorSpec;

  /// No description provided for @themeAmoled.
  ///
  /// In en, this message translates to:
  /// **'AMOLED dark'**
  String get themeAmoled;

  /// No description provided for @settingsAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get settingsAccent;

  /// No description provided for @themeAccentYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get themeAccentYellow;

  /// No description provided for @themeAccentOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get themeAccentOrange;

  /// No description provided for @themeAccentRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get themeAccentRed;

  /// No description provided for @themeAccentMagenta.
  ///
  /// In en, this message translates to:
  /// **'Magenta'**
  String get themeAccentMagenta;

  /// No description provided for @themeAccentPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get themeAccentPurple;

  /// No description provided for @themeAccentBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get themeAccentBlue;

  /// No description provided for @themeAccentTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get themeAccentTeal;

  /// No description provided for @themeAccentGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get themeAccentGreen;

  /// No description provided for @themeDefaultColor.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get themeDefaultColor;

  /// No description provided for @themeWallpaperColor.
  ///
  /// In en, this message translates to:
  /// **'Wallpaper'**
  String get themeWallpaperColor;

  /// No description provided for @themeCustomColor.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get themeCustomColor;

  /// No description provided for @themeWallpaperUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device uses a fallback color in place of the wallpaper color.'**
  String get themeWallpaperUnavailable;

  /// No description provided for @themeEditColor.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get themeEditColor;

  /// No description provided for @themeApplyColor.
  ///
  /// In en, this message translates to:
  /// **'Apply color'**
  String get themeApplyColor;

  /// No description provided for @themeHexColor.
  ///
  /// In en, this message translates to:
  /// **'Hex color'**
  String get themeHexColor;

  /// No description provided for @themeInvalidColor.
  ///
  /// In en, this message translates to:
  /// **'Enter six hexadecimal digits.'**
  String get themeInvalidColor;

  /// No description provided for @themePalette.
  ///
  /// In en, this message translates to:
  /// **'Palette style'**
  String get themePalette;

  /// No description provided for @themePaletteTonal.
  ///
  /// In en, this message translates to:
  /// **'Tonal spot'**
  String get themePaletteTonal;

  /// No description provided for @themePaletteNeutral.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get themePaletteNeutral;

  /// No description provided for @themePaletteVibrant.
  ///
  /// In en, this message translates to:
  /// **'Vibrant'**
  String get themePaletteVibrant;

  /// No description provided for @themePaletteExpressive.
  ///
  /// In en, this message translates to:
  /// **'Expressive'**
  String get themePaletteExpressive;

  /// No description provided for @themePaletteRainbow.
  ///
  /// In en, this message translates to:
  /// **'Rainbow'**
  String get themePaletteRainbow;

  /// No description provided for @themePaletteFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit salad'**
  String get themePaletteFruit;

  /// No description provided for @themePaletteMonochrome.
  ///
  /// In en, this message translates to:
  /// **'Monochrome'**
  String get themePaletteMonochrome;

  /// No description provided for @themePaletteFidelity.
  ///
  /// In en, this message translates to:
  /// **'Fidelity'**
  String get themePaletteFidelity;

  /// No description provided for @themePaletteContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get themePaletteContent;

  /// No description provided for @themePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get themePreview;

  /// No description provided for @recordStart.
  ///
  /// In en, this message translates to:
  /// **'Record audio'**
  String get recordStart;

  /// No description provided for @recordStop.
  ///
  /// In en, this message translates to:
  /// **'Stop and use recording'**
  String get recordStop;

  /// No description provided for @recordDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard recording'**
  String get recordDiscard;

  /// No description provided for @recordDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'The current recording will be deleted.'**
  String get recordDiscardConfirm;

  /// No description provided for @recordInProgress.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get recordInProgress;

  /// No description provided for @recordEmpty.
  ///
  /// In en, this message translates to:
  /// **'No audio was recorded. Cancel and try again.'**
  String get recordEmpty;

  /// No description provided for @recordPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone access was denied. Enable it in system settings and try again.'**
  String get recordPermissionDenied;

  /// No description provided for @recordElapsed.
  ///
  /// In en, this message translates to:
  /// **'Recording {seconds}s'**
  String recordElapsed(int seconds);

  /// No description provided for @modelsParameterCount.
  ///
  /// In en, this message translates to:
  /// **'{count}M parameters'**
  String modelsParameterCount(String count);

  /// No description provided for @modelsEngine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get modelsEngine;

  /// No description provided for @modelsFamily.
  ///
  /// In en, this message translates to:
  /// **'Model series'**
  String get modelsFamily;

  /// No description provided for @modelsQuant.
  ///
  /// In en, this message translates to:
  /// **'Quant'**
  String get modelsQuant;

  /// No description provided for @modelsLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get modelsLanguages;

  /// No description provided for @modelsSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get modelsSize;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'PocketASR'**
  String get appTitle;

  /// No description provided for @navTranscribe.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get navTranscribe;

  /// No description provided for @navQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get navQueue;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navModels.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get navModels;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @transcribeTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcribe'**
  String get transcribeTitle;

  /// No description provided for @transcribeBody.
  ///
  /// In en, this message translates to:
  /// **'Pick an audio or video file, run it through the on-device engine, and copy the text out. Nothing leaves the device.'**
  String get transcribeBody;

  /// No description provided for @transcribeChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose audio or video file'**
  String get transcribeChooseFile;

  /// No description provided for @transcribeChangeFile.
  ///
  /// In en, this message translates to:
  /// **'Change file'**
  String get transcribeChangeFile;

  /// No description provided for @transcribeNoFile.
  ///
  /// In en, this message translates to:
  /// **'No audio or video selected'**
  String get transcribeNoFile;

  /// No description provided for @transcribeFileHint.
  ///
  /// In en, this message translates to:
  /// **'WAV, M4A, MP3, MP4, MKV, decoded on-device'**
  String get transcribeFileHint;

  /// No description provided for @fileTypeAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get fileTypeAudio;

  /// No description provided for @fileTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get fileTypeVideo;

  /// No description provided for @fileTypeMedia.
  ///
  /// In en, this message translates to:
  /// **'Audio or video'**
  String get fileTypeMedia;

  /// No description provided for @mediaPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose media type'**
  String get mediaPickTitle;

  /// No description provided for @transcribePickerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'File picking is not wired up yet.'**
  String get transcribePickerUnavailable;

  /// No description provided for @transcribeEngineUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'On-device engine unavailable'**
  String get transcribeEngineUnavailableTitle;

  /// No description provided for @transcribeEngineUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'This build does not include the native speech engine, so transcription is unavailable. The interface shows no placeholder text, and audio stays on this device.'**
  String get transcribeEngineUnavailableBody;

  /// No description provided for @transcribeEngineSection.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get transcribeEngineSection;

  /// No description provided for @transcribeModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get transcribeModel;

  /// No description provided for @transcribeModelNone.
  ///
  /// In en, this message translates to:
  /// **'Not selected'**
  String get transcribeModelNone;

  /// No description provided for @transcribeBackend.
  ///
  /// In en, this message translates to:
  /// **'Backend'**
  String get transcribeBackend;

  /// No description provided for @transcribeBackendCpu.
  ///
  /// In en, this message translates to:
  /// **'CPU'**
  String get transcribeBackendCpu;

  /// No description provided for @transcribeStart.
  ///
  /// In en, this message translates to:
  /// **'Start transcription'**
  String get transcribeStart;

  /// No description provided for @transcribeStartUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Transcription is not available in this build.'**
  String get transcribeStartUnavailable;

  /// No description provided for @transcribeProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get transcribeProgress;

  /// No description provided for @transcribeProgressIdle.
  ///
  /// In en, this message translates to:
  /// **'Waiting to start'**
  String get transcribeProgressIdle;

  /// No description provided for @transcribeStageDecoding.
  ///
  /// In en, this message translates to:
  /// **'Decoding audio'**
  String get transcribeStageDecoding;

  /// No description provided for @transcribeStageAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Preparing audio'**
  String get transcribeStageAnalyzing;

  /// No description provided for @transcribeStageSegmenting.
  ///
  /// In en, this message translates to:
  /// **'Segmenting audio'**
  String get transcribeStageSegmenting;

  /// No description provided for @transcribeStageLoadingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading model'**
  String get transcribeStageLoadingModel;

  /// No description provided for @transcribeStageTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get transcribeStageTranscribing;

  /// No description provided for @transcribeStageFinalizing.
  ///
  /// In en, this message translates to:
  /// **'Finalizing'**
  String get transcribeStageFinalizing;

  /// No description provided for @transcribeMetrics.
  ///
  /// In en, this message translates to:
  /// **'Live metrics'**
  String get transcribeMetrics;

  /// No description provided for @transcribeResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get transcribeResult;

  /// No description provided for @transcribeResultEmpty.
  ///
  /// In en, this message translates to:
  /// **'The transcript will appear here.'**
  String get transcribeResultEmpty;

  /// No description provided for @transcribeCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get transcribeCopy;

  /// No description provided for @transcribeCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get transcribeCopied;

  /// No description provided for @transcribeExportTxt.
  ///
  /// In en, this message translates to:
  /// **'Export TXT'**
  String get transcribeExportTxt;

  /// No description provided for @transcribeExported.
  ///
  /// In en, this message translates to:
  /// **'Transcript exported'**
  String get transcribeExported;

  /// No description provided for @transcribeExportFailed.
  ///
  /// In en, this message translates to:
  /// **'TXT export failed'**
  String get transcribeExportFailed;

  /// No description provided for @transcribeChooseModel.
  ///
  /// In en, this message translates to:
  /// **'Choose downloaded model'**
  String get transcribeChooseModel;

  /// No description provided for @transcribeChangeModel.
  ///
  /// In en, this message translates to:
  /// **'Change model'**
  String get transcribeChangeModel;

  /// No description provided for @transcribeModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a downloaded speech model before starting.'**
  String get transcribeModelRequired;

  /// No description provided for @modelNeedsDecoder.
  ///
  /// In en, this message translates to:
  /// **'The selected model bundle is incomplete. Download it again from Models.'**
  String get modelNeedsDecoder;

  /// No description provided for @modelNeedsVerifiedMnnBundle.
  ///
  /// In en, this message translates to:
  /// **'MNN models can only run from a verified download in Models. Select or download the complete MNN bundle there.'**
  String get modelNeedsVerifiedMnnBundle;

  /// No description provided for @modelNeedsMnnTokens.
  ///
  /// In en, this message translates to:
  /// **'The verified MNN model bundle is missing its tokens file. Download it again from Models.'**
  String get modelNeedsMnnTokens;

  /// No description provided for @modelUnsupportedFormat.
  ///
  /// In en, this message translates to:
  /// **'This model format is no longer supported for speech recognition. Choose a sherpa-onnx or MNN model from Models.'**
  String get modelUnsupportedFormat;

  /// No description provided for @modelSelectionMissing.
  ///
  /// In en, this message translates to:
  /// **'The downloaded model selected last time is no longer on this device. Choose another one.'**
  String get modelSelectionMissing;

  /// No description provided for @modelPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose speech model'**
  String get modelPickerTitle;

  /// No description provided for @modelPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No downloaded speech models. Download one from Models first.'**
  String get modelPickerEmpty;

  /// No description provided for @modelPickerManage.
  ///
  /// In en, this message translates to:
  /// **'Open Models'**
  String get modelPickerManage;

  /// No description provided for @metricCharsPerSec.
  ///
  /// In en, this message translates to:
  /// **'chars/s'**
  String get metricCharsPerSec;

  /// No description provided for @metricRtf.
  ///
  /// In en, this message translates to:
  /// **'RTF'**
  String get metricRtf;

  /// No description provided for @metricElapsed.
  ///
  /// In en, this message translates to:
  /// **'Elapsed'**
  String get metricElapsed;

  /// No description provided for @metricCpu.
  ///
  /// In en, this message translates to:
  /// **'Device CPU'**
  String get metricCpu;

  /// No description provided for @metricMemory.
  ///
  /// In en, this message translates to:
  /// **'Device memory'**
  String get metricMemory;

  /// No description provided for @metricDecoder.
  ///
  /// In en, this message translates to:
  /// **'Decoder'**
  String get metricDecoder;

  /// No description provided for @decoderHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get decoderHardware;

  /// No description provided for @decoderSoftware.
  ///
  /// In en, this message translates to:
  /// **'Software'**
  String get decoderSoftware;

  /// No description provided for @decoderUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get decoderUnknown;

  /// No description provided for @metricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get metricUnavailable;

  /// No description provided for @queueTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueTitle;

  /// No description provided for @queueBody.
  ///
  /// In en, this message translates to:
  /// **'Line up several files at once, reorder them, and watch each one finish in turn.'**
  String get queueBody;

  /// No description provided for @queueAddAudio.
  ///
  /// In en, this message translates to:
  /// **'Add audio'**
  String get queueAddAudio;

  /// No description provided for @queueChooseModel.
  ///
  /// In en, this message translates to:
  /// **'Choose model'**
  String get queueChooseModel;

  /// No description provided for @queueRun.
  ///
  /// In en, this message translates to:
  /// **'Run queue'**
  String get queueRun;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Queue is empty'**
  String get queueEmpty;

  /// No description provided for @queueModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a downloaded speech model before running.'**
  String get queueModelRequired;

  /// No description provided for @queueStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get queueStatusPending;

  /// No description provided for @queueChooseTask.
  ///
  /// In en, this message translates to:
  /// **'Choose a queue task'**
  String get queueChooseTask;

  /// No description provided for @queueFollowTask.
  ///
  /// In en, this message translates to:
  /// **'Follow current task'**
  String get queueFollowTask;

  /// No description provided for @queueOpen.
  ///
  /// In en, this message translates to:
  /// **'Open queue'**
  String get queueOpen;

  /// No description provided for @queueStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get queueStatusRunning;

  /// No description provided for @queueStatusCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling'**
  String get queueStatusCancelling;

  /// No description provided for @queueStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get queueStatusDone;

  /// No description provided for @queueStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get queueStatusFailed;

  /// No description provided for @queueStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get queueStatusCancelled;

  /// No description provided for @queueCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get queueCancel;

  /// No description provided for @queueRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get queueRetry;

  /// No description provided for @queueRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get queueRemove;

  /// No description provided for @queueMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get queueMoveUp;

  /// No description provided for @queueMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get queueMoveDown;

  /// No description provided for @queueColumnFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get queueColumnFile;

  /// No description provided for @queueColumnStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get queueColumnStatus;

  /// No description provided for @engineBusyNote.
  ///
  /// In en, this message translates to:
  /// **'Another transcription is running. Wait for it to finish first.'**
  String get engineBusyNote;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyBody.
  ///
  /// In en, this message translates to:
  /// **'Every transcript is stored locally, so you can search it, copy it again, or restore it from the trash.'**
  String get historyBody;

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transcripts'**
  String get historySearchHint;

  /// No description provided for @historyScopeHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyScopeHistory;

  /// No description provided for @historyScopeTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get historyScopeTrash;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transcripts'**
  String get historyEmpty;

  /// No description provided for @historyTrashEmpty.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get historyTrashEmpty;

  /// No description provided for @historyCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get historyCopy;

  /// No description provided for @historyCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get historyCopied;

  /// No description provided for @historySelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String historySelectedCount(int count);

  /// No description provided for @historySelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get historySelectAll;

  /// No description provided for @historySelectMultiple.
  ///
  /// In en, this message translates to:
  /// **'Select multiple'**
  String get historySelectMultiple;

  /// No description provided for @historyDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get historyDeselectAll;

  /// No description provided for @historyCopiedMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Copied 1 transcript to clipboard} other{Copied {count} transcripts to clipboard}}'**
  String historyCopiedMany(int count);

  /// No description provided for @historyExportTxt.
  ///
  /// In en, this message translates to:
  /// **'Export TXT'**
  String get historyExportTxt;

  /// No description provided for @historyExportedMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Exported 1 transcript} other{Exported {count} transcripts}}'**
  String historyExportedMany(int count);

  /// No description provided for @historyExportFailed.
  ///
  /// In en, this message translates to:
  /// **'TXT export failed'**
  String get historyExportFailed;

  /// No description provided for @historyMoveToTrash.
  ///
  /// In en, this message translates to:
  /// **'Move to trash'**
  String get historyMoveToTrash;

  /// No description provided for @historyRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get historyRestore;

  /// No description provided for @historyDeletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get historyDeletePermanently;

  /// No description provided for @historyDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently?'**
  String get historyDeleteConfirmTitle;

  /// No description provided for @historyDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This transcript will be erased from this device and cannot be recovered.'**
  String get historyDeleteConfirmBody;

  /// No description provided for @historyDeleteManyConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This transcript will be erased from this device and cannot be recovered.} other{These {count} transcripts will be erased from this device and cannot be recovered.}}'**
  String historyDeleteManyConfirmBody(int count);

  /// No description provided for @historyDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get historyDetailTitle;

  /// No description provided for @historyDetailCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get historyDetailCreated;

  /// No description provided for @historyDetailAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get historyDetailAudio;

  /// No description provided for @historySearchLiteral.
  ///
  /// In en, this message translates to:
  /// **'Literal'**
  String get historySearchLiteral;

  /// No description provided for @historySearchSemantic.
  ///
  /// In en, this message translates to:
  /// **'Semantic'**
  String get historySearchSemantic;

  /// No description provided for @historySearchHybrid.
  ///
  /// In en, this message translates to:
  /// **'Hybrid'**
  String get historySearchHybrid;

  /// No description provided for @historySearchSemanticOff.
  ///
  /// In en, this message translates to:
  /// **'Select a downloaded embedding model to enable semantic search.'**
  String get historySearchSemanticOff;

  /// No description provided for @historyIndexing.
  ///
  /// In en, this message translates to:
  /// **'Indexing transcripts…'**
  String get historyIndexing;

  /// No description provided for @historyIndexFailed.
  ///
  /// In en, this message translates to:
  /// **'Indexing failed'**
  String get historyIndexFailed;

  /// No description provided for @historyIndexRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get historyIndexRetry;

  /// No description provided for @historyIndexRebuild.
  ///
  /// In en, this message translates to:
  /// **'Rebuild index'**
  String get historyIndexRebuild;

  /// No description provided for @historyIndexChunks.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} chunks'**
  String historyIndexChunks(int done, int total);

  /// No description provided for @historyIndexSpeed.
  ///
  /// In en, this message translates to:
  /// **'{rate} chars/s'**
  String historyIndexSpeed(int rate);

  /// No description provided for @historyIndexEta.
  ///
  /// In en, this message translates to:
  /// **'~{clock} left'**
  String historyIndexEta(String clock);

  /// No description provided for @modelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Models'**
  String get modelsTitle;

  /// No description provided for @modelsBody.
  ///
  /// In en, this message translates to:
  /// **'Manage the speech models kept on the device, with size and quantization shown before you download.'**
  String get modelsBody;

  /// No description provided for @modelsDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get modelsDownload;

  /// No description provided for @modelsDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get modelsDownloading;

  /// No description provided for @modelsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get modelsCancel;

  /// No description provided for @modelsNotDownloadable.
  ///
  /// In en, this message translates to:
  /// **'Not available for download'**
  String get modelsNotDownloadable;

  /// No description provided for @modelsDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get modelsDownloaded;

  /// No description provided for @modelsNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get modelsNotDownloaded;

  /// No description provided for @modelsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get modelsDelete;

  /// No description provided for @modelsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete downloaded model?'**
  String get modelsDeleteConfirmTitle;

  /// No description provided for @modelsDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed from this device. You can download it again later.'**
  String modelsDeleteConfirmBody(String name);

  /// No description provided for @modelsDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get modelsDownloadFailed;

  /// No description provided for @modelsTotalUsage.
  ///
  /// In en, this message translates to:
  /// **'On this device'**
  String get modelsTotalUsage;

  /// No description provided for @modelsNoModels.
  ///
  /// In en, this message translates to:
  /// **'No models available'**
  String get modelsNoModels;

  /// No description provided for @modelsAsrSection.
  ///
  /// In en, this message translates to:
  /// **'Speech models'**
  String get modelsAsrSection;

  /// No description provided for @modelsEmbeddingSection.
  ///
  /// In en, this message translates to:
  /// **'Embedding models'**
  String get modelsEmbeddingSection;

  /// No description provided for @modelsEmbeddingNote.
  ///
  /// In en, this message translates to:
  /// **'Embedding models power semantic search in History. They cannot transcribe audio.'**
  String get modelsEmbeddingNote;

  /// No description provided for @modelsEmbeddingError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the embedding model:'**
  String get modelsEmbeddingError;

  /// No description provided for @modelsUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get modelsUse;

  /// No description provided for @modelsInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get modelsInUse;

  /// No description provided for @modelsClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get modelsClose;

  /// No description provided for @modelsBusyNote.
  ///
  /// In en, this message translates to:
  /// **'A transcription is running. Stop it before switching models.'**
  String get modelsBusyNote;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @settingsWindowsBackdrop.
  ///
  /// In en, this message translates to:
  /// **'Window material'**
  String get settingsWindowsBackdrop;

  /// No description provided for @windowsBackdropSolid.
  ///
  /// In en, this message translates to:
  /// **'Solid'**
  String get windowsBackdropSolid;

  /// No description provided for @windowsBackdropMica.
  ///
  /// In en, this message translates to:
  /// **'Mica'**
  String get windowsBackdropMica;

  /// No description provided for @windowsBackdropAcrylic.
  ///
  /// In en, this message translates to:
  /// **'Acrylic'**
  String get windowsBackdropAcrylic;

  /// No description provided for @windowsBackdropUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This system is using a solid window background.'**
  String get windowsBackdropUnavailable;

  /// No description provided for @settingsGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageChinese.
  ///
  /// In en, this message translates to:
  /// **'中文'**
  String get languageChinese;

  /// No description provided for @settingsModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsModel;

  /// No description provided for @settingsActiveModel.
  ///
  /// In en, this message translates to:
  /// **'Active model'**
  String get settingsActiveModel;

  /// No description provided for @settingsActiveModelNone.
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get settingsActiveModelNone;

  /// No description provided for @settingsPerformance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get settingsPerformance;

  /// No description provided for @settingsThreads.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get settingsThreads;

  /// No description provided for @settingsThreadsValue.
  ///
  /// In en, this message translates to:
  /// **'{used} of {max}'**
  String settingsThreadsValue(int used, int max);

  /// No description provided for @settingsThreadsHint.
  ///
  /// In en, this message translates to:
  /// **'Defaults to half the CPU cores.'**
  String get settingsThreadsHint;

  /// No description provided for @settingsDecoderPreference.
  ///
  /// In en, this message translates to:
  /// **'Audio decoder'**
  String get settingsDecoderPreference;

  /// No description provided for @decoderPreferenceAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get decoderPreferenceAutomatic;

  /// No description provided for @decoderPreferenceHardware.
  ///
  /// In en, this message translates to:
  /// **'Prefer hardware'**
  String get decoderPreferenceHardware;

  /// No description provided for @decoderPreferenceSoftware.
  ///
  /// In en, this message translates to:
  /// **'Prefer software'**
  String get decoderPreferenceSoftware;

  /// No description provided for @settingsDecoderPreferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Applies only to the formats Android\'s MediaCodec handles, such as AAC/M4A. MP3, WAV and FLAC use the built-in decoders. The codec actually used is shown after decoding.'**
  String get settingsDecoderPreferenceHint;

  /// No description provided for @settingsChunking.
  ///
  /// In en, this message translates to:
  /// **'Chunking'**
  String get settingsChunking;

  /// No description provided for @settingsChunkMode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get settingsChunkMode;

  /// No description provided for @settingsChunkParameters.
  ///
  /// In en, this message translates to:
  /// **'Mode parameters'**
  String get settingsChunkParameters;

  /// No description provided for @settingsConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get settingsConfigure;

  /// No description provided for @settingsChunkFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed length'**
  String get settingsChunkFixed;

  /// No description provided for @settingsChunkEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy detection'**
  String get settingsChunkEnergy;

  /// No description provided for @settingsChunkSeconds.
  ///
  /// In en, this message translates to:
  /// **'Chunk length'**
  String get settingsChunkSeconds;

  /// No description provided for @settingsChunkSecondsValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String settingsChunkSecondsValue(int seconds);

  /// No description provided for @settingsEnergyThreshold.
  ///
  /// In en, this message translates to:
  /// **'Energy threshold'**
  String get settingsEnergyThreshold;

  /// No description provided for @settingsSpeechPad.
  ///
  /// In en, this message translates to:
  /// **'Speech padding'**
  String get settingsSpeechPad;

  /// No description provided for @settingsSpeechPadValue.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String settingsSpeechPadValue(int ms);

  /// No description provided for @settingsChunkHint.
  ///
  /// In en, this message translates to:
  /// **'Energy detection is a loudness gate over the audio, not a neural VAD. Overlap is off, and this build does not merge repeated text at chunk seams.'**
  String get settingsChunkHint;

  /// No description provided for @settingsChunkReset.
  ///
  /// In en, this message translates to:
  /// **'Reset chunking'**
  String get settingsChunkReset;

  /// No description provided for @settingsTextCorrection.
  ///
  /// In en, this message translates to:
  /// **'Text correction'**
  String get settingsTextCorrection;

  /// No description provided for @settingsMergePeriods.
  ///
  /// In en, this message translates to:
  /// **'Merge consecutive periods'**
  String get settingsMergePeriods;

  /// No description provided for @settingsMergePeriodsHint.
  ///
  /// In en, this message translates to:
  /// **'Collapse runs of Chinese and English periods into one Chinese full stop (。). Single periods are left alone.'**
  String get settingsMergePeriodsHint;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsAboutHint.
  ///
  /// In en, this message translates to:
  /// **'Audio and text stay on this device during local transcription.'**
  String get settingsAboutHint;

  /// No description provided for @settingsPersistenceHint.
  ///
  /// In en, this message translates to:
  /// **'Settings are saved on this device and restored on restart.'**
  String get settingsPersistenceHint;

  /// No description provided for @settingsData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsData;

  /// No description provided for @settingsExportBackup.
  ///
  /// In en, this message translates to:
  /// **'Export data and models'**
  String get settingsExportBackup;

  /// No description provided for @settingsExportBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Write transcripts, settings and downloaded models to a zip.'**
  String get settingsExportBackupHint;

  /// No description provided for @settingsImportBackup.
  ///
  /// In en, this message translates to:
  /// **'Import backup'**
  String get settingsImportBackup;

  /// No description provided for @settingsImportBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Replace this device\'s data and models from a zip.'**
  String get settingsImportBackupHint;

  /// No description provided for @settingsBackupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Export backup?'**
  String get settingsBackupConfirmTitle;

  /// No description provided for @settingsBackupConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Includes all transcripts, settings and {size} of downloaded models.'**
  String settingsBackupConfirmBody(String size);

  /// No description provided for @settingsBackupOverwriteTitle.
  ///
  /// In en, this message translates to:
  /// **'Import backup?'**
  String get settingsBackupOverwriteTitle;

  /// No description provided for @settingsBackupOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'This replaces all transcripts, settings and downloaded models on this device.'**
  String get settingsBackupOverwriteBody;

  /// No description provided for @settingsBackupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get settingsBackupExported;

  /// No description provided for @settingsBackupRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart required'**
  String get settingsBackupRestartTitle;

  /// No description provided for @settingsBackupRestartBody.
  ///
  /// In en, this message translates to:
  /// **'The backup is ready. Close the app to finish restoring.'**
  String get settingsBackupRestartBody;

  /// No description provided for @settingsBackupRestartLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get settingsBackupRestartLater;

  /// No description provided for @settingsBackupRestartNow.
  ///
  /// In en, this message translates to:
  /// **'Close app'**
  String get settingsBackupRestartNow;

  /// No description provided for @settingsBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get settingsBackupFailed;

  /// No description provided for @settingsUpdates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingsUpdates;

  /// No description provided for @settingsCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// No description provided for @settingsCheckUpdatesHint.
  ///
  /// In en, this message translates to:
  /// **'Look for a newer GitHub release.'**
  String get settingsCheckUpdatesHint;

  /// No description provided for @settingsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You are up to date'**
  String get settingsUpToDate;

  /// No description provided for @settingsUpdateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get settingsUpdateAvailableTitle;

  /// No description provided for @settingsUpdateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available.'**
  String settingsUpdateAvailableBody(String version);

  /// No description provided for @settingsUpdateNotes.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get settingsUpdateNotes;

  /// No description provided for @settingsUpdateDownload.
  ///
  /// In en, this message translates to:
  /// **'Download APK'**
  String get settingsUpdateDownload;

  /// No description provided for @settingsUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update check failed'**
  String get settingsUpdateFailed;

  /// No description provided for @benchTitle.
  ///
  /// In en, this message translates to:
  /// **'Benchmark'**
  String get benchTitle;

  /// No description provided for @benchIntro.
  ///
  /// In en, this message translates to:
  /// **'Runs every downloaded speech model three times on one audio file you pick, so the numbers stay comparable. Each row uses the same engine path and metrics as the transcribe page.'**
  String get benchIntro;

  /// No description provided for @benchUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing can run in this build'**
  String get benchUnavailableTitle;

  /// No description provided for @benchUnavailableEngine.
  ///
  /// In en, this message translates to:
  /// **'The native speech engine is not available, so no run could produce real numbers.'**
  String get benchUnavailableEngine;

  /// No description provided for @benchHonesty.
  ///
  /// In en, this message translates to:
  /// **'No performance figure is shown until a real run produces one.'**
  String get benchHonesty;

  /// No description provided for @benchSample.
  ///
  /// In en, this message translates to:
  /// **'Fixed input'**
  String get benchSample;

  /// No description provided for @benchNoAudio.
  ///
  /// In en, this message translates to:
  /// **'No audio selected'**
  String get benchNoAudio;

  /// No description provided for @benchSampleHint.
  ///
  /// In en, this message translates to:
  /// **'The whole matrix uses one file, so the rows can be compared. No tracking model runs.'**
  String get benchSampleHint;

  /// No description provided for @benchChooseAudio.
  ///
  /// In en, this message translates to:
  /// **'Choose audio'**
  String get benchChooseAudio;

  /// No description provided for @benchChangeAudio.
  ///
  /// In en, this message translates to:
  /// **'Change audio'**
  String get benchChangeAudio;

  /// No description provided for @benchAudioRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an audio file before running.'**
  String get benchAudioRequired;

  /// No description provided for @benchMatrix.
  ///
  /// In en, this message translates to:
  /// **'CPU matrix'**
  String get benchMatrix;

  /// No description provided for @benchCpuOnly.
  ///
  /// In en, this message translates to:
  /// **'This build benchmarks on CPU only. GPU and NPU are not benchmarked.'**
  String get benchCpuOnly;

  /// No description provided for @benchFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get benchFamily;

  /// No description provided for @benchQuant.
  ///
  /// In en, this message translates to:
  /// **'Quant'**
  String get benchQuant;

  /// No description provided for @benchStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get benchStatus;

  /// No description provided for @benchStatusNotRun.
  ///
  /// In en, this message translates to:
  /// **'Not run'**
  String get benchStatusNotRun;

  /// No description provided for @benchStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get benchStatusRunning;

  /// No description provided for @benchStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get benchStatusDone;

  /// No description provided for @benchStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get benchStatusFailed;

  /// No description provided for @benchStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get benchStatusCancelled;

  /// No description provided for @benchNoModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'No downloaded speech models'**
  String get benchNoModelsTitle;

  /// No description provided for @benchNoModelsBody.
  ///
  /// In en, this message translates to:
  /// **'Download a speech model in the Models tab first. Only models already on this device are benchmarked.'**
  String get benchNoModelsBody;

  /// No description provided for @benchResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get benchResults;

  /// No description provided for @benchRun.
  ///
  /// In en, this message translates to:
  /// **'Run benchmark'**
  String get benchRun;

  /// No description provided for @benchCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get benchCancel;

  /// No description provided for @benchRuns.
  ///
  /// In en, this message translates to:
  /// **'Successful runs'**
  String get benchRuns;

  /// No description provided for @benchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No results yet'**
  String get benchNoResultsTitle;

  /// No description provided for @benchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'A run fills this list with the median wall clock, RTF and chars/s of three runs per model. Until then it stays empty.'**
  String get benchNoResultsBody;

  /// No description provided for @benchExportJson.
  ///
  /// In en, this message translates to:
  /// **'Export JSON'**
  String get benchExportJson;

  /// No description provided for @benchExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get benchExportCsv;

  /// No description provided for @benchExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get benchExportFailed;

  /// No description provided for @benchDecodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Decode speed'**
  String get benchDecodeTitle;

  /// No description provided for @benchDecodeHint.
  ///
  /// In en, this message translates to:
  /// **'Decodes the same file three times with the built-in and the platform decoder and reports the median. No speech model runs.'**
  String get benchDecodeHint;

  /// No description provided for @benchDecodeRun.
  ///
  /// In en, this message translates to:
  /// **'Compare decoders'**
  String get benchDecodeRun;

  /// No description provided for @benchDecodeBuiltin.
  ///
  /// In en, this message translates to:
  /// **'Built-in (dr_libs)'**
  String get benchDecodeBuiltin;

  /// No description provided for @benchDecodePlatform.
  ///
  /// In en, this message translates to:
  /// **'Platform (MediaCodec)'**
  String get benchDecodePlatform;

  /// No description provided for @benchDecodeElapsed.
  ///
  /// In en, this message translates to:
  /// **'Decode'**
  String get benchDecodeElapsed;

  /// No description provided for @benchDecodeRealtime.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get benchDecodeRealtime;

  /// No description provided for @benchDecodeAudioRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an audio file before comparing.'**
  String get benchDecodeAudioRequired;

  /// No description provided for @benchEmbedTitle.
  ///
  /// In en, this message translates to:
  /// **'Embedding speed'**
  String get benchEmbedTitle;

  /// No description provided for @benchEmbedHint.
  ///
  /// In en, this message translates to:
  /// **'Embeds generated sample text with the loaded embedding model, three runs per input size. This is the cost the History index pays per chunk: a smaller budget is faster per character but reads less context around each match.'**
  String get benchEmbedHint;

  /// No description provided for @benchEmbedRun.
  ///
  /// In en, this message translates to:
  /// **'Measure embedding'**
  String get benchEmbedRun;

  /// No description provided for @benchEmbedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No embedding model is loaded. Pick one on the Models tab to measure it.'**
  String get benchEmbedUnavailable;

  /// No description provided for @benchEmbedTier.
  ///
  /// In en, this message translates to:
  /// **'~{tokens} tokens'**
  String benchEmbedTier(int tokens);

  /// No description provided for @benchExitHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the title seven times to leave.'**
  String get benchExitHint;

  /// No description provided for @settingsChunkNeural.
  ///
  /// In en, this message translates to:
  /// **'Neural VAD'**
  String get settingsChunkNeural;

  /// No description provided for @settingsVadHint.
  ///
  /// In en, this message translates to:
  /// **'Neural VAD runs the selected VAD model on a separate sherpa-onnx worker, so speech is cut by what the model hears, not by loudness. This model does not perform ASR.'**
  String get settingsVadHint;

  /// No description provided for @settingsVadModel.
  ///
  /// In en, this message translates to:
  /// **'VAD model'**
  String get settingsVadModel;

  /// No description provided for @settingsVadModelNone.
  ///
  /// In en, this message translates to:
  /// **'None selected'**
  String get settingsVadModelNone;

  /// No description provided for @settingsVadThreshold.
  ///
  /// In en, this message translates to:
  /// **'Speech threshold'**
  String get settingsVadThreshold;

  /// No description provided for @settingsVadMinSilence.
  ///
  /// In en, this message translates to:
  /// **'Min silence'**
  String get settingsVadMinSilence;

  /// No description provided for @settingsVadMinSpeech.
  ///
  /// In en, this message translates to:
  /// **'Min speech'**
  String get settingsVadMinSpeech;

  /// No description provided for @settingsVadMaxSeconds.
  ///
  /// In en, this message translates to:
  /// **'Max speech'**
  String get settingsVadMaxSeconds;

  /// No description provided for @settingsVadSecondsValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String settingsVadSecondsValue(String seconds);

  /// No description provided for @vadModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a downloaded VAD model in the Models tab to use neural VAD.'**
  String get vadModelRequired;

  /// No description provided for @modelsVadSection.
  ///
  /// In en, this message translates to:
  /// **'VAD models'**
  String get modelsVadSection;

  /// No description provided for @modelsVadNote.
  ///
  /// In en, this message translates to:
  /// **'A VAD model detects speech boundaries for the neural chunking mode. It cannot transcribe audio.'**
  String get modelsVadNote;

  /// No description provided for @vadPreview.
  ///
  /// In en, this message translates to:
  /// **'Speech preview'**
  String get vadPreview;

  /// No description provided for @vadPreviewRun.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get vadPreviewRun;

  /// No description provided for @vadPreviewAgain.
  ///
  /// In en, this message translates to:
  /// **'Preview again'**
  String get vadPreviewAgain;

  /// No description provided for @vadPreviewing.
  ///
  /// In en, this message translates to:
  /// **'Analysing speech…'**
  String get vadPreviewing;

  /// No description provided for @vadPreviewSummary.
  ///
  /// In en, this message translates to:
  /// **'{windows} window(s), {speech} s of speech'**
  String vadPreviewSummary(int windows, String speech);

  /// No description provided for @vadPreviewWindow.
  ///
  /// In en, this message translates to:
  /// **'Window {index}'**
  String vadPreviewWindow(int index);

  /// No description provided for @vadPreviewSegment.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end} s'**
  String vadPreviewSegment(String start, String end);

  /// No description provided for @vadPreviewStale.
  ///
  /// In en, this message translates to:
  /// **'Settings changed since this preview. Preview again.'**
  String get vadPreviewStale;

  /// No description provided for @transcribeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get transcribeCancel;

  /// No description provided for @transcribeCancelling.
  ///
  /// In en, this message translates to:
  /// **'Cancelling…'**
  String get transcribeCancelling;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @remoteThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get remoteThisDevice;

  /// No description provided for @remoteSend.
  ///
  /// In en, this message translates to:
  /// **'Send to computer'**
  String get remoteSend;

  /// No description provided for @remoteSendAll.
  ///
  /// In en, this message translates to:
  /// **'Send all to computer'**
  String get remoteSendAll;

  /// No description provided for @remoteSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get remoteSending;

  /// No description provided for @remoteComputerHint.
  ///
  /// In en, this message translates to:
  /// **'The computer transcribes this file with the model you pick there. The text comes back to this phone.'**
  String get remoteComputerHint;

  /// No description provided for @remoteLink.
  ///
  /// In en, this message translates to:
  /// **'Computer link'**
  String get remoteLink;

  /// No description provided for @remoteLinkHint.
  ///
  /// In en, this message translates to:
  /// **'Pair with the desktop app over the local network or Tailscale.'**
  String get remoteLinkHint;

  /// No description provided for @remoteAddComputer.
  ///
  /// In en, this message translates to:
  /// **'Add computer'**
  String get remoteAddComputer;

  /// No description provided for @remoteScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code on the computer with the system camera, or type the address and pairing code.'**
  String get remoteScanHint;

  /// No description provided for @remoteAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get remoteAddress;

  /// No description provided for @remotePort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get remotePort;

  /// No description provided for @remotePairCode.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get remotePairCode;

  /// No description provided for @remotePair.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get remotePair;

  /// No description provided for @remotePairing.
  ///
  /// In en, this message translates to:
  /// **'Pairing…'**
  String get remotePairing;

  /// No description provided for @remotePaired.
  ///
  /// In en, this message translates to:
  /// **'Paired with {name}'**
  String remotePaired(String name);

  /// No description provided for @remotePairFailed.
  ///
  /// In en, this message translates to:
  /// **'Pairing failed: {error}'**
  String remotePairFailed(String error);

  /// No description provided for @remoteOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get remoteOnline;

  /// No description provided for @remoteOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get remoteOffline;

  /// No description provided for @remoteUnpair.
  ///
  /// In en, this message translates to:
  /// **'Unpair'**
  String get remoteUnpair;

  /// No description provided for @remoteNoComputer.
  ///
  /// In en, this message translates to:
  /// **'No computer paired.'**
  String get remoteNoComputer;

  /// No description provided for @remoteServer.
  ///
  /// In en, this message translates to:
  /// **'Phone connection'**
  String get remoteServer;

  /// No description provided for @remoteServerEnable.
  ///
  /// In en, this message translates to:
  /// **'Accept files from phones'**
  String get remoteServerEnable;

  /// No description provided for @remoteServerEnableHint.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Only the local network and Tailscale are accepted.'**
  String get remoteServerEnableHint;

  /// No description provided for @remoteAutoRun.
  ///
  /// In en, this message translates to:
  /// **'Run phone files automatically'**
  String get remoteAutoRun;

  /// No description provided for @remoteAutoRunHint.
  ///
  /// In en, this message translates to:
  /// **'Start as soon as a file arrives, using this computer\'s current model.'**
  String get remoteAutoRunHint;

  /// No description provided for @remoteServerAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get remoteServerAddresses;

  /// No description provided for @remoteServerPort.
  ///
  /// In en, this message translates to:
  /// **'Port {port}'**
  String remoteServerPort(String port);

  /// No description provided for @remoteShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show pairing code'**
  String get remoteShowCode;

  /// No description provided for @remoteCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Valid for 2 minutes and one phone.'**
  String get remoteCodeHint;

  /// No description provided for @remoteCodeInactive.
  ///
  /// In en, this message translates to:
  /// **'The pairing code is no longer valid.'**
  String get remoteCodeInactive;

  /// No description provided for @remoteDevices.
  ///
  /// In en, this message translates to:
  /// **'Paired phones'**
  String get remoteDevices;

  /// No description provided for @remoteNoDevices.
  ///
  /// In en, this message translates to:
  /// **'No phones paired.'**
  String get remoteNoDevices;

  /// No description provided for @remoteFirewallHint.
  ///
  /// In en, this message translates to:
  /// **'If the phone cannot connect, allow PocketASR through the Windows firewall.'**
  String get remoteFirewallHint;

  /// No description provided for @remoteInbox.
  ///
  /// In en, this message translates to:
  /// **'From phone'**
  String get remoteInbox;

  /// No description provided for @remoteOutbox.
  ///
  /// In en, this message translates to:
  /// **'Sent to computer'**
  String get remoteOutbox;

  /// No description provided for @remoteViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all tasks'**
  String get remoteViewAll;

  /// No description provided for @remoteStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to run'**
  String get remoteStatusPending;

  /// No description provided for @remoteStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Transcribing'**
  String get remoteStatusRunning;

  /// No description provided for @remoteStatusDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get remoteStatusDone;

  /// No description provided for @remoteStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get remoteStatusFailed;

  /// No description provided for @remoteStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get remoteStatusCancelled;

  /// No description provided for @remoteRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get remoteRun;

  /// No description provided for @remoteCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get remoteCancel;

  /// No description provided for @remoteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get remoteDelete;

  /// No description provided for @remoteViewText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get remoteViewText;

  /// No description provided for @remoteModelRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a model'**
  String get remoteModelRequired;

  /// No description provided for @remoteUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {percent}%'**
  String remoteUploading(int percent);

  /// No description provided for @remoteWaiting.
  ///
  /// In en, this message translates to:
  /// **'Sent, waiting for the computer'**
  String get remoteWaiting;

  /// No description provided for @remoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to this phone'**
  String get remoteSaved;

  /// No description provided for @remoteWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get remoteWithdraw;

  /// No description provided for @remoteWithdrawFailed.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal failed. Try again.'**
  String get remoteWithdrawFailed;

  /// No description provided for @remoteRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get remoteRetry;

  /// No description provided for @remoteDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get remoteDismiss;

  /// No description provided for @remoteMore.
  ///
  /// In en, this message translates to:
  /// **'{count} more'**
  String remoteMore(int count);

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateDownloadAndInstall.
  ///
  /// In en, this message translates to:
  /// **'Download and update'**
  String get updateDownloadAndInstall;

  /// No description provided for @updateInstallPath.
  ///
  /// In en, this message translates to:
  /// **'It replaces files in {path} and restarts the app.'**
  String updateInstallPath(String path);

  /// No description provided for @updateInProgress.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get updateInProgress;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String updateDownloading(int percent);

  /// No description provided for @updateDownloadingUnknown.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get updateDownloadingUnknown;

  /// No description provided for @updateExtracting.
  ///
  /// In en, this message translates to:
  /// **'Unpacking…'**
  String get updateExtracting;

  /// No description provided for @updateRestarting.
  ///
  /// In en, this message translates to:
  /// **'Restarting to finish…'**
  String get updateRestarting;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get updateFailed;

  /// No description provided for @updateStartupCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates on launch'**
  String get updateStartupCheck;

  /// No description provided for @sidebarCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get sidebarCollapse;

  /// No description provided for @sidebarExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get sidebarExpand;

  /// No description provided for @settingsDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsDownloads;

  /// No description provided for @downloadModelsSource.
  ///
  /// In en, this message translates to:
  /// **'Model source'**
  String get downloadModelsSource;

  /// No description provided for @downloadOfficial.
  ///
  /// In en, this message translates to:
  /// **'Official'**
  String get downloadOfficial;

  /// No description provided for @downloadHfMirror.
  ///
  /// In en, this message translates to:
  /// **'hf-mirror'**
  String get downloadHfMirror;

  /// No description provided for @downloadCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get downloadCustom;

  /// No description provided for @downloadCustomHost.
  ///
  /// In en, this message translates to:
  /// **'Custom host'**
  String get downloadCustomHost;

  /// No description provided for @downloadGithubPrefix.
  ///
  /// In en, this message translates to:
  /// **'GitHub mirror prefix'**
  String get downloadGithubPrefix;

  /// No description provided for @downloadSourceHint.
  ///
  /// In en, this message translates to:
  /// **'Mirrors only change the download URL. Files are still checked against the built-in SHA-256 or GitHub digest.'**
  String get downloadSourceHint;

  /// No description provided for @downloadSourceActive.
  ///
  /// In en, this message translates to:
  /// **'Active: {source}'**
  String downloadSourceActive(String source);

  /// No description provided for @settingsNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get settingsNetwork;

  /// No description provided for @proxySystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get proxySystem;

  /// No description provided for @proxyOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get proxyOff;

  /// No description provided for @proxyManualMode.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get proxyManualMode;

  /// No description provided for @proxyManualHint.
  ///
  /// In en, this message translates to:
  /// **'127.0.0.1:7890'**
  String get proxyManualHint;

  /// No description provided for @proxyModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Proxy mode'**
  String get proxyModeLabel;

  /// No description provided for @proxyAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Proxy address'**
  String get proxyAddressLabel;

  /// No description provided for @proxyActive.
  ///
  /// In en, this message translates to:
  /// **'Active: {value}'**
  String proxyActive(String value);

  /// No description provided for @proxyDirect.
  ///
  /// In en, this message translates to:
  /// **'Active: direct'**
  String get proxyDirect;

  /// No description provided for @proxySystemMissing.
  ///
  /// In en, this message translates to:
  /// **'No system proxy found, so the app connects directly.'**
  String get proxySystemMissing;

  /// No description provided for @proxyRefresh.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get proxyRefresh;

  /// No description provided for @proxyHint.
  ///
  /// In en, this message translates to:
  /// **'HTTP proxies only. For SOCKS, use a TUN-mode client.'**
  String get proxyHint;

  /// No description provided for @historySelectPrompt.
  ///
  /// In en, this message translates to:
  /// **'Select a transcript'**
  String get historySelectPrompt;

  /// No description provided for @modelQwen3WindowsOnly.
  ///
  /// In en, this message translates to:
  /// **'Qwen3 TensorRT is available on Windows only.'**
  String get modelQwen3WindowsOnly;

  /// No description provided for @modelsQwen3Hint.
  ///
  /// In en, this message translates to:
  /// **'Downloads the prebuilt runtime and builds the TensorRT engine once for this GPU. Later transcriptions reuse the installed files.'**
  String get modelsQwen3Hint;

  /// No description provided for @modelsQwen3NoGpu.
  ///
  /// In en, this message translates to:
  /// **'No supported NVIDIA GPU'**
  String get modelsQwen3NoGpu;

  /// No description provided for @modelsQwen3Install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get modelsQwen3Install;

  /// No description provided for @modelsQwen3Preparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get modelsQwen3Preparing;

  /// No description provided for @modelsQwen3DownloadingRuntime.
  ///
  /// In en, this message translates to:
  /// **'Downloading runtime'**
  String get modelsQwen3DownloadingRuntime;

  /// No description provided for @modelsQwen3DownloadingModel.
  ///
  /// In en, this message translates to:
  /// **'Downloading model files'**
  String get modelsQwen3DownloadingModel;

  /// No description provided for @modelsQwen3Building.
  ///
  /// In en, this message translates to:
  /// **'Building TensorRT engine for this GPU'**
  String get modelsQwen3Building;

  /// No description provided for @modelsQwen3Verifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying installation'**
  String get modelsQwen3Verifying;

  /// No description provided for @modelsQwen3Ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get modelsQwen3Ready;

  /// No description provided for @modelsQwen3NeedsRebuild.
  ///
  /// In en, this message translates to:
  /// **'Needs rebuild for this GPU or runtime'**
  String get modelsQwen3NeedsRebuild;

  /// No description provided for @modelsQwen3DeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} will be removed with its model files and GPU engines. The shared runtime is kept for other Qwen models.'**
  String modelsQwen3DeleteConfirmBody(String name);

  /// No description provided for @modelsQwen3UsageBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Model {model} · Engines {engine} · Shared runtime {runtime}'**
  String modelsQwen3UsageBreakdown(String model, String engine, String runtime);

  /// No description provided for @modelsQwen3RuntimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Qwen3 TensorRT shared runtime ({size})'**
  String modelsQwen3RuntimeTitle(String size);

  /// No description provided for @modelsQwen3BuilderRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove engine builder ({size})'**
  String modelsQwen3BuilderRemove(String size);

  /// No description provided for @modelsQwen3BuilderRemoveShort.
  ///
  /// In en, this message translates to:
  /// **'Remove builder'**
  String get modelsQwen3BuilderRemoveShort;

  /// No description provided for @modelsQwen3BuilderRemoved.
  ///
  /// In en, this message translates to:
  /// **'Engine builder removed. Installing or rebuilding a Qwen model downloads the runtime again.'**
  String get modelsQwen3BuilderRemoved;

  /// No description provided for @modelsQwen3BuilderConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove engine builder?'**
  String get modelsQwen3BuilderConfirmTitle;

  /// No description provided for @modelsQwen3BuilderConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Frees {size}. Installed models and engines keep working. Installing or rebuilding a Qwen model downloads the runtime package again.'**
  String modelsQwen3BuilderConfirmBody(String size);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
