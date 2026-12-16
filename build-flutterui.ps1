[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')]
    [string]$PreviewName = 'flutterui',
    [string]$Go
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$out = Join-Path $root "out\$PreviewName"
$frontend = Join-Path $root 'ui\flutter'

if (Test-Path -LiteralPath $out) {
    throw "Output already exists: $out. Choose a new -PreviewName."
}
$outParent = Join-Path $root 'out'
if ((Test-Path -LiteralPath $outParent) -and ((Get-Item -LiteralPath $outParent).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
    throw "Output parent cannot be a reparse point: $outParent."
}

# Keep the native and Dart icons byte-for-byte aligned with the upstream manager.
$icons = @(
    @('internal/ui/web/assets/icon-32.png', 'ui/flutter/assets/modavd-icon-32.png'),
    @('internal/ui/web/assets/icon-256.png', 'ui/flutter/assets/modavd-icon-256.png'),
    @('cmd/modavd-gui/modavd.ico', 'ui/flutter/windows/runner/resources/app_icon.ico')
)
foreach ($pair in $icons) {
    $expected = (Get-FileHash -LiteralPath (Join-Path $root $pair[0])).Hash
    $actual = (Get-FileHash -LiteralPath (Join-Path $root $pair[1])).Hash
    if ($actual -ne $expected) { throw "Flutter icon differs from the manager icon: $($pair[1])" }
}

Push-Location $frontend
try {
    flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw "Flutter dependency restore failed ($LASTEXITCODE)." }
    flutter build windows --release --no-pub
    if ($LASTEXITCODE -ne 0) { throw "Flutter Windows build failed ($LASTEXITCODE)." }
} finally {
    Pop-Location
}

$bundle = Join-Path $frontend 'build\windows\x64\runner\Release'
$required = @('modavd_fluent.exe', 'flutter_windows.dll', 'file_selector_windows_plugin.dll', 'data\app.so', 'data\icudtl.dat', 'data\flutter_assets\AssetManifest.bin')
foreach ($file in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $bundle $file) -PathType Leaf)) {
        throw "Missing Flutter runtime file: $file."
    }
}

$build = @{ Out = $out; FlutterUI = $true }
if ($Go) { $build.Go = $Go }
& (Join-Path $root 'build.ps1') @build
foreach ($file in @('ModAVD.exe', 'tools\modavd.exe')) {
    if (-not (Test-Path -LiteralPath (Join-Path $out $file) -PathType Leaf)) {
        throw "Missing Go runtime file: $file."
    }
}
$dst = Join-Path $out 'ui\flutter'
New-Item -ItemType Directory -Path $dst | Out-Null
Copy-Item -LiteralPath (Join-Path $bundle 'modavd_fluent.exe') -Destination $dst
Get-ChildItem -LiteralPath $bundle -File -Filter '*.dll' | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $dst
}
Copy-Item -LiteralPath (Join-Path $bundle 'data') -Destination $dst -Recurse
foreach ($file in @('LICENSE', 'NOTICE')) {
    Copy-Item -LiteralPath (Join-Path $root $file) -Destination $out
}
Write-Output "FlutterUI Windows binaries: $out (SDK and emulator images are not included)."
