# PocketASR

On-device speech recognition, built with Flutter.

Targets Android and Windows, with local transcription, microphone recording,
batch queues, searchable history, model downloads and a hidden benchmark page.

## Using the app

1. Download and select an ASR bundle on the Models page, or select local model files.
2. Pick an audio or video file or record from the microphone, then start
   transcription. Completed
   recordings remain in the application's documents directory; discarding an
   unfinished recording removes its file.
3. Results are saved in History. Select an embedding model for semantic search;
   literal search works without one. Configure loudness and chunking in Settings.

Android decodes formats supported by the device codecs, including the first
audio track of selected video containers. Windows uses bundled FFmpeg for WAV,
MP3, M4A, FLAC and common video files, discarding the picture and decoding the
first audio track. Microphone capture requests mono 16 kHz WAV on both.
Tap the version seven times in Settings to open benchmarks using your own audio.

## Current limits

- Decoded audio stays in a temporary PCM file. Loudness scans, energy detection,
  VAD input and output use bounded buffers; ASR reads one configured window at a
  time (30 seconds by default). Audio-buffer memory no longer scales with file
  duration. Segment metadata and transcript text still grow with content, and
  temporary disk space grows with duration (16 kHz float32 is about 230 MB/hour).
- Cancellation is cooperative during Android decoding and an active native VAD
  or ASR call; the result is discarded and files cleaned after the call returns.
  Windows FFmpeg is terminated on cancellation.
- Windows bundles Sherpa's native runtime and the CrispEmbed DLL. Default speech
  recognition runs through sherpa-onnx; there is no GGUF ASR engine. Windows
  additionally offers two optional Qwen3-ASR TensorRT W4A16 INT4 models whose
  runtime, weights and engines are fetched or built on demand.
- Sherpa uses CPU. The optional Windows Qwen3 engine uses CUDA on supported
  NVIDIA GPUs (8 GB or more; FP16 encoder on sm75, BF16 on sm80 and newer).
  Vulkan and NPU are not implemented.
- Local automated tests and builds do not establish microphone/device behavior
  or real-model recognition quality. Android native source builds and 16 KB APK
  verification must succeed in CI before a release can be considered validated.

### Optional Windows Qwen3-ASR TensorRT

The Models page on Windows lists Qwen3-ASR 0.6B and 1.7B TensorRT W4A16 INT4.
Android does not register this engine, show these entries, probe NVIDIA
hardware, or download its runtime.

Installing one of these models downloads the pinned `native-v1.0.2` runtime for
the detected compute capability (sm75, sm80, sm86, sm89, sm90, sm100 or sm120)
from GitHub and pinned decoder weights plus ONNX graphs from Hugging Face.
Checksums come from `assets/qwen3_tensorrt_manifest.json`. TensorRT engines
depend on the local GPU, so the bundled `build-engine.exe` constructs them once
on the user's machine; neither the runtime nor models nor engines are included
in a PocketASR release. Turing cards (RTX 20 series, T4) build the FP16 encoder;
Ampere and newer build the BF16 encoder. Both model sizes use the same
prebuilt native sidecar and cached engines per GPU architecture.

For local development without downloading the parts already present in a
sibling `Qwen3-ASR-TensorRT` checkout, stage the sm89 runtime and 0.6B decoder
with `tool/prepare_qwen3_local_source.ps1`, then set
`POCKETASR_QWEN3_LOCAL_ROOT` to that directory before launching PocketASR.
Missing pinned files still fall back to their upstream URL.

## Requirements

- Flutter 3.47.x (stable), Dart 3.13.x
- Android SDK for building/running
- Android devices: arm64. Releases ship two APKs, same app and version code:
  - `pocket-asr-android-<tag>.apk`: ggml built with
    `-march=armv8.6-a+dotprod+fp16+i8mm`. Fastest; needs an `i8mm` SoC
    (armv8.6-a, roughly 2021 and newer). Older arm64 CPUs fault on load.
  - `pocket-asr-android-<tag>-legacy.apk`: the same code with ggml at the plain
    `armv8-a` baseline. Installs on any arm64 device; embedding runs the slow
    NEON path that earlier releases used.

  Not sure which SoC the device has? Use the legacy APK. Installing one over the
  other is an in-place replacement, not a side-by-side install.

## Commands

```sh
flutter pub get     # install dependencies
flutter run         # run on a connected Android device or emulator
flutter analyze     # static analysis
flutter test        # run tests
```

For local Windows runs, stage the decoder after building (CI does this for both
debug artifacts and release ZIPs):

```powershell
flutter build windows --debug
./scripts/ci/stage_ffmpeg_windows.ps1 -Destination build/windows/x64/runner/Debug
```

The staging script verifies a pinned LGPL shared build's SHA-256 and bundles its
complete archive contents. See `native/FFMPEG-NOTICE.txt` for version and sources.

## Native libraries

The CrispEmbed engine library is **not committed**. CI builds it from a pinned
upstream commit with NDK r28+ so every shipped `.so` is
16KB-page-aligned, and gates the APK on ELF alignment, `DT_NEEDED` closure and
zipalign before any release is published:

```sh
bash scripts/ci/build_native_android.sh          # requires Linux + Android SDK
python3 scripts/ci/verify_apk_native.py app.apk  # the release gate
```

See `native/README.md` for pins, build flags and licenses. The `sherpa_onnx`
plugin bundles its own native libraries (including on Windows). Model files
are never downloaded by CI. Users supply them at runtime.
