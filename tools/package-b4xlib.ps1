# Package Charta as a single .b4xlib.
#
# Mirrors Repot's tools/package-b4xlib.ps1: run a B4J compile check, stage the
# shared .bas modules plus a manifest, and zip them into dist\Charta.b4xlib.
# A .b4xlib is a source distribution: the IDE unpacks the modules and compiles
# them into the host project. No jar or xml is included.
#
# Usage:
#   .\tools\package-b4xlib.ps1            # build check + package
#   .\tools\package-b4xlib.ps1 -NoBuild    # skip the compile check
#
# NOTE: provisional. The manifest dependency list is a placeholder until the
# PNG/SVG backends exist. Keep it in sync with source/B4J/Charta.b4j and
# source/B4A/Charta.b4a.

param(
    [switch]$NoBuild
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root "source"
$b4j = Join-Path $src "B4J"
$dist = Join-Path $root "dist"
$stage = Join-Path $env:TEMP "charta-b4xlib-stage"

if (-not $NoBuild) {
    $builderCandidates = @(
        (Join-Path $env:ProgramFiles "B4X\B4J\B4JBuilder.exe"),
        (Join-Path $env:ProgramFiles "Anywhere Software\B4J\B4JBuilder.exe")
    )
    $builder = $builderCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $builder) { throw "B4JBuilder not found (looked in $($builderCandidates -join ', '))" }
    Push-Location $b4j
    & $builder -Task=Build
    if ($LASTEXITCODE -ne 0) { Pop-Location; throw "B4J build failed (exit $LASTEXITCODE)" }
    Pop-Location
}

Remove-Item -Recurse -Force $stage -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $stage | Out-Null
New-Item -ItemType Directory -Path $dist -ErrorAction SilentlyContinue | Out-Null

# Shared modules: all .bas at the source root. Platform backends live in
# source\B4J and source\B4A and are referenced by their project files, not
# copied into the core package.
Get-ChildItem -Path $src -Filter "*.bas" -File |
    ForEach-Object { Copy-Item $_.FullName $stage }

# Manifest (provisional).
$manifest = @"
Version=0.9
B4J.DependsOn=Json, JavaObject
B4A.DependsOn=Json, JavaObject, XUI
"@
Set-Content -Path (Join-Path $stage "manifest.txt") -Value $manifest -NoNewline

$out = Join-Path $dist "Charta.b4xlib"
$zip = Join-Path $dist "Charta.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zip
if (Test-Path $out) { Remove-Item $out }
Rename-Item $zip $out
Write-Host "Packaged $out"

Remove-Item -Recurse -Force $stage
Get-Item $out
