# Developer guide

## Repository layout

```text
source/                 library modules (shared, with #If platform branches)
  B4J/Charta.b4j        library build check
  B4A/Charta.b4a        library build check
tests/
  B4J/                  unit, PNG, SVG-golden harness + fixture builder
  B4A/                  on-device smoke Activity
  RepotBridge/          end-to-end .repot fixture
fixtures/               spec.json + expected/scene.svg
examples/               b4j-server, b4j-desktop, b4j-gallery, b4a
tools/                  package, test, bridge, B4A runner, CI, release bundle
docs/                   API, compatibility, testing, decisions, guides
site/                   Docsify shell, sidebar, theme, favicon
_site/                  built documentation site (git-ignored)
```

## Pipeline

```text
data + ChartaChart
      │
      ▼
validation → scales/ticks → layout (axes, legend, title, series)
      │
      ▼
ChartaScene (versioned flat ops, points, 0.01pt emission rounding)
      │
      ├─ ChartaPng   (B4J AWT / B4A Canvas)
      ├─ ChartaSvg   (pure B4X text)
      └─ ChartaRepot (writes a PNG resource)
```

Layout runs once. Backends translate the scene; they never re-measure,
re-scale or look at chart configuration.

## Module map

| Module | Responsibility |
|--------|----------------|
| `ChartaChart` | Public builder, validation, axes, legend, title, series geometry |
| `ChartaSeries` | Named values and colour |
| `ChartaScale` | Linear/log/category value → ratio |
| `ChartaTicks` / `ChartaTickSet` | 1/2/2.5/5/10 ticks and labels |
| `ChartaNumberFormat` | Locale-free axis label patterns |
| `ChartaUnits` | Points/mm/cm/in, explicit DPI, rounding, grouping |
| `ChartaScene` / `ChartaOp` | Versioned display list and flat operation |
| `ChartaTextMetrics` / `ChartaMetrics` | Measurement contract, stub and platform metrics |
| `ChartaDiagnostics` / `ChartaDiagnostic` | Structured errors and warnings |
| `ChartaPng` | PNG backend facade |
| `ChartaSvg` | Deterministic SVG backend |
| `ChartaRepot` | Level-1 bridge (writes a PNG resource) |
| `ChartaVersion` | Library and scene version |

## Scene rules

- Units are points; raster DPI is a backend argument.
- Geometry is rounded half-up to 0.01 pt at emission.
- Scene order is paint order. Text is one op per laid-out line.
- Backends must not invent geometry, re-wrap text or re-run scales.
- A breaking change needs a new scene version, an ADR and regenerated
  goldens. See `docs/decisions/0002-scene-contract.md`.

## Adding a chart type

1. Add the type string to `ChartaChart.Build` validation.
2. Add its layout branch (`BuildCartesian`, `BuildPie` or a new builder).
3. Add validation for data constraints and a stable `E-CHART-*` code.
4. Add unit checks in `tests/B4J/ChartaTests.bas`.
5. Add a `fixtures/<name>/spec.json` and regenerate with
   `tools/test.ps1 -WriteGolden`.
6. Update `docs/api.md` and the chart type lists in the README/guide.

Keep layout deterministic: no clock, locale, random or ambient DPI.

## Adding a backend

Implement a writer that consumes `ChartaScene` in order:

| Op | Draw |
|----|------|
| `rect` | fill and/or stroke |
| `line` | stroke with dash mapping |
| `polyline` | open path; `polygon` when filled |
| `arc` | pie sector; full circle when sweep ≥ 359.9 |
| `text` | baseline at `Y + Baseline` |
| `image` | optional; charts do not emit it yet |

Numbers must come from the scene. Use the same `0.01 pt` geometry and do not
re-measure text. Add the backend to `source/` and register it in both project
files and the package manifest dependencies.

## Testing and goldens

```powershell
.\tools\test.ps1              # 140 checks: units, PNG, SVG goldens
.\tools\test.ps1 -WriteGolden # regenerate fixtures/*/expected/scene.svg
.\tools\test-repot.ps1        # 11 checks: .repot -> HTML/PDF
.\tools\run-b4a-tests.ps1     # 39 checks: on-device Canvas/Paint
.\tools\ci.ps1 -RunEmulator   # every gate
```

Goldens compare exact SVG text. Review the diff before committing a
regeneration; a golden change is a behaviour change. The fixture builder pins
stub metrics, so goldens are font-independent.

## Packaging and release

- `tools/package-b4xlib.ps1` builds `source/B4J` and packages
  `dist/Charta.b4xlib` (source-only zip + manifest).
- `tools/package-release.ps1` produces `dist/Charta-<version>.zip` with the
  library, source, examples and docs.
- `tools/build-docs.ps1` builds the Docsify site into `_site/`, checks every
  local Markdown link, and is deployed by `.github/workflows/pages.yml`.
- Version lives in `ChartaVersion`, both project files, the package manifest
  and the B4A app version. Keep them in step.

## B4X gotchas learned here

- Module and member names share a namespace with core subs. Avoid
  `NumberFormat`, `Step`, `Log`, `Span`, `Points`, `File`, `Scale`, `Density`
  and other built-in names.
- Math log is `Logarithm(Number, Base)`; `Log` writes to logcat.
- B4X strings have no `Split`; scan characters or use `Regex`.
- B4A `Path` has no `Close`; close with `LineTo` back to the start.
- B4A `File.DirApp` does not exist; use `File.DirInternal`.
- B4A `Canvas.DrawText` applies density scaling; divide the text size by
  `GetDeviceLayoutValues.Scale` when drawing into a pixel bitmap.
- `JavaObject.RunMethod` is type-strict: wrap floats in `Float` (for example
  `Paint.setTextSize`).
- B4A `#EdgeToEdgeOldDevices: True` makes the generated Activity call
  `IME.enableEdgeToEdge`; remove the attribute (and the `ime` library) if the
  project does not need edge-to-edge.
- `#If B4A` / `#If B4J` can wrap class fields and whole subs. Use it for
  platform-only members so the other IDE does not warn about unused code.
- The IDE/builder writes UTF-8 BOM and may reorder project module lines; that
  is normal and should be committed.
- Project files are case-insensitive; library names are lowercase.

## Repot boundary

Charta never references Repot. `ChartaRepot` only renders a PNG resource. The
template owns placement, and Repot owns pagination and export. Charts do not
appear in DOCX/ODT/XLSX/ODS output because those exporters consume the data
model, not page operations.
