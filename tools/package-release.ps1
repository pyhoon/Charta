# Build the Charta release bundle.
#
# Produces dist\Charta-<Version>.zip containing the library, source, examples,
# docs and tooling. Run tools\package-b4xlib.ps1 first (or let this script do
# it) so the .b4xlib in the bundle is current.
#
# Usage:
#   .\tools\package-release.ps1
#   .\tools\package-release.ps1 -Version 1.0.0
#   .\tools\package-release.ps1 -NoBuild

[CmdletBinding()]
param(
    [string]$Version = "1.0.0",
    [switch]$NoBuild
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$b4xlib = Join-Path $dist "Charta.b4xlib"
$stageRoot = Join-Path $env:TEMP "charta-release-$Version"
$stage = Join-Path $stageRoot "Charta-$Version"
$zip = Join-Path $dist "Charta-$Version.zip"

if (-not $NoBuild) {
    & (Join-Path $PSScriptRoot "package-b4xlib.ps1")
}
if (-not (Test-Path $b4xlib)) {
    throw "Missing $b4xlib; run tools\package-b4xlib.ps1"
}

Remove-Item -Recurse -Force $stageRoot -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $stage | Out-Null

Copy-Item $b4xlib (Join-Path $stage "Charta.b4xlib")
Copy-Item (Join-Path $root "README.md") $stage
Copy-Item (Join-Path $root "LICENSE") $stage
Copy-Item (Join-Path $root "CONTRIBUTING.md") $stage
Copy-Item (Join-Path $root "logo.svg") $stage
Copy-Item (Join-Path $root "CHANGELOG.md") $stage
Copy-Item (Join-Path $root "RELEASE.md") $stage
Copy-Item (Join-Path $root "PLAN.md") $stage
Copy-Item (Join-Path $root "docs") (Join-Path $stage "docs") -Recurse
Copy-Item (Join-Path $root "source") (Join-Path $stage "source") -Recurse
Copy-Item (Join-Path $root "examples") (Join-Path $stage "examples") -Recurse
Copy-Item (Join-Path $root "tools") (Join-Path $stage "tools") -Recurse

# Drop build output and IDE state from the staged tree.
Get-ChildItem $stage -Recurse -Directory -Force |
    Where-Object { $_.Name -in @('Objects', 'AutoBackups', 'bin', '.git', '.vscode') } |
    ForEach-Object { Remove-Item -Recurse -Force $_.FullName }
Get-ChildItem $stage -Recurse -File -Force -Include *.meta,*.apk,*.jar,*.b4xlib |
    Where-Object { $_.FullName -ne $b4xlib -and $_.Name -ne 'Charta.b4xlib' } |
    ForEach-Object { Remove-Item -Force $_.FullName }

Get-ChildItem $stage -Recurse -File -Force -Filter '.gitkeep' | Remove-Item -Force

if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path $stage -DestinationPath $zip
Remove-Item -Recurse -Force $stageRoot

Write-Host "Release bundle: $zip" -ForegroundColor Green
Get-Item $zip
