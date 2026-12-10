# Build and run the Charta M1 tests.
#
# Mirrors Repot's tools/run-fixtures.ps1: a B4J console app cannot set a
# process exit code, so this wrapper reads the summary file and maps
# errors=0 to exit 0.
#
# Usage:
#   .\tools\test.ps1
#   .\tools\test.ps1 -NoBuild
#   .\tools\test.ps1 -WriteGolden   # regenerate fixtures/*/expected/scene.svg

[CmdletBinding()]
param(
    [switch]$NoBuild,
    [switch]$WriteGolden
)

$repo = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repo 'tests\B4J'
$builderCandidates = @(
    (Join-Path $env:ProgramFiles 'B4X\B4J\B4JBuilder.exe'),
    (Join-Path $env:ProgramFiles 'Anywhere Software\B4J\B4JBuilder.exe')
)
$builder = $builderCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $builder) {
    throw "B4JBuilder not found (looked in $($builderCandidates -join ', '))"
}

function Get-JavaBin {
    $ini = Join-Path $env:APPDATA 'Anywhere Software\B4J\b4xV5.ini'
    if (Test-Path $ini) {
        $line = Select-String -Path $ini -Pattern '^JavaBin=(.+)$' | Select-Object -First 1
        if ($line) { return $line.Matches[0].Groups[1].Value.Trim() }
    }
    return $null
}

if (-not $NoBuild) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    Push-Location $project
    try {
        $buildLog = & $builder -Task=Build 2>&1 | Out-String
        $buildCode = $LASTEXITCODE
    }
    finally {
        Pop-Location
        $ErrorActionPreference = $previous
    }
    if ($buildCode -ne 0) {
        Write-Host $buildLog
        throw "Build failed with exit code $buildCode"
    }
    Write-Verbose $buildLog
}

$javaBin = Get-JavaBin
if ($javaBin) {
    $java = Join-Path $javaBin 'java.exe'
}
else {
    $java = 'java'
}

$objects = Join-Path $project 'Objects'
$fixtures = Join-Path $repo 'fixtures'
$resultFile = Join-Path $objects 'charta-tests.txt'
Remove-Item $resultFile -ErrorAction SilentlyContinue
Push-Location $objects
try {
    $javaArgs = @("-Djava.awt.headless=true", "-jar", "ChartaTests.jar", $fixtures)
    if ($WriteGolden) { $javaArgs += "write" }
    $output = & $java @javaArgs 2>&1 | Out-String
    $javaCode = $LASTEXITCODE
}
finally {
    Pop-Location
}
Write-Host $output
if ($javaCode -ne 0) {
    throw "Test runner exited with code $javaCode"
}
if (-not (Test-Path $resultFile)) {
    throw "The runner did not write $resultFile"
}

$summary = Get-Content $resultFile -TotalCount 1
if ($summary -match 'errors=0\b') {
    Write-Host "OK: $summary"
    exit 0
}

Write-Host "FAILED: $summary"
exit 1
