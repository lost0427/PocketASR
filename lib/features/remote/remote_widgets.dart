import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

import '../../app/components.dart';

import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

import '../../app/app_state.dart';
import '../../l10n/app_localizations.dart';
import '../../remote/remote_job_repo.dart';
import '../../remote/remote_outbox.dart';
import '../../remote/remote_protocol.dart';

class RemoteTargetBar extends StatelessWidget {
  const RemoteTargetBar({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (state.remoteHosts.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        AppChoice(
          label: Text(l10n.remoteThisDevice),
          selected: state.remoteTarget == null,
          onSelected: (_) => state.remoteTarget = null,
        ),
        for (final host in state.remoteHosts)
          AppChoice(
            avatar: AppIcon(
              state.hostOnline(host.id)
                  ? Icons.computer
                  : Icons.computer_outlined,
              size: 16,
            ),
            label: Text(host.name),
            selected: state.remoteTarget == host.id,
            onSelected: (_) => state.remoteTarget = host.id,
          ),
      ],
    );
  }
}

String remoteStageText(AppLocalizations l10n, String? stage) => switch (stage) {
  'decoding' => l10n.transcribeStageDecoding,
  'analyzing' => l10n.transcribeStageAnalyzing,
  'segmenting' => l10n.transcribeStageSegmenting,
  'loadingModel' => l10n.transcribeStageLoadingModel,
  'transcribing' => l10n.transcribeStageTranscribing,
  'finalizing' => l10n.transcribeStageFinalizing,
  _ => l10n.remoteStatusRunning,
};

class RemoteOutboxCard extends StatelessWidget {
  const RemoteOutboxCard({
    super.key,
    required this.state,
    this.hostId,
    this.onViewAll,
  });

  final AppState state;
  final String? hostId;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: state.remoteOutbox,
      builder: (context, _) {
        final items = [
          for (final item in state.remoteOutbox.items)
            if (hostId == null || item.hostId == hostId) item,
        ];
        if (items.isEmpty) return const SizedBox.shrink();
        final shown = onViewAll == null ? items : items.take(3).toList();
        return AppSurface(
          padding: EdgeInsets.zero,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RemoteListHeading(l10n.remoteOutbox),
              for (final item in shown)
                AppListRow(
                  dense: true,
                  leading: AppIcon(_icon(item.status), color: scheme.primary),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    item.withdrawing
                        ? l10n.transcribeCancelling
                        : item.withdrawFailed
                        ? '${l10n.remoteWithdrawFailed}\n${_line(l10n, item)}'
                        : _line(l10n, item),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.text != null)
                        AppIconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.transcribeCopy,
                          icon: const AppIcon(
                            Icons.copy_all_outlined,
                            size: 18,
                          ),
                          onPressed: () => Clipboard.setData(
                            ClipboardData(text: item.text!),
                          ),
                        ),
                      if (item.status == OutboxStatus.failed &&
                          item.sourcePath != null)
                        AppIconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.remoteRetry,
                          icon: const AppIcon(Icons.refresh, size: 18),
                          onPressed: () => state.remoteOutbox.retry(item),
                        ),
                      if (item.status == OutboxStatus.waiting ||
                          item.status == OutboxStatus.running)
                        AppIconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.remoteWithdraw,
                          icon: const AppIcon(Icons.cancel_outlined, size: 18),
                          onPressed: item.withdrawing
                              ? null
                              : () => state.remoteOutbox.withdraw(item),
                        ),
                      if (item.status == OutboxStatus.done ||
                          item.status == OutboxStatus.cancelled ||
                          item.status == OutboxStatus.failed)
                        AppIconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.remoteDismiss,
                          icon: const AppIcon(Icons.close, size: 18),
                          onPressed: () => state.remoteOutbox.dismiss(item),
                        ),
                    ],
                  ),
                ),
              if (items.length > shown.length)
                _RemoteViewAll(onPressed: onViewAll!),
            ],
          ),
        );
      },
    );
  }

  String _line(AppLocalizations l10n, OutboxItem item) => switch (item.status) {
    OutboxStatus.uploading => l10n.remoteUploading(
      item.totalBytes == 0 ? 0 : (item.uploadedBytes * 100 ~/ item.totalBytes),
    ),
    OutboxStatus.waiting => l10n.remoteWaiting,
    OutboxStatus.running =>
      '${remoteStageText(l10n, item.stage)}'
          '${item.ratio == null ? '' : ' ${(item.ratio! * 100).round()}%'}',
    OutboxStatus.done => l10n.remoteSaved,
    OutboxStatus.cancelled => l10n.remoteStatusCancelled,
    OutboxStatus.failed => item.error ?? l10n.remoteStatusFailed,
  };

  IconData _icon(OutboxStatus status) => switch (status) {
    OutboxStatus.uploading => Icons.upload,
    OutboxStatus.waiting => Icons.schedule,
    OutboxStatus.running => Icons.sync,
    OutboxStatus.done => Icons.check_circle,
    OutboxStatus.failed => Icons.error_outline,
    OutboxStatus.cancelled => Icons.cancel,
  };
}

class RemoteInboxSection extends StatelessWidget {
  const RemoteInboxSection({
    super.key,
    required this.state,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 12),
    this.onViewAll,
  });

  final AppState state;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: state.remoteJobs,
      builder: (context, _) {
        final jobs = state.remoteJobs.listAll();
        if (jobs.isEmpty) return const SizedBox.shrink();
        final shown = onViewAll == null ? jobs : jobs.take(3);
        return AppSurface(
          padding: EdgeInsets.zero,
          margin: margin,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _RemoteListHeading(l10n.remoteInbox),
              for (final job in shown) _row(context, l10n, scheme, job),
              if (onViewAll != null && jobs.length > 3)
                _RemoteViewAll(onPressed: onViewAll!),
            ],
          ),
        );
      },
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
    RemoteJob job,
  ) {
    final canRun =
        job.status == RemoteJobStatus.pending &&
        !state.engineBusy &&
        state.modelSpec != null &&
        state.modelSelectionProblem == null;
    return AppListRow(
      dense: true,
      leading: AppIcon(_icon(job.status), color: scheme.primary),
      title: Text(job.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        _line(l10n, job),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (job.status == RemoteJobStatus.pending)
            ActionButton.text(
              onPressed: canRun ? () => state.runRemoteJob(job) : null,
              child: Text(
                state.modelSpec == null
                    ? l10n.remoteModelRequired
                    : l10n.remoteRun,
              ),
            ),
          if (job.status == RemoteJobStatus.running)
            AppIconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.remoteCancel,
              icon: const AppIcon(Icons.cancel_outlined, size: 18),
              onPressed: () => state.cancelRemoteJob(job.id),
            ),
          if (job.status == RemoteJobStatus.done)
            AppIconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.remoteViewText,
              icon: const AppIcon(Icons.article_outlined, size: 18),
              onPressed: () => _showText(context, l10n, job),
            ),
          if (job.status != RemoteJobStatus.running)
            AppIconButton(
              visualDensity: VisualDensity.compact,
              tooltip: l10n.remoteDelete,
              icon: const AppIcon(Icons.close, size: 18),
              onPressed: () => state.remoteJobs.delete(job.id),
            ),
        ],
      ),
    );
  }

  String _line(AppLocalizations l10n, RemoteJob job) {
    if (job.status == RemoteJobStatus.pending) return l10n.remoteStatusPending;
    if (job.status == RemoteJobStatus.failed) {
      return job.error ?? l10n.remoteStatusFailed;
    }
    if (job.status == RemoteJobStatus.cancelled) {
      return l10n.remoteStatusCancelled;
    }
    if (job.status == RemoteJobStatus.done) {
      return '${l10n.remoteStatusDone}  ${job.modelFamily ?? ''} '
          '${job.modelQuant ?? ''}';
    }
    final stage = remoteStageText(l10n, job.stage);
    final ratio = job.ratio;
    return ratio == null ? stage : '$stage ${(ratio * 100).round()}%';
  }

  IconData _icon(RemoteJobStatus status) => switch (status) {
    RemoteJobStatus.pending => Icons.schedule,
    RemoteJobStatus.running => Icons.sync,
    RemoteJobStatus.done => Icons.check_circle,
    RemoteJobStatus.failed => Icons.error_outline,
    RemoteJobStatus.cancelled => Icons.cancel,
  };

  Future<void> _showText(
    BuildContext context,
    AppLocalizations l10n,
    RemoteJob job,
  ) => showAppDialog<void>(
    context: context,
    builder: (context) => AppDialog(
      title: Text(job.title),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(child: AppSelectableText(job.text ?? '')),
      ),
      actions: [
        ActionButton.text(
          onPressed: () {
            if (job.text != null) {
              Clipboard.setData(ClipboardData(text: job.text!));
            }
          },
          child: Text(l10n.transcribeCopy),
        ),
        ActionButton.primary(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

class _RemoteListHeading extends StatelessWidget {
  const _RemoteListHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
    child: Text(label, style: AppViewTheme.of(context).textTheme.titleMedium),
  );
}

class _RemoteViewAll extends StatelessWidget {
  const _RemoteViewAll({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: ActionButton.text(
      onPressed: onPressed,
      child: Text(AppLocalizations.of(context).remoteViewAll),
    ),
  );
}

class HostServerSection extends StatefulWidget {
  const HostServerSection({super.key, required this.state});

  final AppState state;

  @override
  State<HostServerSection> createState() => _HostServerSectionState();
}

class _HostServerSectionState extends State<HostServerSection> {
  List<String> _addresses = const [];
  String? _selected;
  bool _openingPairing = false;

  Future<void> _loadAddresses() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final addresses = [
        for (final interface in interfaces)
          for (final address in interface.addresses) address.address,
      ]..sort((a, b) => _rank(a).compareTo(_rank(b)));
      if (!mounted) return;
      _addresses = addresses;
      if (!addresses.contains(_selected)) _selected = addresses.firstOrNull;
    } catch (_) {}
  }

  static int _rank(String address) {
    if (address.startsWith('192.168.')) return 0;
    if (address.startsWith('10.')) return 1;
    if (address.startsWith('172.')) return 2;
    if (address.startsWith('100.')) return 3;
    return 4;
  }

  Future<void> _showPairing() async {
    if (_openingPairing) return;
    _openingPairing = true;
    try {
      await _openPairingDialog();
    } finally {
      _openingPairing = false;
    }
  }

  Future<void> _openPairingDialog() async {
    final state = widget.state;
    await _loadAddresses();
    if (!mounted || !state.remoteServerEnabled) return;
    final l10n = AppLocalizations.of(context);
    if (state.remoteServer.pairCode.isEmpty) state.remoteServer.startPairing();
    await showAppDialog<void>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(l10n.remotePairCode),
        content: ListenableBuilder(
          listenable: state.remoteServer,
          builder: (context, _) => StatefulBuilder(
            builder: (context, update) {
              final code = state.remoteServer.pairCode;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.remoteServerPort('$remoteDefaultPort')),
                  const SizedBox(height: 8),
                  Text(l10n.remoteServerAddresses),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final address in _addresses)
                        AppChoice(
                          label: Text(address),
                          selected: _selected == address,
                          onSelected: (_) => update(() => _selected = address),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (code.isEmpty) ...[
                    Text(l10n.remoteCodeInactive),
                    const SizedBox(height: 8),
                    ActionButton.secondary(
                      onPressed: state.remoteServer.startPairing,
                      child: Text(l10n.remoteShowCode),
                    ),
                  ] else ...[
                    Wrap(
                      spacing: 16,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (_selected != null)
                          QrView(
                            data: RemotePairLink(
                              hostId: state.hostId,
                              name: state.hostName,
                              host: _selected!,
                              port: remoteDefaultPort,
                              code: code,
                            ).toUri().toString(),
                          ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              code,
                              style: AppViewTheme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(letterSpacing: 6),
                            ),
                            const SizedBox(height: 4),
                            Text(l10n.remoteCodeHint),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.remoteScanHint),
                  ],
                ],
              );
            },
          ),
        ),
        actions: [
          ActionButton.secondary(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.modelsClose),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = AppViewTheme.of(context).colorScheme;
    final state = widget.state;
    return ListenableBuilder(
      listenable: Listenable.merge([state, state.remoteServer]),
      builder: (context, _) {
        final devices = state.remoteAuth.devices();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSwitchRow(
              title: Text(l10n.remoteServerEnable),
              subtitle: Text(l10n.remoteServerEnableHint),
              value: state.remoteServerEnabled,
              onChanged: (value) => state.remoteServerEnabled = value,
            ),
            AppSwitchRow(
              title: Text(l10n.remoteAutoRun),
              subtitle: Text(l10n.remoteAutoRunHint),
              value: state.remoteAutoRun,
              onChanged: state.remoteServerEnabled
                  ? (value) => state.remoteAutoRun = value
                  : null,
            ),
            if (state.remoteServerError case final error?)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(error, style: TextStyle(color: scheme.error)),
              ),
            const SizedBox(height: 12),
            Text(
              l10n.remoteFirewallHint,
              style: AppViewTheme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            AppSettingRow(
              title: Text(l10n.remoteDevices),
              control: ActionButton.secondary(
                onPressed: state.remoteServerEnabled ? _showPairing : null,
                icon: const AppIcon(Icons.qr_code_2),
                label: Text(l10n.remotePairCode),
              ),
            ),
            for (final device in devices)
              AppListRow(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const AppIcon(Icons.phone_android),
                title: Text(device.name),
                subtitle: Text(
                  device.lastSeenAt == null
                      ? l10n.remoteOffline
                      : '${l10n.remoteOnline}  '
                            '${device.lastSeenAt!.toString().split('.').first}',
                ),
                trailing: AppIconButton(
                  tooltip: l10n.remoteUnpair,
                  icon: const AppIcon(Icons.link_off),
                  onPressed: () =>
                      setState(() => state.remoteAuth.removeDevice(device.id)),
                ),
              ),
            if (devices.isEmpty)
              Text(
                l10n.remoteNoDevices,
                style: AppViewTheme.of(context).textTheme.bodySmall,
              ),
          ],
        );
      },
    );
  }
}

class ComputerLinkSection extends StatelessWidget {
  const ComputerLinkSection({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.remoteLinkHint,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: 8),
          for (final host in state.remoteHosts)
            AppListRow(
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              leading: AppIcon(
                state.hostOnline(host.id)
                    ? Icons.computer
                    : Icons.computer_outlined,
              ),
              title: Text(host.name),
              subtitle: Text('${host.host}:${host.port}'),
              trailing: AppIconButton(
                tooltip: l10n.remoteUnpair,
                icon: const AppIcon(Icons.link_off),
                onPressed: () => state.removeRemoteHost(host.id),
              ),
            ),
          if (state.remoteHosts.isEmpty)
            Text(l10n.remoteNoComputer, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          ActionButton.secondary(
            onPressed: () => _add(context),
            icon: const AppIcon(Icons.add_link),
            label: Text(l10n.remoteAddComputer),
          ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) => showAppPanel(
    context: context,
    builder: (_) => _PairComputerPanel(state: state),
  );
}

class _PairComputerPanel extends StatefulWidget {
  const _PairComputerPanel({required this.state});
  final AppState state;

  @override
  State<_PairComputerPanel> createState() => _PairComputerPanelState();
}

class _PairComputerPanelState extends State<_PairComputerPanel> {
  final _address = TextEditingController();
  final _port = TextEditingController(text: '$remoteDefaultPort');
  final _code = TextEditingController();
  bool _submitted = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    _port.dispose();
    _code.dispose();
    super.dispose();
  }

  int? get _portNumber {
    final value = int.tryParse(_port.text.trim(), radix: 10);
    return value != null && value > 0 && value <= 65535 ? value : null;
  }

  bool get _validCode => RegExp(r'^\d{6}$').hasMatch(_code.text.trim());

  Future<void> _pair() async {
    final host = _address.text.trim();
    final code = _code.text.trim();
    final port = _portNumber;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _error = null;
    });
    if (host.isEmpty || port == null || !_validCode) return;
    setState(() => _busy = true);
    try {
      await widget.state.pairHost(host: host, port: port, code: code);
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = AppViewTheme.of(context);
    final errorStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.error,
    );
    Widget field(
      String label,
      TextEditingController controller, {
      String hint = '',
    }) {
      final error = controller.text.trim().isEmpty
          ? l10n.remoteRequired
          : controller == _port && _portNumber == null
          ? l10n.remoteInvalidPort
          : controller == _code && !_validCode
          ? l10n.remoteInvalidCode
          : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: AppTextField(
                controller: controller,
                label: hint,
                enabled: !_busy,
                keyboardType: controller == _address
                    ? TextInputType.url
                    : TextInputType.number,
                onChanged: (_) {
                  if (_submitted) setState(() => _error = null);
                },
              ),
            ),
          ),
          if (_submitted && error != null) ...[
            const SizedBox(height: 4),
            Text(error, style: errorStyle),
          ],
        ],
      );
    }

    return AppPanel(
      title: l10n.remoteAddComputer,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.remoteScanHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              height: 1.45,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          field(l10n.remoteAddress, _address, hint: '192.168.1.100'),
          const SizedBox(height: 12),
          field(l10n.remotePort, _port),
          const SizedBox(height: 12),
          field(l10n.remotePairCode, _code),
          if (_error case final error?) ...[
            const SizedBox(height: 8),
            Text(l10n.remotePairFailed(error), style: errorStyle),
          ],
        ],
      ),
      footer: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ActionButton.secondary(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                child: Text(l10n.transcribeCancel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ActionButton.primary(
                onPressed: _busy ? null : _pair,
                child: Text(_busy ? l10n.remotePairing : l10n.remotePair),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QrView extends StatelessWidget {
  const QrView({super.key, required this.data, this.size = 160});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = QrImage(
      QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      ),
    );
    return Container(
      width: size,
      height: size,
      color: Colors.white,
      child: CustomPaint(painter: _QrPainter(image)),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final count = image.moduleCount;
    final module = size.width / (count + 8);
    final paint = Paint()..color = Colors.black;
    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (col + 4) * module,
            (row + 4) * module,
            module + 0.5,
            module + 0.5,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.image != image;
}
