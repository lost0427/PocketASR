import 'dart:io';

/// Result of probing the local NVIDIA device. Qwen3 TensorRT is Windows-only;
/// every other platform receives an ineligible result without starting a
/// process or touching the model directory.
class Qwen3Hardware {
  const Qwen3Hardware({
    required this.eligible,
    required this.reason,
    this.gpuName,
    this.computeCapability,
    this.vramBytes,
    this.architecture,
    this.encoderPrecision,
  });

  const Qwen3Hardware.ineligible(this.reason)
    : eligible = false,
      gpuName = null,
      computeCapability = null,
      vramBytes = null,
      architecture = null,
      encoderPrecision = null;

  final bool eligible;
  final String reason;
  final String? gpuName;
  final String? computeCapability;
  final int? vramBytes;

  /// `sm75`, `sm80`, `sm86`, `sm89`, `sm90`, `sm100`, or `sm120`.
  final String? architecture;

  /// `fp16` on Turing (sm75), `bf16` on Ampere and newer.
  final String? encoderPrecision;

  bool get isTuring => architecture == 'sm75';
}

abstract interface class Qwen3HardwareProbe {
  Future<Qwen3Hardware> detect({required int minVramBytes});
}

/// Queries the installed NVIDIA driver's `nvidia-smi`. The bundled runtime
/// ships CUDA and TensorRT DLLs, but it still needs a working NVIDIA driver.
class NvidiaSmiHardwareProbe implements Qwen3HardwareProbe {
  const NvidiaSmiHardwareProbe({this.isWindows, this.runner});

  final bool? isWindows;
  final Future<ProcessResult> Function(List<String> arguments)? runner;

  static const Map<String, String> architectureByComputeCapability = {
    '7.5': 'sm75',
    '8.0': 'sm80',
    '8.6': 'sm86',
    '8.9': 'sm89',
    '9.0': 'sm90',
    '10.0': 'sm100',
    '12.0': 'sm120',
  };

  @override
  Future<Qwen3Hardware> detect({required int minVramBytes}) async {
    if (!(isWindows ?? Platform.isWindows)) {
      return const Qwen3Hardware.ineligible(
        'Qwen3 TensorRT is available on Windows only.',
      );
    }
    ProcessResult probe;
    try {
      // Numeric CSV avoids translated column headers on non-English Windows.
      probe =
          await (runner ??
              (args) => Process.run(
                'nvidia-smi.exe',
                args,
                runInShell: false,
                stdoutEncoding: systemEncoding,
                stderrEncoding: systemEncoding,
              ))(const [
            '--query-gpu=name,compute_cap,memory.total',
            '--format=csv,noheader,nounits',
          ]);
    } catch (_) {
      return const Qwen3Hardware.ineligible(
        'No NVIDIA driver was found. Qwen3 TensorRT requires a supported '
        'NVIDIA GPU and driver.',
      );
    }
    if (probe.exitCode != 0) {
      return const Qwen3Hardware.ineligible(
        'The NVIDIA driver did not report a usable GPU.',
      );
    }
    return NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
      probe.stdout.toString(),
      minVramBytes: minVramBytes,
    );
  }

  /// Parses the `name, compute_cap, memory.total` CSV emitted by nvidia-smi.
  /// Only the first NVIDIA device is used, matching the native runtime's
  /// device-0 selection.
  static Qwen3Hardware fromNvidiaSmiOutput(
    String output, {
    required int minVramBytes,
  }) {
    final lines = output
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      return const Qwen3Hardware.ineligible(
        'No NVIDIA GPU was reported by the driver.',
      );
    }
    final parts = lines.first.split(',').map((part) => part.trim()).toList();
    if (parts.length < 3) {
      return const Qwen3Hardware.ineligible(
        'The NVIDIA driver returned an unrecognised GPU description.',
      );
    }
    final name = parts[0];
    final capability = parts[1];
    final vramMib = int.tryParse(parts[2].replaceAll(RegExp(r'[^0-9]'), ''));
    if (vramMib == null) {
      return Qwen3Hardware.ineligible(
        'The NVIDIA driver did not report video memory for $name.',
      );
    }
    final vramBytes = vramMib * 1024 * 1024;
    final architecture =
        architectureByComputeCapability[capability] ??
        // Some driver builds print 8.9 with a trailing zero (8.90).
        architectureByComputeCapability[capability
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '.0')];
    if (architecture == null) {
      return Qwen3Hardware(
        eligible: false,
        reason:
            '$name uses compute capability $capability, which has no '
            'published Qwen3 TensorRT runtime.',
        gpuName: name,
        computeCapability: capability,
        vramBytes: vramBytes,
      );
    }
    // 8 GB cards routinely report 8188 MiB (a few MiB are reserved by the
    // driver), so compare with a 64 MiB tolerance rather than rejecting them.
    const reservationToleranceMib = 64;
    final minMib = minVramBytes / (1024 * 1024);
    if (vramMib < minMib - reservationToleranceMib) {
      final minGiB = (minVramBytes / (1024 * 1024 * 1024)).ceil();
      final actualGiB = (vramBytes / (1024 * 1024 * 1024)).toStringAsFixed(1);
      return Qwen3Hardware(
        eligible: false,
        reason:
            '$name has $actualGiB GB of video memory. Qwen3 TensorRT requires '
            'at least $minGiB GB.',
        gpuName: name,
        computeCapability: capability,
        vramBytes: vramBytes,
        architecture: architecture,
      );
    }
    return Qwen3Hardware(
      eligible: true,
      reason: '',
      gpuName: name,
      computeCapability: capability,
      vramBytes: vramBytes,
      architecture: architecture,
      // Turing has no BF16 tensor path, so RTX 20-series and T4 cards build
      // the FP16 encoder export. Ampere and newer use the BF16 reference.
      encoderPrecision: architecture == 'sm75' ? 'fp16' : 'bf16',
    );
  }
}
