# Changelog

All notable changes to Charta are recorded here. The format follows
Keep a Changelog; versions follow Semantic Versioning once 1.0 is reached.

## Unreleased

### Added

- Docsify documentation site with a GitHub Pages deployment workflow
  (`.github/workflows/pages.yml`), a local builder with Markdown link checking
  (`tools/build-docs.ps1`) and a CI docs gate.
- Per-example READMEs for the B4J server, B4J desktop and B4A examples.
- README badges, SVG logo, Contributing/Support/Sponsor sections and
  `CONTRIBUTING.md`.
- Chart gallery page (`docs/gallery.md`) with committed SVG previews for line,
  bar, stacked bar, horizontal bar, pie and donut.

## 1.0.0 - 2026-12-10

### Added

- Deterministic core: points/units conversion, half-up rounding, locale-free
  number formatting with grouping and percent, explicit DPI pixel sizing.
- Versioned scene contract (v1) with flat operations: move, line, polyline,
  rect, arc, text, image; 0.01 pt emission rounding; optional plot rectangle.
- Scales: linear, logarithmic and category, with reverse support.
- Tick selection on the 1 / 2 / 2.5 / 5 / 10 grid, plus logarithmic decades
  and category labels.
- Stub metrics provider with documented advances and injected line metrics,
  so goldens do not depend on installed fonts.
- Chart builder (`ChartaChart`): line, grouped bar, stacked bar, horizontal
  bar, pie and donut; automatic value scales, 1/2/2.5/5/10 ticks, category
  labels with overlap thinning, title/subtitle, legend, palette and explicit
  value formats.
- Chart validation diagnostics: unknown type, zero size, missing series,
  category/value length mismatch, negative or zero pie data.
- PNG backend (`ChartaPng`): explicit DPI, B4J Java2D (headless AWT) and B4A
  Android Canvas. B4J renders PNG bytes and files; B4A renders through a
  mutable bitmap and a temp file. PNG signature and pixel dimensions are
  asserted at 72/144/300 DPI.
- Platform text measurement: AWT on B4J, Android Paint on B4A, falling back
  to the deterministic stub when unavailable.
- SVG backend (`ChartaSvg`): pure B4X, LF-only deterministic output with
  fixed-precision numbers, XML escaping, polyline/polygon series, pie/donut
  arc paths, text with explicit families and sizes. Runs headless everywhere.
- Structured diagnostics collection (errors, warnings, stable codes).
- B4J and B4A library projects; `dist\Charta.b4xlib` packaging; 140-check
  unit-test harness (`tools/test.ps1`).

- Fixture harness: `fixtures/<name>/spec.json` builds a chart and compares
  `expected/scene.svg` exactly. `tools/test.ps1 -WriteGolden` regenerates the
  goldens. Seven chart fixtures and three validation fixtures ship.
- Repot Level-1 bridge (`ChartaRepot`): `RenderResource`/`RenderSceneResource`
  write a chart PNG into a template resource folder and return its name. The
  end-to-end fixture loads a real `.repot` template, builds through Repot and
  asserts the chart reaches HTML and PDF.
- Examples: B4J server (headless PNG/SVG), B4J desktop (JavaFX window) and
  B4A (Activity showing the generated PNG).
- `tools/ci.ps1` runs the main suite, the Repot bridge, both B4J examples, the
  B4A library, the B4A example and packaging as one gate. `-RunEmulator` adds
  the on-device B4A smoke suite.
- B4A smoke app (`tests/B4A`) and runner (`tools/run-b4a-tests.ps1`): renders
  PNGs on Android Canvas and asserts dimensions and Paint metrics. Passes 39
  checks on emulator-5554.
- Public API (`docs/api.md`) and platform/format compatibility
  (`docs/compatibility.md`) reference docs.

### Changed

- `ChartaChart` now defaults to platform text metrics. The fixture builder
  sets `Metrics.UseStub = True` explicitly so goldens stay font-independent.
- Cleanup: removed unused `ChartaSeries.LabelPattern`, `ChartaOp.Underline`
  and the unused `DrawLabelLeft` helper; dropped unused `json`/`xui` project
  libraries. Core manifests now depend on `JavaObject` only.
- Removed the unused edge-to-edge/IME dependency from B4A projects; B4A-only
  metrics and PNG members are wrapped in `#If B4A` so B4J builds are
  warning-free. Removed redundant `.gitkeep` placeholders.

### Notes

- PNG and SVG backends are implemented. SVG is the deterministic reference
  output; PNG is the placement artifact.
- B4J desktop, B4J server and B4A are runtime-verified for their declared
  scope.
- The Repot bridge test needs `Repot.b4xlib` and PDFBox installed; it is a
  separate gate (`tools/test-repot.ps1`).
- Charts are not included in DOCX/ODT/XLSX/ODS exports; those exporters are
  built from the data model, not page operations.
- Tests and fixtures use the deterministic stub metrics; applications use
  platform metrics unless they opt into the stub.
- Scenes are internal; the JSON scene writer is not part of 1.0.
