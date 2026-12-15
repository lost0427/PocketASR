import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_asr/core/net/proxy.dart';
import 'package:pocket_asr/engine/asr_engine.dart';
import 'package:pocket_asr/engine/model_catalog.dart';
import 'package:pocket_asr/engine/qwen3/qwen3_hardware.dart';
import 'package:pocket_asr/engine/qwen3/qwen3_installer.dart';
import 'package:pocket_asr/engine/qwen3/qwen3_manifest.dart';
import 'package:pocket_asr/engine/qwen3_tensorrt_engine.dart';

final bool _liveQwen = Platform.environment['POCKETASR_QWEN3_LIVE_TEST'] == '1';

void main() {
  group('Qwen3 TensorRT manifest', () {
    late Qwen3Manifest manifest;

    setUpAll(() {
      manifest = Qwen3Manifest.fromJsonString(
        File(qwen3ManifestAsset).readAsStringSync(),
      );
    });

    test('pins both W4A16 INT4 models and can run on Windows only', () {
      expect(manifest.runtime.id, 'native-v1.0.2');
      expect(manifest.runtime.tensorrt, '11.4.0.106');
      expect(manifest.runtime.architectures.keys, {
        'sm75',
        'sm80',
        'sm86',
        'sm89',
        'sm90',
        'sm100',
        'sm120',
      });
      expect(
        manifest.models.map((model) => model.id),
        containsAll([
          'qwen3-asr-0.6b-tensorrt-w4a16',
          'qwen3-asr-1.7b-tensorrt-w4a16',
        ]),
      );
      final allowlist = parseModelAllowlist(
        File(modelAllowlistAsset).readAsStringSync(),
      );
      final qwen = allowlist
          .where((entry) => entry.engine == 'qwen3-tensorrt')
          .toList();
      expect(qwen, hasLength(2));
      final store = LocalModelStore(Directory('models'));
      for (final entry in qwen) {
        expect(entry.platforms, ['windows']);
        expect(entry.quant, 'w4a16-int4');
        expect(entry.type, 'asr');
        expect(manifest.models.any((m) => m.id == entry.id), isTrue);
        // The exact primary-weight identity is what lets AppState restore a
        // selected Qwen bundle after a restart instead of clearing it.
        final spec = store.specFor(entry);
        expect(spec.trustedBundleId, entry.id);
        expect(spec.modelSizeBytes, entry.primaryFile.sizeBytes);
        expect(spec.modelSha256, entry.primaryFile.sha256);
      }
    });

    test('every URL and digest is pinned for each model', () {
      for (final model in manifest.models) {
        for (final file in model.files) {
          expect(file.url, startsWith('https://'));
          expect(file.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
          expect(file.sizeBytes, greaterThan(0));
        }
        final fp16 = model.filesFor('fp16');
        final bf16 = model.filesFor('bf16');
        expect(fp16.any((file) => file.fileName.contains('.fp16.onnx')), true);
        expect(fp16.any((file) => file.fileName.contains('.bf16.onnx')), false);
        expect(bf16.any((file) => file.fileName.contains('.bf16.onnx')), true);
        expect(bf16.any((file) => file.fileName.contains('.fp16.onnx')), false);
        expect(
          fp16.where((file) => file.isRuntime).map((file) => file.fileName),
          containsAll(['model.safetensors', 'packed_config.json']),
        );
        expect(fp16.any((file) => file.role == 'prefill-onnx'), isTrue);
      }
    });

    test('rejects unsafe paths and malformed digests', () {
      expect(
        () => Qwen3Manifest.fromJsonString('{"schemaVersion": 2}'),
        throwsFormatException,
      );
      final raw = File(qwen3ManifestAsset).readAsStringSync();
      expect(
        () => Qwen3Manifest.fromJsonString(
          raw.replaceFirst('"model.safetensors"', '"../escape.onnx"'),
        ),
        throwsFormatException,
      );
    });
  });

  group('Qwen3 GPU selection', () {
    const minVram = 8 * 1024 * 1024 * 1024;

    test('Turing (RTX 20 series) selects FP16 and 8 GB is accepted', () {
      final hw = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'NVIDIA GeForce RTX 2060 SUPER, 7.5, 8192\n',
        minVramBytes: minVram,
      );
      expect(hw.eligible, isTrue);
      expect(hw.architecture, 'sm75');
      expect(hw.encoderPrecision, 'fp16');
      expect(hw.isTuring, isTrue);
    });

    test('8 GB cards reporting 8188 MiB are not rejected', () {
      final hw = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'NVIDIA GeForce RTX 4060 Laptop GPU, 8.9, 8188\n',
        minVramBytes: minVram,
      );
      expect(hw.eligible, isTrue);
      expect(hw.architecture, 'sm89');
      expect(hw.encoderPrecision, 'bf16');
    });

    test('Ampere and newer select BF16; RTX 50 is sm120', () {
      final ampere = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'NVIDIA GeForce RTX 3060, 8.6, 12288\n',
        minVramBytes: minVram,
      );
      expect(ampere.architecture, 'sm86');
      expect(ampere.encoderPrecision, 'bf16');
      final blackwell = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'NVIDIA GeForce RTX 5090, 12.0, 32768\n',
        minVramBytes: minVram,
      );
      expect(blackwell.architecture, 'sm120');
      expect(blackwell.encoderPrecision, 'bf16');
      expect(blackwell.eligible, isTrue);
    });

    test('unsupported architectures and small VRAM are ineligible', () {
      final old = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'GeForce GTX 1080, 6.1, 8192\n',
        minVramBytes: minVram,
      );
      expect(old.eligible, isFalse);
      expect(old.architecture, isNull);
      final small = NvidiaSmiHardwareProbe.fromNvidiaSmiOutput(
        'NVIDIA GeForce RTX 2060, 7.5, 6144\n',
        minVramBytes: minVram,
      );
      expect(small.eligible, isFalse);
      expect(small.architecture, 'sm75');
    });
  });

  test('non-Windows builds expose no Qwen3 CUDA capability', () async {
    final engine = Qwen3TensorRtEngine(
      isWindows: false,
      manifestLoader: () async => Qwen3Manifest.fromJsonString(
        File(qwen3ManifestAsset).readAsStringSync(),
      ),
    );
    final caps = await engine.capabilities();
    expect(caps.available, isFalse);
    expect(caps.backends, isEmpty);
    expect(await engine.availableBackends(), isEmpty);
    await engine.dispose();
  });

  test(
    'live Windows install and transcription with the local mirror',
    () async {
      final manifest = Qwen3Manifest.fromJsonString(
        File(qwen3ManifestAsset).readAsStringSync(),
      );
      final root = Platform.environment['POCKETASR_QWEN3_LIVE_ROOT'];
      final sample = Platform.environment['POCKETASR_QWEN3_SAMPLE'];
      if (root == null || sample == null) {
        throw StateError(
          'Set POCKETASR_QWEN3_LIVE_ROOT and POCKETASR_QWEN3_SAMPLE',
        );
      }
      // main() enables system-proxy detection in the real app; widget/unit
      // tests stay direct unless they opt in like this live installer test.
      ProxySettings.autoDetect = true;
      await ProxySettings.refreshSystemProxy();
      final installer = Qwen3Installer(
        supportDirectory: root,
        manifest: manifest,
        localSourceRoot: Platform.environment['POCKETASR_QWEN3_LOCAL_ROOT'],
      );
      final seen = <Qwen3InstallPhase>{};
      final state = await installer.install(
        'qwen3-asr-0.6b-tensorrt-w4a16',
        onProgress: (progress) {
          if (seen.add(progress.phase)) {
            // ignore: avoid_print
            print(progress.phase.name);
          }
        },
      );
      expect(state.kind, Qwen3ModelStateKind.ready);
      final entry = parseModelAllowlist(
        File(modelAllowlistAsset).readAsStringSync(),
      ).singleWhere((e) => e.id == 'qwen3-asr-0.6b-tensorrt-w4a16');
      final store = LocalModelStore(Directory('$root\\models'));
      expect(store.isDownloaded(entry), isTrue);
      final spec = store.specFor(entry);
      final engine = Qwen3TensorRtEngine(manifestLoader: () async => manifest);
      expect((await engine.capabilities()).available, isTrue);
      await engine.beginJob(spec, Backend.cuda);
      try {
        final events = await engine
            .transcribe(
              TranscribeRequest(audioPath: sample, backend: Backend.cuda),
            )
            .toList();
        expect(events, isNotEmpty);
        // ignore: avoid_print
        print('TRANSCRIPT: ${events.last.partialText}');
        expect(events.last.partialText.trim(), isNotEmpty);
      } finally {
        await engine.endJob();
        await engine.dispose();
      }
    },
    skip: !(_liveQwen && Platform.isWindows),
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
