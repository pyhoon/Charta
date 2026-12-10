# Build the Docsify documentation site into _site/.
#
# Copies the root documents, docs/, example READMEs and the Docsify shell
# into _site, then verifies every local Markdown link resolves inside the
# built site. Used by tools\ci.ps1 and the GitHub Pages workflow.
#
# Usage:
#   .\tools\build-docs.ps1
#   .\tools\build-docs.ps1 -OutDir C:\temp\charta-docs
#
# Preview:
#   python -m http.server 8080 --directory _site

[CmdletBinding()]
param(
    [string]$OutDir
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path $root "_site"
}

function Copy-Required([string]$RelativePath) {
    $RelativePath = $RelativePath.Replace('\', '/')
    $source = Join-Path $root $RelativePath
    if (-not (Test-Path $source)) {
        throw "Missing required file: $RelativePath"
    }
    $destination = Join-Path $OutDir $RelativePath
    $parent = Split-Path $destination -Parent
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    Copy-Item $source $destination -Force
}

Remove-Item -Recurse -Force $OutDir -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

# Root documents.
foreach ($file in @('README.md', 'PLAN.md', 'CHANGELOG.md', 'RELEASE.md', 'LICENSE', 'CONTRIBUTING.md', 'logo.svg')) {
    Copy-Required $file
}

# Guides and decisions.
$docs = Join-Path $root 'docs'
if (-not (Test-Path $docs)) { throw "Missing docs folder" }
Copy-Item $docs (Join-Path $OutDir 'docs') -Recurse -Force
# Docsify routes keep the site root as the document base. Mirror assets at the
# root so relative image paths work both on GitHub (docs/...) and in Docsify.
$assets = Join-Path $root 'docs/assets'
if (Test-Path $assets) {
    Copy-Item $assets (Join-Path $OutDir 'assets') -Recurse -Force
}

# Example overview and per-example READMEs.
Copy-Required 'examples/README.md'
Get-ChildItem (Join-Path $root 'examples') -Directory | ForEach-Object {
    $readme = Join-Path $_.FullName 'README.md'
    if (Test-Path $readme) {
        $relative = "examples/$($_.Name)/README.md"
        Copy-Required $relative
    }
}

# Docsify shell.
foreach ($file in @('index.html', '_sidebar.md', '_404.md', 'custom.css', 'favicon.svg', '.nojekyll')) {
    $source = Join-Path (Join-Path $root 'site') $file
    if (-not (Test-Path $source)) { throw "Missing site file: site/$file" }
    Copy-Item $source (Join-Path $OutDir $file) -Force
}

# Required outputs.
foreach ($file in @('index.html', '_sidebar.md', '_404.md', 'README.md', 'docs/api.md', 'docs/gallery.md', 'examples/README.md', '.nojekyll', 'CONTRIBUTING.md', 'logo.svg')) {
    if (-not (Test-Path (Join-Path $OutDir $file))) {
        throw "Docs build did not produce $file"
    }
}
foreach ($image in @('line.svg', 'bar.svg', 'stackedbar.svg', 'hbar.svg', 'pie.svg', 'donut.svg')) {
    if (-not (Test-Path (Join-Path $OutDir "docs/assets/gallery/$image"))) {
        throw "Docs build did not produce docs/assets/gallery/$image"
    }
    if (-not (Test-Path (Join-Path $OutDir "assets/gallery/$image"))) {
        throw "Docs build did not produce assets/gallery/$image"
    }
}

# Link check: every local Markdown link must resolve inside _site.
$failures = New-Object System.Collections.Generic.List[string]
$markdown = Get-ChildItem $OutDir -Recurse -Filter *.md
foreach ($file in $markdown) {
    $text = [System.IO.File]::ReadAllText($file.FullName)
    foreach ($match in [regex]::Matches($text, '\[[^\]]*\]\(([^)]+)\)')) {
        $target = $match.Groups[1].Value.Trim()
        if ($target -match '^(https?:|mailto:|#)') { continue }
        $pathPart = $target.Split('#')[0]
        if ($pathPart.Length -eq 0) { continue }
        if ($pathPart -notmatch '\.md$') {
            $relative = [System.IO.Path]::GetRelativePath($OutDir, $file.FullName)
            $failures.Add("$relative -> $target (Docsify only routes .md links)")
            continue
        }
        if ($pathPart.StartsWith('/')) {
            $resolved = Join-Path $OutDir $pathPart.TrimStart('/')
        } else {
            $resolved = Join-Path (Split-Path $file.FullName -Parent) $pathPart
        }
        if (-not (Test-Path $resolved)) {
            $relative = [System.IO.Path]::GetRelativePath($OutDir, $file.FullName)
            $failures.Add("$relative -> $target")
        }
    }
}
if ($failures.Count -gt 0) {
    $failures | ForEach-Object { Write-Host "  broken link: $_" -ForegroundColor Red }
    throw "$($failures.Count) broken documentation link(s)"
}

$count = (Get-ChildItem $OutDir -Recurse -File).Count
Write-Host "Docs site built: $OutDir ($count files, $($markdown.Count) Markdown pages)" -ForegroundColor Green
