# AGENTS.md

## Build & release honesty

- The native CrispEmbed library is **not committed** to this repo.
  `.so` files stay gitignored. The Android release **builds it from pinned
  source** (commit SHA, submodule pin asserted) — the old prebuilt-tarball
  fetch (`fetch_native_android.sh`) is deleted: its SHA-256s were genuine but
  the binaries were only 4KB LOAD-aligned, and 16KB alignment is a link-time
  property that cannot be fixed post-hoc (no patchelf, no pickFirst).
- `.github/workflows/release.yml` (tag `v*`) builds Windows and Android releases.
- **Windows** release builds CrispEmbed v0.16.1 from its pinned source commit
  and asserted ggml gitlink, then bundles the CPU-only x64 `crispembed.dll`;
  host-native/AVX512 compilation is disabled in favor of an AVX2 baseline, and
  models are still user-supplied at runtime. Default ASR on Windows runs through
  **SherpaEngine** — its DLLs are bundled by the `sherpa_onnx` plugin
  (`sherpa_onnx_windows`). Windows also has an optional **Qwen3TensorRtEngine**
  for two W4A16 INT4 models; it is Windows-only, downloads the pinned prebuilt
  runtime from GitHub and weights/ONNX from Hugging Face at user request, and
  builds GPU-specific TensorRT engines locally. Never bundle that runtime,
  models, or engines in an application release or enable the engine on Android.
- **Android** release ships **two** arm64-v8a APKs built in parallel from the
  same source, because ggml selects its ARM int8 kernels at *compile* time:
  `pocket-asr-android-<tag>.apk` (i8mm) and `...-<tag>-legacy.apk` (baseline).
  Each job restores a native cache or runs
  `scripts/ci/build_native_android.sh` before `flutter build apk`: NDK r28+
  (r30 LTS pinned), arm64-v8a / android-24,
  16KB `max-page-size` link flags; CrispEmbed statically embeds its own pinned
  ggml, and needed NDK runtimes (`libc++_shared.so` /
  `libomp.so`) are staged explicitly — AGP does not add them for jniLibs.
  `GGML_CPU_ARM_ARCH_ANDROID` selects the target: unset/`armv8.6-a+dotprod+
  fp16+i8mm` for the i8mm APK, an explicitly **empty** value for the legacy
  APK (substitution is `${VAR-default}`, not `:-`, so empty really means the
  baseline). The libraries shipped before any of this contained **zero**
  `sdot`/`smmla` instructions (measured with `llvm-objdump`), i.e. every Q8_0
  matmul ran the plain-NEON path. Consequences to state plainly: the i8mm APK
  requires an **i8mm-capable** CPU (armv8.6-a, ~2021+ SoCs) and older arm64
  devices fault on it; the legacy APK runs anywhere and is genuinely slower at
  embedding — that is its purpose, not a bug. `build_native_android.sh`
  re-checks `sdot`/`smmla` in `libcrispembed.so` in **both** directions (i8mm
  build must contain them, legacy build must not) and fails otherwise, so
  neither artifact can lie about its CPU floor. Native caches are keyed per
  variant so one APK can never consume the other's payload.
  Before any artifact is uploaded, `scripts/ci/verify_apk_native.py` checks
  every `lib/arm64-v8a/*.so` for `PT_LOAD` `p_align >= 16K` with
  offset≡vaddr (mod 16K), full `DT_NEEDED` closure and required exports, and
  `zipalign -c -P 16 4` must pass. A failed gate fails the job, so **no
  release is published**. Do not describe the `crispembed` plugin as fetching
  anything: its `fetchCrispembedLibs` task uses the `Project.exec` API removed
  in Gradle 9 and is disabled in `android/app/build.gradle.kts`.
- Application CI and release workflows never build, download, or package
  models. The sole exception is the manually triggered, model-only
  `.github/workflows/publish-sherpa-mnn-model.yml`: it downloads a pinned FP32
  SenseVoice ONNX file, verifies its SHA-256, converts it with the pinned MNN
  source, runs a real sherpa-mnn recognition smoke test, and publishes a
  separate `model-*` GitHub Release. Its assets must never enter an APK,
  desktop bundle, native cache, or application release. The APKs ship engine
  libraries only; users obtain allowlisted models at runtime (see
  `assets/model_allowlist.json`). Never present an application build artifact
  as a model bundle or fabricate a model download.
- CI (`ci.yml`) runs `flutter analyze` and `flutter test` on `windows-latest`.
  Release builds Windows and both Android variants in parallel, then publishes
  only after every job succeeds; CI does not build or upload debug artifacts.
- API 36 / AGP 9.1 / Gradle 9.3.1 is the intended toolchain; do not downgrade
  to work around plugin issues — disable the offending task and stage outputs.
- The retired 4KB-aligned prebuilts are **not** "cannot install" claims: some
  Android 16 devices offer 4KB back-compat, so say "4KB-aligned, 16KB devices
  not guaranteed" — never the stronger or the weaker lie.

## Copy rules

User-facing copy in `lib/l10n/app_{en,zh}.arb`, `README.md` and release notes
follows these rules. Audit it with the `humanizer`, `humanizer-zh` and
`academic-defensive-writing-auditor` skills.

- Register: formal, third person, written. No first person, colloquialisms,
  exclamation marks, emoji or decorative bold.
- Structure: state the fact first, then at most one boundary. Keep a caveat
  only when it changes how the text should be read.
- Remove: not-X-but-Y (unless it corrects a real misconception), triads,
  em dashes, staged openers, inflated significance, vague attribution and AI
  stock words.
- Preserve: technical boundaries and safety statements, such as audio staying
  on the device or no silent fallback. State each one once, positively.
- Punctuation: full-width Chinese punctuation. Do not join two short sentences
  with a semicolon. No em dashes in English.
- Terminology: engine, model, embedding, mirror and proxy are consistent
  across screens.
- Do not change ARB keys or placeholders. Run `flutter gen-l10n`,
  `flutter analyze` and `flutter test` after editing copy.
