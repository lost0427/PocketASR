// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get remoteRequired => '此项必填';

  @override
  String get remoteInvalidCode => '配对码为六位数字。';

  @override
  String get remoteInvalidPort => '端口范围为 1 至 65535。';

  @override
  String get modelLanguageZh => '中文';

  @override
  String get modelLanguageEn => '英文';

  @override
  String get modelLanguageYue => '粤语';

  @override
  String get modelLanguageJa => '日语';

  @override
  String get modelLanguageKo => '韩语';

  @override
  String get settingsInterfaceStyle => '界面风格';

  @override
  String get settingsMonet => '启用 Monet 颜色';

  @override
  String get settingsColors => '颜色';

  @override
  String get settingsColorsSummary => 'Monet、强调色与配色';

  @override
  String get themeColorSpec => '色彩标准';

  @override
  String get themeAmoled => 'AMOLED 深色';

  @override
  String get settingsAccent => '强调色';

  @override
  String get themeAccentYellow => '黄色';

  @override
  String get themeAccentOrange => '橙色';

  @override
  String get themeAccentRed => '红色';

  @override
  String get themeAccentMagenta => '品红';

  @override
  String get themeAccentPurple => '紫色';

  @override
  String get themeAccentBlue => '蓝色';

  @override
  String get themeAccentTeal => '青绿';

  @override
  String get themeAccentGreen => '绿色';

  @override
  String get themeDefaultColor => '默认';

  @override
  String get themeWallpaperColor => '壁纸取色';

  @override
  String get themeCustomColor => '自定义';

  @override
  String get themeWallpaperUnavailable => '此设备使用备用颜色生成壁纸配色。';

  @override
  String get themeEditColor => '自定义颜色';

  @override
  String get themeApplyColor => '应用颜色';

  @override
  String get themeHexColor => '十六进制颜色';

  @override
  String get themeInvalidColor => '请输入六位十六进制数字。';

  @override
  String get themePalette => '色彩风格';

  @override
  String get themePaletteTonal => '柔和色调';

  @override
  String get themePaletteNeutral => '中性';

  @override
  String get themePaletteVibrant => '鲜明';

  @override
  String get themePaletteExpressive => '浓郁';

  @override
  String get themePaletteRainbow => '彩虹';

  @override
  String get themePaletteFruit => '果色';

  @override
  String get themePaletteMonochrome => '单色';

  @override
  String get themePaletteFidelity => '保真';

  @override
  String get themePaletteContent => '内容配色';

  @override
  String get themePreview => '预览';

  @override
  String get recordStart => '录制音频';

  @override
  String get recordStop => '停止并使用录音';

  @override
  String get recordDiscard => '放弃录音';

  @override
  String get recordDiscardConfirm => '当前录音将被删除。';

  @override
  String get recordInProgress => '正在录音';

  @override
  String get recordEmpty => '未录到音频，请放弃本次录音后重试。';

  @override
  String get recordPermissionDenied => '未获得麦克风权限。请在系统设置中允许后重试。';

  @override
  String recordElapsed(int seconds) {
    return '录音中 $seconds 秒';
  }

  @override
  String modelsParameterCount(String count) {
    return '$count 百万参数';
  }

  @override
  String get modelsEngine => '引擎';

  @override
  String get modelsFamily => '模型系列';

  @override
  String get modelsQuant => '量化';

  @override
  String get modelsLanguages => '语言';

  @override
  String get modelsSize => '大小';

  @override
  String get appTitle => 'PocketASR';

  @override
  String get navTranscribe => '转录';

  @override
  String get navQueue => '队列';

  @override
  String get navHistory => '历史';

  @override
  String get navModels => '模型';

  @override
  String get navSettings => '设置';

  @override
  String get transcribeTitle => '转录';

  @override
  String get transcribeBody => '选择音频或视频文件，用设备上的引擎转成文字，并可一键复制。全程不联网。';

  @override
  String get transcribeChooseFile => '选择音频或视频文件';

  @override
  String get transcribeChangeFile => '更换文件';

  @override
  String get transcribeNoFile => '尚未选择音频或视频';

  @override
  String get transcribeFileHint => 'WAV、M4A、MP3、MP4、MKV，本地解码';

  @override
  String get fileTypeAudio => '音频';

  @override
  String get fileTypeVideo => '视频';

  @override
  String get fileTypeMedia => '音频或视频';

  @override
  String get mediaPickTitle => '选择媒体类型';

  @override
  String get transcribePickerUnavailable => '文件选择功能尚未接入。';

  @override
  String get transcribeEngineUnavailableTitle => '本地引擎不可用';

  @override
  String get transcribeEngineUnavailableBody =>
      '当前构建未包含本地语音引擎，暂时无法转录。界面不显示占位文本，音频保留在本机。';

  @override
  String get transcribeEngineSection => '引擎';

  @override
  String get transcribeModel => '模型';

  @override
  String get transcribeModelNone => '未选择';

  @override
  String get transcribeBackend => '后端';

  @override
  String get transcribeBackendCpu => 'CPU';

  @override
  String get transcribeStart => '开始转录';

  @override
  String get transcribeStartUnavailable => '当前构建无法进行转录。';

  @override
  String get transcribeProgress => '进度';

  @override
  String get transcribeProgressIdle => '等待开始';

  @override
  String get transcribeStageDecoding => '正在解码音频';

  @override
  String get transcribeStageAnalyzing => '准备音频';

  @override
  String get transcribeStageSegmenting => '正在切分音频';

  @override
  String get transcribeStageLoadingModel => '正在加载模型';

  @override
  String get transcribeStageTranscribing => '正在转录';

  @override
  String get transcribeStageFinalizing => '正在整理结果';

  @override
  String get transcribeMetrics => '实时指标';

  @override
  String get transcribeResult => '结果';

  @override
  String get transcribeResultEmpty => '转录文本会显示在这里。';

  @override
  String get transcribeCopy => '复制';

  @override
  String get transcribeCopied => '已复制到剪贴板';

  @override
  String get transcribeExportTxt => '导出 TXT';

  @override
  String get transcribeExported => '转录文本已导出';

  @override
  String get transcribeExportFailed => 'TXT 导出失败';

  @override
  String get transcribeChooseModel => '选择已下载模型';

  @override
  String get transcribeChangeModel => '更换模型';

  @override
  String get transcribeModelRequired => '开始前请先选择已下载的语音模型。';

  @override
  String get modelNeedsDecoder => '所选模型包不完整，请前往“模型”页重新下载。';

  @override
  String get modelNeedsVerifiedMnnBundle =>
      'MNN 模型只能从“模型”页下载并校验后使用，请在那里选择或下载完整模型包。';

  @override
  String get modelNeedsMnnTokens => '已校验的 MNN 模型包缺少词表文件，请前往“模型”页重新下载。';

  @override
  String get modelUnsupportedFormat =>
      '本版本不再支持该模型格式的语音识别，请前往“模型”页选择 sherpa-onnx 或 MNN 模型。';

  @override
  String get modelSelectionMissing => '上次选择的已下载模型已不在本机，请选择其他模型。';

  @override
  String get modelPickerTitle => '选择语音模型';

  @override
  String get modelPickerEmpty => '本机没有已下载的语音模型，请先前往“模型”页下载。';

  @override
  String get modelPickerManage => '打开模型页';

  @override
  String get metricCharsPerSec => '字/s';

  @override
  String get metricRtf => 'RTF';

  @override
  String get metricElapsed => '耗时';

  @override
  String get metricCpu => '本机 CPU';

  @override
  String get metricMemory => '本机内存';

  @override
  String get metricDecoder => '解码器';

  @override
  String get decoderHardware => '硬件';

  @override
  String get decoderSoftware => '软件';

  @override
  String get decoderUnknown => '未知';

  @override
  String get metricUnavailable => '—';

  @override
  String get queueTitle => '队列';

  @override
  String get queueBody => '一次排入多个文件，自由调整顺序，逐个查看进度。';

  @override
  String get queueAddAudio => '添加音频';

  @override
  String get queueChooseModel => '选择模型';

  @override
  String get queueRun => '运行队列';

  @override
  String get queueEmpty => '队列为空';

  @override
  String get queueModelRequired => '运行前请先选择已下载的语音模型。';

  @override
  String get queueStatusPending => '排队中';

  @override
  String get queueChooseTask => '选择队列任务';

  @override
  String get queueFollowTask => '跟随当前任务';

  @override
  String get queueOpen => '打开队列';

  @override
  String get queueStatusRunning => '运行中';

  @override
  String get queueStatusCancelling => '正在取消';

  @override
  String get queueStatusDone => '已完成';

  @override
  String get queueStatusFailed => '失败';

  @override
  String get queueStatusCancelled => '已取消';

  @override
  String get queueCancel => '取消';

  @override
  String get queueRetry => '重试';

  @override
  String get queueRemove => '移除';

  @override
  String get queueMoveUp => '上移';

  @override
  String get queueMoveDown => '下移';

  @override
  String get queueColumnFile => '文件';

  @override
  String get queueColumnStatus => '状态';

  @override
  String get engineBusyNote => '正在执行另一项转录，请等待其完成。';

  @override
  String get historyTitle => '历史';

  @override
  String get historyBody => '每条转录都保存在本地，可以搜索、再次复制，也能从回收站恢复。';

  @override
  String get historySearchHint => '搜索转录记录';

  @override
  String get historyScopeHistory => '历史';

  @override
  String get historyScopeTrash => '回收站';

  @override
  String get historyEmpty => '暂无转录记录';

  @override
  String get historyTrashEmpty => '回收站为空';

  @override
  String get historyCopy => '复制';

  @override
  String get historyCopied => '已复制到剪贴板';

  @override
  String historySelectedCount(int count) {
    return '已选择 $count 项';
  }

  @override
  String get historySelectAll => '全选';

  @override
  String get historySelectMultiple => '多选';

  @override
  String get historyDeselectAll => '取消全选';

  @override
  String historyCopiedMany(int count) {
    return '已复制 $count 条转录到剪贴板';
  }

  @override
  String get historyExportTxt => '导出 TXT';

  @override
  String historyExportedMany(int count) {
    return '已导出 $count 条转录';
  }

  @override
  String get historyExportFailed => 'TXT 导出失败';

  @override
  String get historyMoveToTrash => '移入回收站';

  @override
  String get historyRestore => '恢复';

  @override
  String get historyDeletePermanently => '永久删除';

  @override
  String get historyDeleteConfirmTitle => '永久删除？';

  @override
  String get historyDeleteConfirmBody => '该转录将从本机彻底删除，无法恢复。';

  @override
  String historyDeleteManyConfirmBody(int count) {
    return '这 $count 条转录将从本机彻底删除，无法恢复。';
  }

  @override
  String get historyDetailTitle => '转录详情';

  @override
  String get historyDetailCreated => '创建时间';

  @override
  String get historyDetailAudio => '音频';

  @override
  String get historySearchLiteral => '字面';

  @override
  String get historySearchSemantic => '语义';

  @override
  String get historySearchHybrid => '混合';

  @override
  String get historySearchSemanticOff => '选择已下载的向量模型后即可使用语义检索。';

  @override
  String get historyIndexing => '正在建立索引…';

  @override
  String get historyIndexFailed => '索引失败';

  @override
  String get historyIndexRetry => '重试';

  @override
  String get historyIndexRebuild => '重建索引';

  @override
  String historyIndexChunks(int done, int total) {
    return '$done/$total 段';
  }

  @override
  String historyIndexSpeed(int rate) {
    return '$rate 字/秒';
  }

  @override
  String historyIndexEta(String clock) {
    return '约剩 $clock';
  }

  @override
  String get modelsTitle => '模型';

  @override
  String get modelsBody => '管理设备上的语音模型，下载前先看清体积与量化档。';

  @override
  String get modelsDownload => '下载';

  @override
  String get modelsDownloading => '下载中';

  @override
  String get modelsCancel => '取消';

  @override
  String get modelsNotDownloadable => '不可下载';

  @override
  String get modelsDownloaded => '已下载';

  @override
  String get modelsNotDownloaded => '未下载';

  @override
  String get modelsDelete => '删除';

  @override
  String get modelsDeleteConfirmTitle => '删除已下载的模型？';

  @override
  String modelsDeleteConfirmBody(String name) {
    return '$name 将从本机删除，之后可以重新下载。';
  }

  @override
  String get modelsDownloadFailed => '下载失败';

  @override
  String get modelsTotalUsage => '本机占用';

  @override
  String get modelsNoModels => '没有可用模型';

  @override
  String get modelsAsrSection => '语音模型';

  @override
  String get modelsEmbeddingSection => '向量模型';

  @override
  String get modelsEmbeddingNote => '向量模型用于历史页的语义检索，不能用于转录。';

  @override
  String get modelsEmbeddingError => '无法加载向量模型：';

  @override
  String get modelsUse => '使用';

  @override
  String get modelsInUse => '使用中';

  @override
  String get modelsClose => '关闭';

  @override
  String get modelsBusyNote => '正在转录，停止后才能切换模型。';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsWindowsBackdrop => '窗口材质';

  @override
  String get windowsBackdropSolid => '纯色';

  @override
  String get windowsBackdropMica => 'Mica 云母';

  @override
  String get windowsBackdropAcrylic => 'Acrylic 毛玻璃';

  @override
  String get windowsBackdropUnavailable => '当前系统使用纯色窗口背景。';

  @override
  String get settingsGeneral => '常规';

  @override
  String get settingsLanguage => '语言';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '中文';

  @override
  String get settingsModel => '模型';

  @override
  String get settingsActiveModel => '当前模型';

  @override
  String get settingsActiveModelNone => '未选择';

  @override
  String get settingsPerformance => '性能';

  @override
  String get settingsThreads => '线程数';

  @override
  String settingsThreadsValue(int used, int max) {
    return '$used / $max';
  }

  @override
  String get settingsThreadsHint => '默认使用一半的 CPU 核心。';

  @override
  String get settingsDecoderPreference => '音频解码器';

  @override
  String get decoderPreferenceAutomatic => '自动';

  @override
  String get decoderPreferenceHardware => '优先硬件';

  @override
  String get decoderPreferenceSoftware => '优先软件';

  @override
  String get settingsDecoderPreferenceHint =>
      '仅影响 Android 的 MediaCodec 格式（如 AAC/M4A）。MP3、WAV、FLAC 由内置解码器处理。实际使用的 codec 会在解码后显示。';

  @override
  String get settingsChunking => '切割';

  @override
  String get settingsChunkMode => '模式';

  @override
  String get settingsChunkParameters => '模式参数';

  @override
  String get settingsConfigure => '配置';

  @override
  String get settingsChunkFixed => '固定时长';

  @override
  String get settingsChunkEnergy => '能量检测';

  @override
  String get settingsChunkSeconds => '分块时长';

  @override
  String settingsChunkSecondsValue(int seconds) {
    return '$seconds 秒';
  }

  @override
  String get settingsEnergyThreshold => '能量阈值';

  @override
  String get settingsSpeechPad => '语音补白';

  @override
  String settingsSpeechPadValue(int ms) {
    return '$ms 毫秒';
  }

  @override
  String get settingsChunkHint =>
      '能量检测按响度设置门限，并非神经 VAD。默认分块不重叠，本构建不合并接缝处的重复文本。';

  @override
  String get settingsChunkReset => '恢复默认切割';

  @override
  String get settingsTextCorrection => '文本修正';

  @override
  String get settingsMergePeriods => '合并连续句号';

  @override
  String get settingsMergePeriodsHint => '把连续的中文和英文句号合并成一个中文句号（。），单个句号保持不变。';

  @override
  String get settingsAbout => '关于';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get settingsAboutHint => '本地转录时，音频和文本均留在本机。';

  @override
  String get settingsPersistenceHint => '设置已保存在本机，重启后会恢复。';

  @override
  String get settingsData => '数据';

  @override
  String get settingsExportBackup => '导出数据与模型';

  @override
  String get settingsExportBackupHint => '将转录、设置和已下载模型写入一个 zip。';

  @override
  String get settingsImportBackup => '导入备份';

  @override
  String get settingsImportBackupHint => '用 zip 替换本机的数据和模型。';

  @override
  String get settingsBackupConfirmTitle => '导出备份？';

  @override
  String settingsBackupConfirmBody(String size) {
    return '将包含全部转录、设置以及 $size 的已下载模型。';
  }

  @override
  String get settingsBackupOverwriteTitle => '导入备份？';

  @override
  String get settingsBackupOverwriteBody => '这会替换本机全部转录、设置和已下载模型。';

  @override
  String get settingsBackupExported => '备份已保存';

  @override
  String get settingsBackupRestartTitle => '需要重启';

  @override
  String get settingsBackupRestartBody => '备份已就绪。关闭应用后完成恢复。';

  @override
  String get settingsBackupRestartLater => '稍后';

  @override
  String get settingsBackupRestartNow => '关闭应用';

  @override
  String get settingsBackupFailed => '备份失败';

  @override
  String get settingsUpdates => '更新';

  @override
  String get settingsCheckUpdates => '检查更新';

  @override
  String get settingsCheckUpdatesHint => '查找更新的 GitHub Release。';

  @override
  String get settingsUpToDate => '已是最新版本';

  @override
  String get settingsUpdateAvailableTitle => '有新版本';

  @override
  String settingsUpdateAvailableBody(String version) {
    return '新版本 $version 可用。';
  }

  @override
  String get settingsUpdateNotes => '更新说明';

  @override
  String get settingsUpdateDownload => '下载 APK';

  @override
  String get settingsUpdateFailed => '检查更新失败';

  @override
  String get benchTitle => '性能基准';

  @override
  String get benchIntro =>
      '对每个已下载的语音模型，在你选定的一段音频上各跑三次，数字才可比较。每行都复用转录页的同一套引擎路径与指标口径。';

  @override
  String get benchUnavailableTitle => '当前构建无法运行';

  @override
  String get benchUnavailableEngine => '本地语音引擎不可用，因此无法产生真实数据。';

  @override
  String get benchHonesty => '没有真实运行之前，不显示任何性能数字。';

  @override
  String get benchSample => '固定输入';

  @override
  String get benchNoAudio => '尚未选择音频';

  @override
  String get benchSampleHint => '整个矩阵共用同一个文件，因此行与行之间可以比较。基准测试不涉及追踪模型。';

  @override
  String get benchChooseAudio => '选择音频';

  @override
  String get benchChangeAudio => '更换音频';

  @override
  String get benchAudioRequired => '运行前请先选择音频文件。';

  @override
  String get benchMatrix => 'CPU 矩阵';

  @override
  String get benchCpuOnly => '本构建仅使用 CPU，不对 GPU 或 NPU 做基准。';

  @override
  String get benchFamily => '家族';

  @override
  String get benchQuant => '量化';

  @override
  String get benchStatus => '状态';

  @override
  String get benchStatusNotRun => '未运行';

  @override
  String get benchStatusRunning => '运行中';

  @override
  String get benchStatusDone => '已完成';

  @override
  String get benchStatusFailed => '失败';

  @override
  String get benchStatusCancelled => '已取消';

  @override
  String get benchNoModelsTitle => '没有已下载的语音模型';

  @override
  String get benchNoModelsBody => '请先在“模型”页下载语音模型，只有本机已有的模型才会参与基准测试。';

  @override
  String get benchResults => '结果';

  @override
  String get benchRun => '运行基准测试';

  @override
  String get benchCancel => '取消';

  @override
  String get benchRuns => '有效次数';

  @override
  String get benchNoResultsTitle => '暂无结果';

  @override
  String get benchNoResultsBody => '运行后会列出每个模型三次运行的中位墙钟、RTF 与字/s。在此之前保持为空。';

  @override
  String get benchExportJson => '导出 JSON';

  @override
  String get benchExportCsv => '导出 CSV';

  @override
  String get benchExportFailed => '导出失败';

  @override
  String get benchDecodeTitle => '解码速度对比';

  @override
  String get benchDecodeHint => '对同一文件分别用内置解码器与平台解码器各解码三次，取中位数。不运行语音模型。';

  @override
  String get benchDecodeRun => '对比解码器';

  @override
  String get benchDecodeBuiltin => '内置（dr_libs）';

  @override
  String get benchDecodePlatform => '平台（MediaCodec）';

  @override
  String get benchDecodeElapsed => '解码耗时';

  @override
  String get benchDecodeRealtime => '实时倍率';

  @override
  String get benchDecodeAudioRequired => '请先选择音频文件再对比。';

  @override
  String get benchEmbedTitle => '向量速度';

  @override
  String get benchEmbedHint =>
      '用已加载的向量模型对生成的中文样本分别做三次嵌入，按三种输入长度取中位数。这就是历史索引每段要付的代价：预算越小每字越快，但每段读到的上下文越短。';

  @override
  String get benchEmbedRun => '测量向量速度';

  @override
  String get benchEmbedUnavailable => '尚未加载向量模型。先在「模型」页选择一个再测量。';

  @override
  String benchEmbedTier(int tokens) {
    return '约 $tokens token';
  }

  @override
  String get benchExitHint => '连续点击标题七次可退出。';

  @override
  String get settingsChunkNeural => '神经 VAD';

  @override
  String get settingsVadHint =>
      '神经 VAD 在独立的 sherpa-onnx worker 上运行所选 VAD 模型，按模型识别到的语音切分，而不是按响度。该模型不承担 ASR 识别。';

  @override
  String get settingsVadModel => 'VAD 模型';

  @override
  String get settingsVadModelNone => '未选择';

  @override
  String get settingsVadThreshold => '语音阈值';

  @override
  String get settingsVadMinSilence => '最短静音';

  @override
  String get settingsVadMinSpeech => '最短语音';

  @override
  String get settingsVadMaxSeconds => '单段上限';

  @override
  String settingsVadSecondsValue(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get vadModelRequired => '请先在“模型”页选择已下载的 VAD 模型，才能使用神经 VAD。';

  @override
  String get modelsVadSection => 'VAD 模型';

  @override
  String get modelsVadNote => 'VAD 模型为神经切割模式检测语音边界，不能用于转录。';

  @override
  String get vadPreview => '语音预览';

  @override
  String get vadPreviewRun => '预览';

  @override
  String get vadPreviewAgain => '重新预览';

  @override
  String get vadPreviewing => '正在分析语音…';

  @override
  String vadPreviewSummary(int windows, String speech) {
    return '$windows 个窗口，共 $speech 秒语音';
  }

  @override
  String vadPreviewWindow(int index) {
    return '窗口 $index';
  }

  @override
  String vadPreviewSegment(String start, String end) {
    return '$start – $end 秒';
  }

  @override
  String get vadPreviewStale => '参数已更改，本次预览已过期，请重新预览。';

  @override
  String get transcribeCancel => '取消';

  @override
  String get transcribeCancelling => '正在取消…';

  @override
  String get comingSoon => '即将推出';

  @override
  String get remoteThisDevice => '这台手机';

  @override
  String get remoteSend => '发送到电脑转录';

  @override
  String get remoteSendAll => '全部发送到电脑';

  @override
  String get remoteSending => '正在发送…';

  @override
  String get remoteComputerHint => '电脑用它上面选好的模型转写这个文件，完成后文本自动回到手机。';

  @override
  String get remoteLink => '电脑协作';

  @override
  String get remoteLinkHint => '通过局域网或 Tailscale 与电脑版配对。';

  @override
  String get remoteAddComputer => '添加电脑';

  @override
  String get remoteScanHint => '用系统相机扫描电脑上的二维码，或手动填写地址和配对码。';

  @override
  String get remoteAddress => '地址';

  @override
  String get remotePort => '端口';

  @override
  String get remotePairCode => '配对码';

  @override
  String get remotePair => '配对';

  @override
  String get remotePairing => '正在配对…';

  @override
  String remotePaired(String name) {
    return '已配对 $name';
  }

  @override
  String remotePairFailed(String error) {
    return '配对失败：$error';
  }

  @override
  String get remoteOnline => '在线';

  @override
  String get remoteOffline => '离线';

  @override
  String get remoteUnpair => '解除配对';

  @override
  String get remoteNoComputer => '尚未配对电脑。';

  @override
  String get remoteServer => '手机连接';

  @override
  String get remoteServerEnable => '允许手机发送文件';

  @override
  String get remoteServerEnableHint => '默认关闭，仅接受局域网与 Tailscale 来源。';

  @override
  String get remoteAutoRun => '自动运行手机任务';

  @override
  String get remoteAutoRunHint => '收到文件立即用电脑当前模型开始转写。';

  @override
  String get remoteServerAddresses => '本机地址';

  @override
  String remoteServerPort(String port) {
    return '端口 $port';
  }

  @override
  String get remoteShowCode => '生成配对码';

  @override
  String get remoteCodeHint => '2 分钟内有效，仅限一台手机。';

  @override
  String get remoteCodeInactive => '配对码已失效。';

  @override
  String get remoteDevices => '已配对设备';

  @override
  String get remoteNoDevices => '没有已配对设备。';

  @override
  String get remoteFirewallHint => '如果手机连不上，请在 Windows 防火墙中放行 PocketASR。';

  @override
  String get remoteInbox => '来自手机';

  @override
  String get remoteOutbox => '发送到电脑的任务';

  @override
  String get remoteViewAll => '查看全部任务';

  @override
  String get remoteStatusPending => '等待运行';

  @override
  String get remoteStatusRunning => '转写中';

  @override
  String get remoteStatusDone => '已完成';

  @override
  String get remoteStatusFailed => '失败';

  @override
  String get remoteStatusCancelled => '已取消';

  @override
  String get remoteRun => '运行';

  @override
  String get remoteCancel => '取消';

  @override
  String get remoteDelete => '删除';

  @override
  String get remoteViewText => '查看文本';

  @override
  String get remoteModelRequired => '请先选择模型';

  @override
  String remoteUploading(int percent) {
    return '上传中 $percent%';
  }

  @override
  String get remoteWaiting => '已发送，等待电脑运行';

  @override
  String get remoteSaved => '已保存到本机';

  @override
  String get remoteWithdraw => '撤回';

  @override
  String get remoteWithdrawFailed => '撤回失败。请重试。';

  @override
  String get remoteRetry => '重试';

  @override
  String get remoteDismiss => '移除';

  @override
  String remoteMore(int count) {
    return '还有 $count 个';
  }

  @override
  String get updateLater => '稍后';

  @override
  String get updateDownloadAndInstall => '下载并更新';

  @override
  String updateInstallPath(String path) {
    return '将覆盖 $path 中的文件并重启应用。';
  }

  @override
  String get updateInProgress => '正在更新';

  @override
  String updateDownloading(int percent) {
    return '下载中 $percent%';
  }

  @override
  String get updateDownloadingUnknown => '正在下载…';

  @override
  String get updateExtracting => '正在解压…';

  @override
  String get updateRestarting => '即将重启完成更新…';

  @override
  String get updateFailed => '更新失败';

  @override
  String get updateStartupCheck => '启动时检查更新';

  @override
  String get sidebarCollapse => '收起侧边栏';

  @override
  String get sidebarExpand => '展开侧边栏';

  @override
  String get settingsDownloads => '下载';

  @override
  String get downloadModelsSource => '模型下载源';

  @override
  String get downloadOfficial => '官方';

  @override
  String get downloadHfMirror => 'hf-mirror';

  @override
  String get downloadCustom => '自定义';

  @override
  String get downloadCustomHost => '自定义 Host';

  @override
  String get downloadGithubPrefix => 'GitHub 加速前缀';

  @override
  String get downloadSourceHint => '镜像只改下载地址，文件仍按内置 SHA-256 或 GitHub 摘要校验。';

  @override
  String downloadSourceActive(String source) {
    return '当前生效：$source';
  }

  @override
  String get settingsNetwork => '网络';

  @override
  String get proxySystem => '跟随系统';

  @override
  String get proxyOff => '关闭';

  @override
  String get proxyManualMode => '手动';

  @override
  String get proxyManualHint => '127.0.0.1:7890';

  @override
  String get proxyModeLabel => '代理模式';

  @override
  String get proxyAddressLabel => '代理地址';

  @override
  String proxyActive(String value) {
    return '当前生效：$value';
  }

  @override
  String get proxyDirect => '当前生效：直连';

  @override
  String get proxySystemMissing => '未检测到系统代理，当前直连。';

  @override
  String get proxyRefresh => '重新检测';

  @override
  String get proxyHint => '仅支持 HTTP 代理。SOCKS 请使用 TUN 模式。';

  @override
  String get historySelectPrompt => '从左侧选择一条记录';

  @override
  String get modelQwen3WindowsOnly => 'Qwen3 TensorRT 仅支持 Windows。';

  @override
  String get modelsQwen3Hint =>
      '下载预编译运行时，并为当前显卡在本机构造一次 TensorRT 引擎。后续转写直接复用已安装文件。';

  @override
  String get modelsQwen3NoGpu => '没有可用的 NVIDIA 显卡';

  @override
  String get modelsQwen3Install => '安装';

  @override
  String get modelsQwen3Preparing => '准备中';

  @override
  String get modelsQwen3DownloadingRuntime => '下载运行时';

  @override
  String get modelsQwen3DownloadingModel => '下载模型文件';

  @override
  String get modelsQwen3Building => '为当前显卡构造 TensorRT 引擎';

  @override
  String get modelsQwen3Verifying => '验证安装';

  @override
  String get modelsQwen3Ready => '已就绪';

  @override
  String get modelsQwen3NeedsRebuild => '需要为当前显卡或运行时重新构造';

  @override
  String modelsQwen3DeleteConfirmBody(String name) {
    return '将删除 $name 的模型文件和显卡 engine，共享运行时保留供其他 Qwen 模型使用。';
  }

  @override
  String modelsQwen3UsageBreakdown(
    String model,
    String engine,
    String runtime,
  ) {
    return '模型 $model · 引擎 $engine · 共享运行时 $runtime';
  }

  @override
  String modelsQwen3RuntimeTitle(String size) {
    return 'Qwen3 TensorRT 共享运行时（$size）';
  }

  @override
  String modelsQwen3BuilderRemove(String size) {
    return '删除 engine 构造工具（$size）';
  }

  @override
  String get modelsQwen3BuilderRemoveShort => '删除构造工具';

  @override
  String get modelsQwen3BuilderRemoved =>
      'engine 构造工具已删除。安装或重建 Qwen 模型时会重新下载运行时。';

  @override
  String get modelsQwen3BuilderConfirmTitle => '删除 engine 构造工具？';

  @override
  String modelsQwen3BuilderConfirmBody(String size) {
    return '将释放 $size，已安装的模型和 engine 可继续使用；安装或重建 Qwen 模型时会重新下载运行时包。';
  }
}
