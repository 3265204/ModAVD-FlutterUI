[CmdletBinding()]
param(
    [ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_-]*$')]
    [string]$PreviewName = 'flutterui',
    [string]$Version = $env:FLUTTERUI_VERSION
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

Push-Location $frontend
try {
    flutter pub get --enforce-lockfile
    if ($LASTEXITCODE -ne 0) { throw "Flutter dependency restore failed ($LASTEXITCODE)." }
    $buildArgs = @('build', 'windows', '--release', '--no-pub')
    if ($Version) {
        $buildArgs += "--dart-define=FLUTTERUI_VERSION=$Version"
    }
    & flutter @buildArgs
    if ($LASTEXITCODE -ne 0) { throw "Flutter Windows build failed ($LASTEXITCODE)." }
} finally {
    Pop-Location
}

$bundle = Join-Path $frontend 'build\windows\x64\runner\Release'
$required = @('ModAVD-FlutterUI.exe', 'modavd_fluent.exe', 'flutter_windows.dll', 'file_selector_windows_plugin.dll', 'data\app.so', 'data\icudtl.dat', 'data\flutter_assets\AssetManifest.bin')
foreach ($file in $required) {
    if (-not (Test-Path -LiteralPath (Join-Path $bundle $file) -PathType Leaf)) {
        throw "Missing Flutter runtime file: $file."
    }
}

$dst = Join-Path $out 'ui\flutter'
New-Item -ItemType Directory -Path $dst -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $bundle 'ModAVD-FlutterUI.exe') -Destination $out
Copy-Item -LiteralPath (Join-Path $bundle 'modavd_fluent.exe') -Destination $dst
Get-ChildItem -LiteralPath $bundle -File -Filter '*.dll' | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $dst
}
Copy-Item -LiteralPath (Join-Path $bundle 'data') -Destination $dst -Recurse
foreach ($file in @('LICENSE', 'NOTICE')) {
    Copy-Item -LiteralPath (Join-Path $root $file) -Destination $out
}
Write-Output "FlutterUI Windows standalone binaries: $out (launch via ModAVD-FlutterUI.exe)."
