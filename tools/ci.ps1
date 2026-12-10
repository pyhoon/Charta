# CI driver for Charta.
#
# Gates:
#   1. Main suite              tools\test.ps1 (units, PNG, SVG goldens)
#   2. Repot bridge suite      tools\test-repot.ps1
#   3. B4J examples            examples\b4j-server, b4j-desktop, b4j-gallery
#   4. B4A library             source\B4A
#   5. B4A example             examples\b4a
#   6. B4A smoke build         tests\B4A
#   7. B4A emulator smoke      tools\run-b4a-tests.ps1 (with -RunEmulator)
#   8. Docs site build          tools\build-docs.ps1
#   9. Package                 dist\Charta.b4xlib
#
# Exit code 0 only when every enabled gate passes.
#
# Usage:
#   .\tools\ci.ps1
#   .\tools\ci.ps1 -SkipBridge
#   .\tools\ci.ps1 -SkipB4A
#   .\tools\ci.ps1 -SkipBridge -SkipB4A -SkipExamples

[CmdletBinding()]
param(
    [switch]$SkipBridge,
    [switch]$SkipExamples,
    [switch]$SkipB4A,
    [switch]$SkipDocs,
    [switch]$RunEmulator
)

$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$failed = $false

function Fail($msg) {
    Write-Host "FAILED: $msg" -ForegroundColor Red
    $script:failed = $true
}

function Pass($msg) {
    Write-Host "PASSED: $msg" -ForegroundColor Green
}

function Resolve-Builder([string]$relative) {
    $candidates = @(
        (Join-Path $env:ProgramFiles (Join-Path 'B4X' $relative)),
        (Join-Path $env:ProgramFiles (Join-Path 'Anywhere Software' $relative))
    )
    $found = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $found) { throw "Builder not found: $relative (looked in $($candidates -join ', '))" }
    return $found
}

$b4jBuilder = Resolve-Builder 'B4J\B4JBuilder.exe'
$b4aBuilder = Resolve-Builder 'B4A\B4ABuilder.exe'

#------------------------------------------------------------------- gate 1
Write-Host ""
Write-Host "=== Main suite ===" -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'test.ps1')
if ($LASTEXITCODE -ne 0) { Fail "main suite (exit $LASTEXITCODE)" } else { Pass "main suite" }

#------------------------------------------------------------------- gate 2
if (-not $SkipBridge) {
    Write-Host ""
    Write-Host "=== Repot bridge suite ===" -ForegroundColor Cyan
    & (Join-Path $PSScriptRoot 'test-repot.ps1')
    if ($LASTEXITCODE -ne 0) { Fail "Repot bridge suite (exit $LASTEXITCODE)" } else { Pass "Repot bridge suite" }
}

#------------------------------------------------------------------- gate 3
if (-not $SkipExamples) {
    foreach ($example in @('b4j-server', 'b4j-desktop', 'b4j-gallery')) {
        Write-Host ""
        Write-Host "=== Example $example ===" -ForegroundColor Cyan
        Push-Location (Join-Path $root "examples\$example")
        & $b4jBuilder -Task=Build
        $code = $LASTEXITCODE
        Pop-Location
        if ($code -ne 0) { Fail "example $example (exit $code)" } else { Pass "example $example" }
    }
}

#------------------------------------------------------------------- gate 4
if (-not $SkipB4A) {
    Write-Host ""
    Write-Host "=== B4A library build ===" -ForegroundColor Cyan
    Push-Location (Join-Path $root 'source\B4A')
    & $b4aBuilder -task=Build -obfuscate=False
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { Fail "B4A library (exit $code)" } else { Pass "B4A library" }

    if (-not $SkipExamples) {
        Write-Host ""
        Write-Host "=== Example b4a ===" -ForegroundColor Cyan
        Push-Location (Join-Path $root 'examples\b4a')
        & $b4aBuilder -task=Build -obfuscate=False
        $code = $LASTEXITCODE
        Pop-Location
        if ($code -ne 0) { Fail "example b4a (exit $code)" } else { Pass "example b4a" }
    }

    Write-Host ""
    Write-Host "=== B4A smoke build ===" -ForegroundColor Cyan
    Push-Location (Join-Path $root 'tests\B4A')
    & $b4aBuilder -task=Build -obfuscate=False
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { Fail "B4A smoke build (exit $code)" } else { Pass "B4A smoke build" }

    if ($RunEmulator) {
        Write-Host ""
        Write-Host "=== B4A emulator smoke suite ===" -ForegroundColor Cyan
        & (Join-Path $PSScriptRoot 'run-b4a-tests.ps1') -NoBuild
        if ($LASTEXITCODE -ne 0) { Fail "B4A emulator suite (exit $LASTEXITCODE)" } else { Pass "B4A emulator suite" }
    }
}

#------------------------------------------------------------------- gate 5
if (-not $SkipDocs) {
    Write-Host ""
    Write-Host "=== Docs site build ===" -ForegroundColor Cyan
    try {
        & (Join-Path $PSScriptRoot 'build-docs.ps1')
        Pass "docs site"
    }
    catch {
        Fail "docs site: $_"
    }
}

#------------------------------------------------------------------- package
Write-Host ""
Write-Host "=== Package ===" -ForegroundColor Cyan
try {
    & (Join-Path $PSScriptRoot 'package-b4xlib.ps1')
    Pass "package"
}
catch {
    Fail "package: $_"
}

#------------------------------------------------------------------- result
Write-Host ""
if ($failed) {
    Write-Host "CI FAILED" -ForegroundColor Red
    exit 1
}
Write-Host "CI PASSED" -ForegroundColor Green
exit 0
