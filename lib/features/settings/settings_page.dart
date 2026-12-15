import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_miuix/miuix.dart' as miuix;
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/app_state.dart';
import '../../core/audio/audio_source.dart';
import '../../core/backup/backup_service.dart';
import '../../core/net/download_source.dart';
import '../../core/net/proxy.dart';
import '../../core/update/release_check.dart';
import '../../l10n/app_localizations.dart';
import '../bench/bench_page.dart';
import '../bench/seven_tap.dart';
import '../models/model_library.dart';
import '../models/model_picker.dart';
import '../remote/remote_widgets.dart';
import '../update/update_dialog.dart';
import 'appearance_settings.dart';
import 'settings_choice.dart';

/// Version shown in About. Keep in step with `pubspec.yaml` (`version:`).
const String settingsAppVersion = '1.3.1';

/// Settings tab: appearance, language, the active downloaded model, CPU thread
/// count and — on Android only — the decoder preference.
///
/// Controls write to [AppState], which persists user settings on this device.
/// Backend has no picker on purpose: the first release is CPU-only, and
/// [AppState.backend] already carries the value so one can be added later
/// without touching callers (plan D17).
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    this.modelLibrary,
    this.onManageModels,
    this.showDecoderPreference,
    this.showAndroidTools,
  });

  final ModelLibrary? modelLibrary;
  final VoidCallback? onManageModels;

  /// Overrides the Android-only decoder preference visibility (test seam).
  final bool? showDecoderPreference;

  /// Overrides the Android-only backup tools visibility (test seam).
  final bool? showAndroidTools;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    final state = AppStateScope.of(context);
    final android = defaultTargetPlatform == TargetPlatform.android;
    final showDecoder = showDecoderPreference ?? android;
    final showDataTools = showAndroidTools ?? android;
    final windows = fluent.FluentTheme.maybeOf(context) != null;

    final groups = <_SettingsGroup>[
      _SettingsGroup(l10n.settingsGeneral, [AppearanceSettings(state: state)]),
      _SettingsGroup(l10n.settingsModel, [
        _Card(
          rows: true,
          child: _ModelControl(
            state: state,
            modelLibrary: modelLibrary,
            onManageModels: onManageModels,
          ),
        ),
      ]),
      _SettingsGroup(l10n.settingsPerformance, [
        _Card(
          rows: true,
          child: Column(
            children: [
              Padding(
                padding: windows
                    ? EdgeInsets.zero
                    : const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: _ThreadsControl(state: state),
              ),
              if (showDecoder) _DecoderPreferenceControl(state: state),
            ],
          ),
        ),
      ]),
      _SettingsGroup(l10n.settingsChunking, [
        _Card(rows: true, child: _ChunkControl(state: state)),
      ]),
      _SettingsGroup(l10n.settingsTextCorrection, [
        _Card(
          rows: true,
          child: AppSwitchRow(
            secondary: AppIcon(
              Icons.auto_fix_high_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
            title: Text(l10n.settingsMergePeriods),
            subtitle: Text(l10n.settingsMergePeriodsHint),
            value: state.autoCorrectPeriods,
            onChanged: (value) => state.autoCorrectPeriods = value,
          ),
        ),
      ]),
      _SettingsGroup(android ? l10n.remoteLink : l10n.remoteServer, [
        _Card(
          child: android
              ? ComputerLinkSection(state: state)
              : HostServerSection(state: state),
        ),
      ]),
      _SettingsGroup(l10n.settingsDownloads, [
        _Card(rows: true, child: _DownloadSourceControl(state: state)),
      ]),
      if (windows)
        _SettingsGroup(l10n.settingsNetwork, [
          _Card(child: _ProxyControl(state: state)),
        ]),
      _SettingsGroup(l10n.settingsUpdates, [const _UpdatesSection()]),
      _SettingsGroup(l10n.settingsAbout, [
        _Card(
          rows: true,
          child: SevenTapGate(
            onTriggered: () => _openBench(context),
            child: windows
                ? Row(
                    children: [
                      AppIcon(
                        Icons.info_outline,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.settingsVersion(settingsAppVersion),
                          style: AppViewTheme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  )
                : MobileSettingRow(
                    leading: const AppIcon(Icons.info_outline, size: 22),
                    title: Text(l10n.settingsVersion(settingsAppVersion)),
                    subtitle: Text(l10n.settingsAboutHint),
                  ),
          ),
        ),
        if (windows) ...[
          const SizedBox(height: 8),
          Text(
            l10n.settingsAboutHint,
            style: AppViewTheme.of(context).textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        if (showDataTools) ...[
          const SizedBox(height: 20),
          _DataSection(modelLibrary: modelLibrary),
        ],
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              Icons.save_outlined,
              size: 18,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.settingsPersistenceHint,
                style: AppViewTheme.of(context).textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ]),
    ];

    final content = SingleChildScrollView(
      key: const PageStorageKey('settings'),
      padding: windows
          ? const EdgeInsets.fromLTRB(16, 8, 16, 32)
          : mobilePagePadding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: windows ? 880 : double.infinity,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, group) in groups.indexed) ...[
                if (index > 0) SizedBox(height: windows ? 20 : 16),
                _SectionLabel(group.label),
                const SizedBox(height: 8),
                ...group.children,
              ],
            ],
          ),
        ),
      ),
    );
    if (windows || miuix.MiuixTheme.maybeOf(context) != null) return content;
    return CardTheme(
      data: CardTheme.of(context).copyWith(color: scheme.surfaceBright),
      child: content,
    );
  }

  void _openBench(BuildContext context) {
    // Each catalog bundle gets its declared engine. Engines are reused within
    // the run and owned by the benchmark, so the user's selection is unchanged.
    final state = AppStateScope.of(context);
    openAppPage<void>(
      context,
      (_) => BenchPage(
        state: state,
        engineFactory: (id) =>
            state.engineRegistry.createAsr(id, threads: state.threads),
      ),
    );
  }
}

class _SettingsGroup {
  const _SettingsGroup(this.label, this.children);

  final String label;
  final List<Widget> children;
}

class _DownloadSourceControl extends StatefulWidget {
  const _DownloadSourceControl({required this.state});

  final AppState state;

  @override
  State<_DownloadSourceControl> createState() => _DownloadSourceControlState();
}

class _DownloadSourceControlState extends State<_DownloadSourceControl> {
  bool _prefixExpanded = false;
  late final TextEditingController _host = TextEditingController(
    text: widget.state.modelMirrorHost,
  );
  late final TextEditingController _prefix = TextEditingController(
    text: widget.state.githubPrefix,
  );

  @override
  void dispose() {
    _host.dispose();
    _prefix.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final source = state.downloadSource;
    final windows = fluent.FluentTheme.maybeOf(context) != null;
    final active = [
      if (source.huggingFaceHost != null)
        'huggingface.co → ${source.huggingFaceHost}'
      else if (windows)
        'huggingface.co',
      if (source.githubPrefixUrl.isNotEmpty)
        'github.com → ${source.githubPrefixUrl}'
      else if (windows)
        'github.com',
    ].join('  ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsChoice<ModelMirror>(
          title: l10n.downloadModelsSource,
          materialIcon: Icons.download_outlined,
          desktopTitle: Text(
            l10n.downloadModelsSource,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          value: state.modelMirror,
          options: {
            ModelMirror.official: l10n.downloadOfficial,
            ModelMirror.hfMirror: l10n.downloadHfMirror,
            ModelMirror.custom: l10n.downloadCustom,
          },
          onChanged: (value) => state.modelMirror = value,
        ),
        if (windows || state.modelMirror == ModelMirror.custom)
          Padding(
            padding: windows
                ? const EdgeInsets.only(top: 8)
                : const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AppTextField(
              controller: _host,
              label: l10n.downloadCustomHost,
              enabled: state.modelMirror == ModelMirror.custom,
              onChanged: (value) => state.modelMirrorHost = value,
            ),
          ),
        if (windows) ...[
          const SizedBox(height: 12),
          Text(
            l10n.downloadGithubPrefix,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
        ] else
          MobileSettingRow(
            leading: const AppIcon(Icons.link, size: 22),
            title: Text(l10n.downloadGithubPrefix),
            subtitle: !_prefixExpanded && state.githubPrefix.trim().isNotEmpty
                ? Text(
                    state.githubPrefix.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                : null,
            trailing: AppIcon(
              _prefixExpanded ? Icons.expand_less : Icons.expand_more,
              size: 20,
            ),
            onTap: () => setState(() => _prefixExpanded = !_prefixExpanded),
          ),
        Padding(
          padding: windows
              ? EdgeInsets.zero
              : const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (windows || _prefixExpanded) ...[
                AppTextField(
                  controller: _prefix,
                  label: 'https://ghfast.top/',
                  keyboardType: TextInputType.url,
                  onChanged: (value) => state.githubPrefix = value,
                ),
                const SizedBox(height: 8),
              ],
              Text(
                l10n.downloadSourceHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontSize: windows ? null : 13,
                  height: 1.5,
                ),
              ),
              if (active.isNotEmpty &&
                  (windows ||
                      _prefixExpanded ||
                      source.huggingFaceHost != null)) ...[
                const SizedBox(height: 6),
                if (windows)
                  AppTooltip(
                    message: l10n.downloadSourceActive(active),
                    child: Text(
                      l10n.downloadSourceActive(active),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  Text(
                    l10n.downloadSourceActive(active),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProxyControl extends StatefulWidget {
  const _ProxyControl({required this.state});

  final AppState state;

  @override
  State<_ProxyControl> createState() => _ProxyControlState();
}

class _ProxyControlState extends State<_ProxyControl> {
  late final TextEditingController _manual = TextEditingController(
    text: widget.state.proxyManual,
  );

  @override
  void dispose() {
    _manual.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final mode = state.proxyMode;
    final active = state.activeProxy;
    final label = switch (mode) {
      ProxyMode.off => l10n.proxyDirect,
      ProxyMode.system =>
        active.isEmpty ? l10n.proxySystemMissing : l10n.proxyActive(active),
      ProxyMode.manual =>
        active.isEmpty ? l10n.proxyDirect : l10n.proxyActive(active),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingChoice(
          title: Text(l10n.proxyModeLabel),
          subtitle: AppTooltip(
            message: label,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          control: AppSegments<ProxyMode>(
            expandedInsets: EdgeInsets.zero,
            segments: [
              ButtonSegment(
                value: ProxyMode.system,
                label: Text(l10n.proxySystem),
              ),
              ButtonSegment(value: ProxyMode.off, label: Text(l10n.proxyOff)),
              ButtonSegment(
                value: ProxyMode.manual,
                label: Text(l10n.proxyManualMode),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (selection) =>
                state.proxyMode = selection.first,
          ),
        ),
        _SettingChoice(
          title: Text(l10n.proxyAddressLabel),
          control: AppTextField(
            controller: _manual,
            label: l10n.proxyManualHint,
            enabled: mode == ProxyMode.manual,
            onChanged: (value) => state.proxyManual = value,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.proxyHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(width: 16),
            ActionButton.text(
              onPressed: mode == ProxyMode.system
                  ? state.refreshSystemProxy
                  : null,
              child: Text(l10n.proxyRefresh),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModelControl extends StatelessWidget {
  const _ModelControl({
    required this.state,
    required this.modelLibrary,
    required this.onManageModels,
  });

  final AppState state;
  final ModelLibrary? modelLibrary;
  final VoidCallback? onManageModels;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;

    final windows = fluent.FluentTheme.maybeOf(context) != null;
    final pick = state.engineBusy || modelLibrary == null
        ? null
        : () => showDownloadedModelPicker(
            context: context,
            library: modelLibrary!,
            state: state,
            onManageModels: onManageModels,
          );
    final model = SelectedModelName(
      library: modelLibrary,
      state: state,
      emptyLabel: l10n.settingsActiveModelNone,
      maxLines: 2,
      style: theme.textTheme.bodyMedium,
    );
    final choose = ActionButton.secondary(
      onPressed: pick,
      icon: const AppIcon(Icons.model_training_outlined),
      label: Text(
        state.modelSpec == null
            ? l10n.transcribeChooseModel
            : l10n.transcribeChangeModel,
      ),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (windows)
          AppSettingRow(
            title: Text(l10n.settingsActiveModel),
            subtitle: model,
            control: choose,
          )
        else
          ModelSelectionRow(
            library: modelLibrary,
            state: state,
            emptyLabel: l10n.transcribeChooseModel,
            onTap: pick,
          ),
        if (state.modelSelectionMissing)
          Padding(
            padding: windows
                ? const EdgeInsets.only(top: 4)
                : const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              l10n.modelSelectionMissing,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        if (windows && state.modelSpec != null) ...[
          const SizedBox(height: 4),
          Text(
            [state.engineId, state.modelFamily, state.modelQuant].join(' | '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _ThreadsControl extends StatelessWidget {
  const _ThreadsControl({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final max = state.maxThreads;
    final sliderMax = max < 2 ? 2 : max;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppNumericInput(
          title: l10n.settingsThreads,
          leading: AppIcon(
            Icons.memory,
            size: fluent.FluentTheme.maybeOf(context) == null ? 22 : 18,
            color: scheme.onSurfaceVariant,
          ),
          readout: l10n.settingsThreadsValue(state.threads, max),
          value: state.threads.toDouble(),
          min: 1,
          max: sliderMax.toDouble(),
          divisions: sliderMax - 1,
          label: '${state.threads}',
          onChanged: (value) => state.threads = value.round(),
          // Only on release: the embedding worker re-reads the model per
          // reload, so a drag must not rebuild it once per step.
          onChangeEnd: (value) => state.applyThreads(),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.settingsThreadsHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _DecoderPreferenceControl extends StatelessWidget {
  const _DecoderPreferenceControl({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsChoice<AudioDecoderPreference>(
          title: l10n.settingsDecoderPreference,
          leading: const AppIcon(Icons.audio_file_outlined, size: 22),
          value: state.audioDecoderPreference,
          options: {
            AudioDecoderPreference.automatic: l10n.decoderPreferenceAutomatic,
            AudioDecoderPreference.preferHardware:
                l10n.decoderPreferenceHardware,
            AudioDecoderPreference.preferSoftware:
                l10n.decoderPreferenceSoftware,
          },
          onChanged: (value) => state.audioDecoderPreference = value,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            l10n.settingsDecoderPreferenceHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChunkControl extends StatelessWidget {
  const _ChunkControl({required this.state});

  final AppState state;

  /// Two decimals for the VAD's sub-second knobs, trimmed of a trailing zero.
  String _seconds(double value) {
    final text = value.toStringAsFixed(2);
    return text.endsWith('0') ? text.substring(0, text.length - 1) : text;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final strategy = state.chunkStrategy;
    final windows = fluent.FluentTheme.maybeOf(context) != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsChoice<ChunkStrategy>(
          title: l10n.settingsChunkMode,
          materialIcon: Icons.tune,
          desktopTitle: _ControlLabel(l10n.settingsChunkMode),
          value: strategy,
          options: {
            ChunkStrategy.fixed: l10n.settingsChunkFixed,
            ChunkStrategy.energy: l10n.settingsChunkEnergy,
            ChunkStrategy.neural: l10n.settingsChunkNeural,
          },
          onChanged: (value) => state.chunkStrategy = value,
        ),
        if (windows)
          AppSettingRow(
            title: Text(l10n.settingsChunkParameters),
            control: ActionButton.secondary(
              onPressed: () => _openParameters(context),
              child: Text(l10n.settingsConfigure),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: AnimatedSize(
              alignment: Alignment.topCenter,
              duration: const Duration(milliseconds: 180),
              child: _parameters(context),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 4),
            child: Align(
              alignment: Alignment.centerRight,
              child: ActionButton.text(
                onPressed: state.resetChunkSettings,
                icon: const AppIcon(Icons.restart_alt, size: 18),
                label: Text(l10n.settingsChunkReset),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _openParameters(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return showAppDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(l10n.settingsChunkParameters),
        content: ListenableBuilder(
          listenable: state,
          builder: (context, _) => _parameters(context),
        ),
        actions: [
          ActionButton.text(
            onPressed: state.resetChunkSettings,
            child: Text(l10n.settingsChunkReset),
          ),
          ActionButton.secondary(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.modelsClose),
          ),
        ],
      ),
    );
  }

  Widget _parameters(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final strategy = state.chunkStrategy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        switch (strategy) {
          ChunkStrategy.fixed => _fixedControls(context),
          ChunkStrategy.energy => _energyControls(context),
          ChunkStrategy.neural => _vadControls(context),
        },
        const SizedBox(height: 4),
        Text(
          strategy == ChunkStrategy.neural
              ? l10n.settingsVadHint
              : l10n.settingsChunkHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _fixedControls(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppNumericInput(
          title: l10n.settingsChunkSeconds,
          value: state.chunkSeconds,
          min: AppState.minChunkSeconds,
          max: AppState.maxChunkSeconds,
          divisions: ((AppState.maxChunkSeconds - AppState.minChunkSeconds) / 5)
              .round(),
          label: l10n.settingsChunkSecondsValue(state.chunkSeconds.round()),
          onChanged: (value) => state.chunkSeconds = value,
        ),
      ],
    );
  }

  Widget _energyControls(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppNumericInput(
          title: l10n.settingsEnergyThreshold,
          value: state.energyThreshold,
          min: AppState.minEnergyThreshold,
          max: AppState.maxEnergyThreshold,
          divisions:
              ((AppState.maxEnergyThreshold - AppState.minEnergyThreshold) /
                      0.001)
                  .round(),
          label: state.energyThreshold.toStringAsFixed(3),
          onChanged: (value) => state.energyThreshold = value,
        ),
        SizedBox(height: fluent.FluentTheme.maybeOf(context) == null ? 12 : 4),
        AppNumericInput(
          title: l10n.settingsSpeechPad,
          value: state.speechPadMs.toDouble(),
          min: 0,
          max: AppState.maxSpeechPadMs.toDouble(),
          divisions: AppState.maxSpeechPadMs ~/ 25,
          label: l10n.settingsSpeechPadValue(state.speechPadMs),
          onChanged: (value) => state.speechPadMs = value.round(),
        ),
      ],
    );
  }

  Widget _vadControls(BuildContext context) {
    final gap = SizedBox(
      height: fluent.FluentTheme.maybeOf(context) == null ? 12 : 4,
    );
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final scheme = theme.colorScheme;
    final modelName = state.vadModelPath == null
        ? l10n.settingsVadModelNone
        : state.vadModelPath!.split(RegExp(r'[\\/]')).last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ControlLabel(l10n.settingsVadModel),
        const SizedBox(height: 6),
        Text(modelName, style: theme.textTheme.bodyMedium),
        if (!state.neuralVadReady) ...[
          const SizedBox(height: 4),
          Text(
            l10n.vadModelRequired,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ],
        const SizedBox(height: 12),
        AppNumericInput(
          title: l10n.settingsVadThreshold,
          value: state.vadThreshold,
          min: AppState.minVadThreshold,
          max: AppState.maxVadThreshold,
          divisions: 18,
          label: state.vadThreshold.toStringAsFixed(2),
          onChanged: (value) => state.vadThreshold = value,
        ),
        gap,
        AppNumericInput(
          title: l10n.settingsVadMinSilence,
          value: state.vadMinSilenceSeconds,
          min: AppState.minVadMinSilence,
          max: AppState.maxVadMinSilence,
          divisions: 49,
          label: l10n.settingsVadSecondsValue(
            _seconds(state.vadMinSilenceSeconds),
          ),
          onChanged: (value) => state.vadMinSilenceSeconds = value,
        ),
        gap,
        AppNumericInput(
          title: l10n.settingsVadMinSpeech,
          value: state.vadMinSpeechSeconds,
          min: AppState.minVadMinSpeech,
          max: AppState.maxVadMinSpeech,
          divisions: 99,
          label: l10n.settingsVadSecondsValue(
            _seconds(state.vadMinSpeechSeconds),
          ),
          onChanged: (value) => state.vadMinSpeechSeconds = value,
        ),
        gap,
        AppNumericInput(
          title: l10n.settingsSpeechPad,
          value: state.vadPadMs.toDouble(),
          min: 0,
          max: AppState.maxVadPadMs.toDouble(),
          divisions: AppState.maxVadPadMs ~/ 25,
          label: l10n.settingsSpeechPadValue(state.vadPadMs),
          onChanged: (value) => state.vadPadMs = value.round(),
        ),
        gap,
        AppNumericInput(
          title: l10n.settingsVadMaxSeconds,
          value: state.vadMaxSeconds,
          min: AppState.minVadMaxSeconds,
          max: AppState.maxVadMaxSeconds,
          divisions: 23,
          label: l10n.settingsVadSecondsValue(_seconds(state.vadMaxSeconds)),
          onChanged: (value) => state.vadMaxSeconds = value,
        ),
      ],
    );
  }
}

/// Rounded card matching the transcribe/models surfaces.
class _UpdatesSection extends StatefulWidget {
  const _UpdatesSection();

  @override
  State<_UpdatesSection> createState() => _UpdatesSectionState();
}

class _UpdatesSectionState extends State<_UpdatesSection> {
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    final state = AppStateScope.of(context);
    setState(() => _checking = true);
    try {
      final info = await ReleaseChecker(currentVersion: settingsAppVersion)
          .check();
      if (!mounted) return;
      if (info == null) {
        feedback.show(l10n.settingsUpToDate);
        return;
      }
      await handleAvailableUpdate(context, state, info);
    } catch (error) {
      if (!mounted) return;
      feedback.show('${l10n.settingsUpdateFailed}: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = AppStateScope.of(context);
    final windows = fluent.FluentTheme.maybeOf(context) != null;
    final loading = _checking
        ? const SizedBox.square(
            dimension: 18,
            child: AppSpinner(strokeWidth: 2),
          )
        : null;
    return _Card(
      rows: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (windows)
            AppSettingRow(
              title: Text(l10n.settingsCheckUpdates),
              control: AppIconButton(
                icon:
                    loading ??
                    const AppIcon(fluent.WindowsIcons.refresh, size: 18),
                tooltip: l10n.settingsCheckUpdates,
                onPressed: _checking ? null : _check,
              ),
            )
          else
            MobileSettingRow(
              leading: const AppIcon(
                Icons.system_update_alt_outlined,
                size: 22,
              ),
              title: Text(l10n.settingsCheckUpdates),
              subtitle: Text(l10n.settingsCheckUpdatesHint),
              trailing: loading ?? const AppIcon(Icons.chevron_right, size: 20),
              enabled: !_checking,
              onTap: _check,
            ),
          if (windows)
            AppSwitchRow(
              title: Text(l10n.updateStartupCheck),
              value: state.updateCheckStartup,
              onChanged: (value) => state.updateCheckStartup = value,
            ),
        ],
      ),
    );
  }
}

class _DataSection extends StatefulWidget {
  const _DataSection({required this.modelLibrary});

  final ModelLibrary? modelLibrary;

  @override
  State<_DataSection> createState() => _DataSectionState();
}

class _DataSectionState extends State<_DataSection> {
  bool _busy = false;
  BackupProgress? _progress;
  StreamSubscription<BackupProgress>? _progressSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted) return;
        final documents = await getApplicationDocumentsDirectory();
        final error = BackupService.takeRestoreError(documents.path);
        if (error == null || !mounted) return;
        final l10n = AppLocalizations.of(context);
        AppFeedback(context).show('${l10n.settingsBackupFailed}: $error');
      } catch (_) {
        // path_provider is unavailable in widget tests; nothing to surface.
      }
    });
  }

  @override
  void dispose() {
    _progressSub?.cancel();
    super.dispose();
  }

  Future<BackupService?> _create() async {
    final library = widget.modelLibrary;
    if (library == null) return null;
    final state = AppStateScope.of(context);
    return BackupService.create(
      database: state.database,
      library: library,
      appVersion: settingsAppVersion,
    );
  }

  void _listen(BackupService service) {
    _progressSub?.cancel();
    _progress = null;
    _progressSub = service.progress.listen((value) {
      if (mounted) setState(() => _progress = value);
    });
  }

  Future<void> _export() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    setState(() => _busy = true);
    try {
      final service = await _create();
      if (service == null) return;
      final plan = await service.plan();
      if (!mounted) return;
      final confirmed = await showAppDialog<bool>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(l10n.settingsBackupConfirmTitle),
          content: Text(
            l10n.settingsBackupConfirmBody(_formatBytes(plan.totalBytes)),
          ),
          actions: [
            ActionButton.text(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.modelsCancel),
            ),
            ActionButton.primary(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.settingsExportBackup),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      _listen(service);
      final saved = await service.export(plan);
      if (!mounted) return;
      if (saved) {
        feedback.show(l10n.settingsBackupExported);
      }
    } catch (error) {
      if (!mounted) return;
      feedback.show('${l10n.settingsBackupFailed}: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
      await _progressSub?.cancel();
      _progressSub = null;
    }
  }

  Future<void> _import() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final feedback = AppFeedback(context);
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.settingsBackupOverwriteTitle),
        content: Text(l10n.settingsBackupOverwriteBody),
        actions: [
          ActionButton.text(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.modelsCancel),
          ),
          ActionButton.primary(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsImportBackup),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final service = await _create();
      if (service == null) return;
      _listen(service);
      final staged = await service.pickAndStage();
      if (!mounted || staged == null) return;
      await showAppDialog<void>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(l10n.settingsBackupRestartTitle),
          content: Text(l10n.settingsBackupRestartBody),
          actions: [
            ActionButton.text(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.settingsBackupRestartLater),
            ),
            ActionButton.primary(
              onPressed: () {
                Navigator.of(context).pop();
                SystemNavigator.pop();
              },
              child: Text(l10n.settingsBackupRestartNow),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!mounted) return;
      feedback.show('${l10n.settingsBackupFailed}: $error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _progress = null;
        });
      }
      await _progressSub?.cancel();
      _progressSub = null;
    }
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1 << 30) {
      return '${(bytes / (1 << 30)).toStringAsFixed(1)} GB';
    }
    if (bytes >= 1 << 20) {
      return '${(bytes / (1 << 20)).toStringAsFixed(1)} MB';
    }
    if (bytes >= 1 << 10) {
      return '${(bytes / (1 << 10)).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final enabled = !_busy && widget.modelLibrary != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(l10n.settingsData),
        const SizedBox(height: 8),
        _Card(
          rows: true,
          child: Column(
            children: [
              MobileSettingRow(
                leading: const AppIcon(Icons.archive_outlined, size: 22),
                title: Text(l10n.settingsExportBackup),
                subtitle: Text(l10n.settingsExportBackupHint),
                enabled: enabled,
                onTap: _export,
              ),
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 52),
                child: AppDivider(height: 1),
              ),
              MobileSettingRow(
                leading: const AppIcon(Icons.unarchive_outlined, size: 22),
                title: Text(l10n.settingsImportBackup),
                subtitle: Text(l10n.settingsImportBackupHint),
                enabled: enabled,
                onTap: _import,
              ),
              if (_busy)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: AppProgress(value: _progress?.fraction),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.rows = false});

  final Widget child;
  final bool rows;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: AppSurface(
      padding: fluent.FluentTheme.maybeOf(context) != null
          ? const EdgeInsets.all(16)
          : rows
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: child,
    ),
  );
}

class _SettingChoice extends StatelessWidget {
  const _SettingChoice({
    required this.title,
    required this.control,
    this.subtitle,
  });

  final Widget title;
  final Widget control;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    if (fluent.FluentTheme.maybeOf(context) != null) {
      return AppSettingRow(
        title: title,
        subtitle: subtitle,
        control: SizedBox(width: AppSettingRow.controlWidth, child: control),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [title, ?subtitle, const SizedBox(height: 8), control],
    );
  }
}

class _ControlLabel extends StatelessWidget {
  const _ControlLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = AppViewTheme.of(context);
    return Text(text, style: theme.textTheme.titleMedium);
  }
}
