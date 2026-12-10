# Build and run the Charta -> Repot Level-1 bridge test.
#
# Requires the Repot library and Apache PDFBox in the additional libraries
# folder (same as Repot's own tests):
#   C:\B4X\Additional\B4X\Repot.b4xlib
#   C:\B4X\Additional\B4J\pdfbox-app-3.0.8.jar
#
# Usage:
#   .\tools\test-repot.ps1
#   .\tools\test-repot.ps1 -NoBuild

[CmdletBinding()]
param(
    [switch]$NoBuild
)

$repo = Split-Path -Parent $PSScriptRoot
$project = Join-Path $repo 'tests\RepotBridge'
$fixture = Join-Path $project 'Fixtures\chart-report'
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
$resultFile = Join-Path $objects 'charta-repot-tests.txt'
Remove-Item $resultFile -ErrorAction SilentlyContinue
Push-Location $objects
try {
    $output = & $java "-Djava.awt.headless=true" -jar 'ChartaRepotTests.jar' $fixture 2>&1 | Out-String
    $javaCode = $LASTEXITCODE
}
finally {
    Pop-Location
}
Write-Host $output
if ($javaCode -ne 0) {
    throw "Bridge test exited with code $javaCode"
}
if (-not (Test-Path $resultFile)) {
    throw "The bridge test did not write $resultFile"
}

$summary = Get-Content $resultFile -TotalCount 1
if ($summary -match 'errors=0\b') {
    Write-Host "OK: $summary"
    exit 0
}

Write-Host "FAILED: $summary"
exit 1
