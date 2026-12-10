# Release guide

## Version 1.0.0

- Tag: `v1.0.0`
- Library: `dist\Charta.b4xlib` (`Version=1.0`)
- Release bundle: `dist\Charta-1.0.0.zip`

## Pre-release checklist

```powershell
.\tools\ci.ps1 -RunEmulator
```

Expected gates:

| Gate | Expected |
|------|----------|
| Main suite | 140 checks, 0 errors |
| Repot bridge | 11 checks, 0 errors |
| B4J examples | build pass |
| B4A library | build pass |
| B4A example | build pass |
| B4A smoke build | build pass |
| B4A emulator suite | 39 checks, 0 errors |
| Package | `dist\Charta.b4xlib` |

Also check:

- `ChartaVersion.LibraryVersion` is `1.0.0`.
- `#LibraryVersion: 1.0` in both project files.
- `Version=1.0` in `tools/package-b4xlib.ps1`.
- `CHANGELOG.md` has the release section.
- No `0.9` or "release candidate" strings remain in docs.

```powershell
Select-String -Path README.md,PLAN.md,CHANGELOG.md,docs\*.md -Pattern '0\.9|release candidate'
```

## Build the artifacts

```powershell
.\tools\package-b4xlib.ps1
.\tools\package-release.ps1 -Version 1.0.0
```

The release bundle contains:

```text
Charta-1.0.0/
  Charta.b4xlib
  README.md
  LICENSE
  CONTRIBUTING.md
  logo.svg
  CHANGELOG.md
  RELEASE.md
  PLAN.md
  docs/
  examples/
  source/
  tools/
```

## Publish

```powershell
git add -A
git commit -m "Release 1.0.0"
# move the tag if it already exists locally and the tree changed
git tag -d v1.0.0
git tag -a v1.0.0 -m "Charta 1.0.0"
git push
git push origin v1.0.0
```

Create the GitHub release from `docs/release-notes-1.0.0.md` and attach:

- `dist\Charta.b4xlib`
- `dist\Charta-1.0.0.zip`

## Install check

1. Copy `Charta.b4xlib` to `C:\B4X\Additional\B4X\`.
2. Open `examples\b4j-server`, confirm Charta resolves and the project builds.
3. Run it; `chart.png` and `chart.svg` appear in `Objects`.
4. Run `examples\b4a` on a device/emulator and confirm the chart renders.

## Docs site

The docs are a Docsify site built from `site/` plus the Markdown files in the
repository. `.github/workflows/pages.yml` builds and deploys it to GitHub Pages
on changes under `docs/`, `site/`, `examples/`, `README.md`, `PLAN.md`,
`CHANGELOG.md` or `RELEASE.md`.

```powershell
.\tools\build-docs.ps1
python -m http.server 8080 --directory _site
```

Enable **Settings → Pages → Source: GitHub Actions** once in the repository.

## Versioning policy

- Major: scene contract or public API break.
- Minor: new chart types, backends or non-breaking options.
- Patch: fixes that do not change geometry or public surface.

The scene version is independent and must be bumped for any breaking scene
change, with regenerated goldens.
