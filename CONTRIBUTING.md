# Contributing to Charta

Thanks for taking the time to improve Charta. This project is a small,
headless-first charting library for B4X, and contributions are welcome.

## Scope

- The core must stay independent of Repot, JavaFX, Android UI and server
  request types.
- Charta produces scenes, PNG and SVG. It does not open databases or read the
  clock, locale or ambient DPI.
- The 1.0 chart types are line, bar, stacked bar, horizontal bar, pie and
  donut. New chart types are demand-gated and should start with an issue.

## Before you start

- Open an issue for bugs and larger features so the approach can be agreed
  before code is written.
- Keep pull requests focused. One behaviour change per PR is easier to review
  and to reproduce.
- Breaking scene or public API changes need an ADR and regenerated goldens.

## Development setup

Requirements:

- B4J 10.7+ and B4A 14.2+ (Android 36) installed.
- PowerShell 7.
- For the Repot bridge test only: `Repot.b4xlib` and
  `pdfbox-app-3.0.8.jar` in the additional libraries folder.
- An emulator or device for the on-device B4A gate.

See [docs/dev-guide.md](docs/dev-guide.md) for the repository layout,
architecture and module map.

## Build and test

```powershell
.\tools\test.ps1                 # units, PNG and SVG goldens (140 checks)
.\tools\test.ps1 -WriteGolden    # regenerate fixture goldens
.\tools\test-repot.ps1           # Repot bridge (11 checks)
.\tools\run-b4a-tests.ps1        # on-device B4A smoke (39 checks)
.\tools\build-docs.ps1           # Docsify site + Markdown link check
.\tools\ci.ps1 -RunEmulator      # every gate
```

A pull request should pass `tools\ci.ps1 -RunEmulator` where a device is
available. If you cannot run the device gate, say so in the PR.

## Code conventions

- Shared modules live in `source/` and use the `Charta*` prefix. Platform-only
  code uses `#If B4J` / `#If B4A` branches.
- Keep layout deterministic: no clock, locale, random values or ambient DPI.
- Backends consume `ChartaScene` operations only. Do not re-measure text or
  re-run scales in a backend.
- Text uses the injected metrics provider. Goldens set the stub explicitly.
- Avoid B4X reserved or built-in names for members (`NumberFormat`, `Step`,
  `Log`, `Span`, `Points`, `File`, `Scale`, `Density`, and similar). B4X is
  case-insensitive.
- `JavaObject.RunMethod` is type-strict: wrap floats in `Float` (for example
  `Paint.setTextSize`).
- B4A `Path` has no `Close`; close with `LineTo`. B4A uses `File.DirInternal`,
  not `File.DirApp`.
- The IDE writes UTF-8 BOM and may reorder project module lines. Commit that
  normalisation.

## Scene and API changes

- Read [docs/decisions/0002-scene-contract.md](docs/decisions/0002-scene-contract.md).
- A breaking scene change requires a new scene version, an ADR, updated
  exporters, regenerated goldens and a plan note.
- Keep the public surface documented in [docs/api.md](docs/api.md).

## Goldens

- Goldens are exact SVG text under `fixtures/<name>/expected/scene.svg`.
- Regenerate with `tools\test.ps1 -WriteGolden`.
- Review the diff before committing. A golden change is a behaviour change,
  not a formatting convenience.

## Pull requests

- Include tests for new behaviour and update the relevant docs.
- Do not commit `dist/`, `_site/`, `Objects/`, generated PNG/SVG, APKs or jars.
- Describe the user-visible effect and any platform differences.

## Bug reports

Please include:

- Charta and B4X IDE versions, and the platform (B4J desktop/server, B4A).
- The chart type and a minimal spec/data sample.
- Expected and actual output, plus `Chart.Errors` codes/messages.
- For rendering issues, the DPI and whether platform or stub metrics were used.

## License

Charta is MIT-licensed. By contributing you agree that your changes are
provided under the same license.
