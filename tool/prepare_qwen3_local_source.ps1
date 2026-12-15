#requires -Version 7.0
<#
.SYNOPSIS
  Builds the local mirror consumed by Qwen3Installer for offline development.

.DESCRIPTION
  Links (or copies when a hard link is not possible) the already-present
  sm89 native runtime and Qwen3-ASR 0.6B W4A16 INT4 decoder from the sibling
  Qwen3-ASR-TensorRT repository. Files absent from that checkout are simply
  left out; the installer falls back to the pinned upstream URL for those.
#>
param(
    [string]$SourceRepo = (Join-Path (Split-Path $PSScriptRoot -Parent) '..\Qwen3-ASR-TensorRT'),
    [string]$Destination = (Join-Path $env:TEMP 'pocketasr-qwen3-local')
)

$ErrorActionPreference = 'Stop'
$source = (Resolve-Path $SourceRepo).Path
$dest = [IO.Path]::GetFullPath($Destination)
$runtimeId = 'native-v1.0.2'
$arch = 'sm89'
$modelId = 'qwen3-asr-0.6b-tensorrt-w4a16'

function Link-File([string]$From, [string]$To) {
    if (-not (Test-Path -LiteralPath $From)) { return }
    $parent = Split-Path -Parent $To
    New-Item -ItemType Directory -Force -Path $parent | Out-Null
    if (Test-Path -LiteralPath $To) { return }
    try {
        New-Item -ItemType HardLink -Path $To -Target $From -ErrorAction Stop | Out-Null
    } catch {
        Copy-Item -LiteralPath $From -Destination $To -Force
    }
}

function Mirror-Directory([string]$From, [string]$To) {
    if (-not (Test-Path -LiteralPath $From)) { return }
    Get-ChildItem -LiteralPath $From -Recurse -File | ForEach-Object {
        $relative = $_.FullName.Substring($From.Length).TrimStart('\', '/')
        Link-File $_.FullName (Join-Path $To $relative)
    }
}

$runtimeFrom = Join-Path $source "dist\native\qwen3-asr-build-engine-$arch"
Mirror-Directory $runtimeFrom (Join-Path $dest "runtime\$runtimeId\$arch")

$modelFrom = Join-Path $source 'models\Qwen3-ASR-0.6B-W4A16-Decoder-INT4'
$modelTo = Join-Path $dest "models\$modelId"
$buildTo = Join-Path $dest "build\$modelId"
foreach ($name in @(
    'model.safetensors', 'config.json', 'generation_config.json',
    'processor_config.json', 'packed_config.json', 'tokenizer.json',
    'tokenizer_config.json'
)) {
    Link-File (Join-Path $modelFrom $name) (Join-Path $modelTo $name)
}
foreach ($name in @('asr-prefill.onnx', 'asr-prefill.onnx.data')) {
    Link-File (Join-Path $modelFrom $name) (Join-Path $buildTo $name)
}

# The external encoder weights are byte-identical to the pinned manifest. The
# small graph file in this checkout predates the current HF revision, so omit
# it and let the installer fetch the pinned graph.
$encoderDir = Join-Path $source 'artifacts\qwen3-asr-0.6b-long'
Link-File (Join-Path $encoderDir 'encoder-window.bf16.onnx.data') (Join-Path $buildTo 'encoder-window.bf16.onnx.data')

Write-Host "Local Qwen3 mirror ready: $dest"
