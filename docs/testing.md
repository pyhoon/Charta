# Testing

## Run the suite

```powershell
.\tools\test.ps1                 # build + unit, PNG and SVG-golden checks
.\tools\test.ps1 -NoBuild        # reuse the existing jar
.\tools\test.ps1 -WriteGolden    # regenerate fixtures/*/expected/scene.svg
```

The B4J console runner writes `charta-tests.txt` in its `Objects` folder.
`tools/test.ps1` reads the first line and maps `errors=0` to exit code 0,
because a B4J console app cannot set a process exit code itself.

## What is covered

| Area | Checks |
|------|--------|
| Units, rounding, invariant formatting | conversions, grouping, percent, negative sections |
| Ticks and scales | 1/2/2.5/5/10 steps, log decades, category bands |
| Scene contract | version, operation types, 0.01 pt rounding, plot rect |
| Stub metrics | fixed advances, wrapping, explicit newlines |
| Chart builder | line, bar, stacked bar, horizontal bar, pie, donut; validation codes |
| PNG | signature bytes and pixel dimensions at 72/144/300 DPI; file write |
| SVG | header/viewBox, escaping, LF-only output, deterministic repeat, pie path, polyline |
| Fixtures | seven SVG goldens and three validation specs |

## Fixture format

Each fixture lives in `fixtures/<name>/`:

```text
spec.json                 chart definition and expectations
expected/scene.svg        exact golden, LF endings
```

`spec.json` keys (all optional except `series`):

| Key | Meaning |
|-----|---------|
| `type` | `line`, `bar`, `stackedbar`, `hbar`, `pie`, `donut` |
| `width`, `height` | scene size in points |
| `title`, `subtitle` | text blocks |
| `valueFormat` | axis label pattern, for example `#,##0` |
| `showLegend`, `showGrid`, `autoScale` | booleans |
| `minValue`, `maxValue` | explicit axis bounds when `autoScale` is false |
| `margin` | outer margin in points |
| `palette` | array of `#rrggbb` strings |
| `categories` | array of labels; omitted means `1..n` |
| `series` | array of `{ "name", "colour", "values" }` |
| `expectError` | diagnostic code the build must produce (no golden) |
| `expectWarning` | diagnostic code the build must produce (golden still compared) |

## Determinism rules

- The fixture builder sets the stub metrics provider explicitly, so goldens do
  not depend on fonts installed on the machine. Applications use platform
  metrics by default; set `Chart.Metrics.UseStub = True` only for tests or a
  deliberate platform-fidelity fixture.
- SVG is LF-only, fixed precision (at most two decimals, trailing zeros
  trimmed), scene order preserved, with no clock, locale, ids or timestamps.
- Regenerate goldens only after reviewing the SVG diff. A golden change is a
  behavioural change, not a formatting convenience.

## Adding a fixture

1. Create `fixtures/<name>/spec.json`.
2. Run `.\tools\test.ps1 -WriteGolden`.
3. Inspect `fixtures/<name>/expected/scene.svg` in a browser or editor.
4. Run `.\tools\test.ps1` again and confirm `errors=0`.

## CI

`tools/ci.ps1` runs every gate:

1. `tools/test.ps1` — units, PNG and SVG goldens (140 checks)
2. `tools/test-repot.ps1` — Repot bridge fixture (11 checks)
3. `examples/b4j-server`, `examples/b4j-desktop` and `examples/b4j-gallery` builds
4. `source/B4A` build
5. `examples/b4a` build
6. `tests/B4A` smoke build
7. `tools/build-docs.ps1` — Docsify site plus local Markdown link check
8. `tools/package-b4xlib.ps1`

With `-RunEmulator`, the connected device/emulator is used to install and run
the B4A smoke suite (`tools/run-b4a-tests.ps1 -NoBuild`); it reports 39 checks
on `emulator-5554`.

Options: `-SkipBridge`, `-SkipExamples`, `-SkipB4A`, `-SkipDocs`, `-RunEmulator`.

## Documentation site

`tools/build-docs.ps1` assembles `_site/` from `site/`, the root documents,
`docs/` and the example READMEs, then fails if any local Markdown link is
broken. GitHub Pages deploys `_site/` through `.github/workflows/pages.yml`.

```powershell
.\tools\build-docs.ps1
python -m http.server 8080 --directory _site
```

## Repot bridge

`tools/test-repot.ps1` runs a separate end-to-end gate:

1. Renders a chart PNG into `tests/RepotBridge/Fixtures/chart-report/`.
2. Loads `template.repot`, whose image element references that PNG.
3. Sets a `Rows` dataset and builds the report through Repot.
4. Asserts the HTML contains `<img` and `chart.png`.
5. Exports PDF and asserts a non-zero page count.

Requirements: `C:\B4X\Additional\B4X\Repot.b4xlib` and
`C:\B4X\Additional\B4J\pdfbox-app-3.0.8.jar`. The generated `chart.png`,
`report.html` and `report.pdf` are git-ignored.

## B4A

The B4A library and test sources compile against Android 36. The on-device
smoke suite lives in `tests\B4A` and can be run when a device/emulator is
attached:

```powershell
.\tools\run-b4a-tests.ps1
.\tools\ci.ps1 -RunEmulator
```

The Activity logs `CHARTA_B4A PASS checks=N errors=0` (or `FAIL ...`). The
runner builds, installs, launches `b4a.example/.main`, waits for that line in
logcat and exits:

| Exit | Meaning |
|------|---------|
| 0 | all checks passed |
| 1 | one or more checks failed |
| 2 | no summary line (crash or timeout) |
| 3 | environment problem (builder, adb or device missing) |

The suite proves that Android `Canvas` PNG rendering, `Paint` text metrics,
PNG dimensions at 72/144 DPI and the pure-B4X SVG path actually run on the
device. It passed **39 checks, 0 errors** on `emulator-5554`. The runner still
exits 3 with a clear message when no device is attached.
