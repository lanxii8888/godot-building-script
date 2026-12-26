[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $GodotExecutable,
    [string] $ZigExecutable = 'zig',
    [string] $BuildDirectory,
    [switch] $Install
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Resolve-ArchitectExecutable {
    param([string] $Name)
    if (Test-Path -LiteralPath $Name -PathType Leaf) {
        return (Resolve-Path -LiteralPath $Name).Path
    }
    $command = Get-Command -Name $Name -CommandType Application -ErrorAction Stop | Select-Object -First 1
    return $command.Source
}

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT -or -not [Environment]::Is64BitProcess) {
    throw 'This script currently builds Windows x86_64. Use CMake for other build hosts.'
}

$pluginDirectory = Split-Path -Parent $PSScriptRoot
$nativeDirectory = Join-Path $pluginDirectory 'native'
$godot = Resolve-ArchitectExecutable $GodotExecutable
$zig = Resolve-ArchitectExecutable $ZigExecutable
$godotVersion = (& $godot --version | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $godotVersion -notmatch '^4\.7\.') {
    throw "This build script is verified against Godot 4.7.x. Received $godotVersion"
}

if (-not $BuildDirectory) {
    $BuildDirectory = Join-Path $nativeDirectory 'build/windows-x64'
}
$build = [IO.Path]::GetFullPath($BuildDirectory)
$generated = Join-Path $build 'generated'
$binaryDirectory = Join-Path $build 'bin'
New-Item -ItemType Directory -Path $generated, $binaryDirectory -Force | Out-Null
Set-Content -LiteralPath (Join-Path $build '.gdignore') -Value '' -Encoding Ascii

$previousAppData = $env:APPDATA
$previousLocalAppData = $env:LOCALAPPDATA
$env:APPDATA = Join-Path $build 'godot-settings/roaming'
$env:LOCALAPPDATA = Join-Path $build 'godot-settings/local'
New-Item -ItemType Directory -Path $env:APPDATA, $env:LOCALAPPDATA -Force | Out-Null
Push-Location -LiteralPath $generated
try {
    & $godot --headless --dump-gdextension-interface
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $generated 'gdextension_interface.h'))) {
        throw 'Godot failed to export gdextension_interface.h.'
    }
}
finally {
    Pop-Location
    $env:APPDATA = $previousAppData
    $env:LOCALAPPDATA = $previousLocalAppData
}

$previousGlobalCache = $env:ZIG_GLOBAL_CACHE_DIR
$previousLocalCache = $env:ZIG_LOCAL_CACHE_DIR
$previousTemp = $env:TEMP
$previousTmp = $env:TMP
$previousTmpdir = $env:TMPDIR
$env:ZIG_GLOBAL_CACHE_DIR = Join-Path $build 'zig-global-cache'
$env:ZIG_LOCAL_CACHE_DIR = Join-Path $build 'zig-local-cache'
$compilerTemp = Join-Path $build 'tmp'
New-Item -ItemType Directory -Path $compilerTemp -Force | Out-Null
$env:TEMP = $compilerTemp
$env:TMP = $compilerTemp
$env:TMPDIR = $compilerTemp
$binary = Join-Path $binaryDirectory 'ancient_architect.dll'
try {
    & $zig c++ -std=c++17 -shared -O2 -target x86_64-windows-gnu `
        (Join-Path $nativeDirectory 'src/register_types.cpp') `
        (Join-Path $nativeDirectory 'src/ancient_native_generator.cpp') `
        '-I' (Join-Path $nativeDirectory 'include') '-I' $generated `
        '-o' $binary
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $binary)) {
        throw 'C++ compilation failed.'
    }
}
finally {
    $env:ZIG_GLOBAL_CACHE_DIR = $previousGlobalCache
    $env:ZIG_LOCAL_CACHE_DIR = $previousLocalCache
    $env:TEMP = $previousTemp
    $env:TMP = $previousTmp
    $env:TMPDIR = $previousTmpdir
}

Copy-Item -LiteralPath (Join-Path $nativeDirectory 'ancient_architect.gdextension.in') `
    -Destination (Join-Path $build 'ancient_architect.gdextension') -Force
$zigVersion = (& $zig version | Out-String).Trim()
$manifest = [ordered] @{
    godot = $godotVersion
    zig = $zigVersion
    target = 'x86_64-windows-gnu'
    output = $binary
    sha256 = (Get-FileHash -LiteralPath $binary -Algorithm SHA256).Hash
}
$manifest | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $build 'build-info.json') -Encoding UTF8
Write-Output "Built $binary"

if ($Install) {
    $installedBinary = Join-Path $nativeDirectory 'bin/ancient_architect.dll'
    New-Item -ItemType Directory -Path (Split-Path -Parent $installedBinary) -Force | Out-Null
    Copy-Item -LiteralPath $binary -Destination $installedBinary -Force
    Copy-Item -LiteralPath (Join-Path $build 'ancient_architect.gdextension') `
        -Destination (Join-Path $nativeDirectory 'ancient_architect.gdextension') -Force
    Write-Output "Installed $installedBinary"
}
