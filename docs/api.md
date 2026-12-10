# Charta API (1.0)

All public modules use the `Charta*` prefix. Geometry is in points
(1/72 inch); raster DPI is always explicit.

## ChartaChart

The chart builder. `Initialize`, configure, add data, then `Build`.

### Properties

| Property | Type | Meaning |
|----------|------|---------|
| `ChartType` | String | `line`, `bar`, `stackedbar`, `hbar`, `pie`, `donut` |
| `Width`, `Height` | Double | Scene size in points (default 480 x 240) |
| `Title`, `Subtitle` | String | Wrapped title block |
| `Categories` | List | Labels; empty generates `1..n` with a warning |
| `Series` | List | `ChartaSeries` objects added with `AddSeries` |
| `Palette` | List | `#rrggbb` colours, used by series/slice index |
| `FontFamily` | String | Family passed to measurement and backends; default `Arial` |
| `ValueFormat` | String | Axis label pattern, for example `#,##0` |
| `ShowLegend` | Boolean | Default True |
| `ShowGrid` | Boolean | Default True |
| `AutoScale` | Boolean | Default True; false uses `MinValue`/`MaxValue` |
| `MinValue`, `MaxValue` | Double | Explicit axis bounds when `AutoScale` is false |
| `Margin` | Double | Outer margin in points, default 12 |
| `TitleSize`, `SubtitleSize` | Double | Text sizes in points |
| `AxisTextSize`, `LegendTextSize` | Double | Text sizes in points |
| `SeriesStrokeWidth` | Double | Line width in points, default 1.5 |
| `BackgroundColour`, `PlotBackgroundColour` | String | `#rrggbb` |
| `AxisColour`, `GridColour`, `TextColour`, `MutedTextColour` | String | `#rrggbb` |
| `Metrics` | `ChartaMetrics` | Text measurement provider |
| `Errors` | `ChartaDiagnostics` | Validation and layout diagnostics |

### Methods

| Method | Returns | Notes |
|--------|---------|-------|
| `Initialize` | — | Sets defaults; required |
| `SetCategories (Items As List)` | — | Copies labels |
| `AddSeries (Name As String, Values As List)` | `ChartaSeries` | Values must be numeric |
| `SetSeriesColour (Index As Int, Colour As String)` | — | Overrides the palette |
| `Build` | `ChartaScene` | Returns an empty scene when `Errors.HasErrors` |

Build fails as a whole: check `Chart.Errors.HasErrors` before rendering.

## Series

`ChartaSeries` carries `Name`, `Colour` and `Values`. `AddValue`/`AddValues`
append data.

## Scene

`Build` returns a versioned `ChartaScene`: a width/height in points, an ordered
list of `ChartaOp`, an optional plot rectangle and anchors. Operation types
are `move`, `line`, `polyline`, `rect`, `arc`, `text` and `image`; geometry is
rounded half-up to 0.01 pt. Backends consume the scene; they never re-scale or
re-measure. See `docs/decisions/0002-scene-contract.md`.

## ChartaPng

| Method | Returns |
|--------|---------|
| `Render (Scene As ChartaScene, Dpi As Double)` | `Byte()` PNG data |
| `RenderToFile (Scene, Dpi, Dir As String, FileName As String)` | Boolean |

`Dpi <= 0` means 72. Pixel size is `round(points / 72 * dpi)`.

- **B4J:** AWT `BufferedImage`/`Graphics2D`, headless; no JavaFX.
- **B4A:** mutable `Bitmap` plus `Canvas`; writes through a temp file in
  `File.DirInternal`.

Render one scene at a time per process: the B4J backend keeps the AWT image in
static fields, and the B4A backend uses one temp file name.

## ChartaSvg

`Render (Scene As ChartaScene) As String` returns deterministic SVG:

- LF-only, scene order preserved, at most two decimals with trailing zeros
  removed.
- XML-escaped text and attributes.
- `<text>` with explicit family/size, no embedded fonts.
- Pie/donut slices as `path` arcs; lines as `polyline`/`polygon`.

Pure B4X; usable headless on every platform.

## ChartaRepot

Level-1 bridge. Charta does not reference Repot; these helpers write a PNG
resource that a `.repot` image element can reference.

| Method | Returns |
|--------|---------|
| `RenderResource (Chart As ChartaChart, Dpi, Dir, Name)` | Resource file name, or `""` |
| `RenderSceneResource (Scene As ChartaScene, Dpi, Dir, Name)` | Resource file name, or `""` |

`Name` gets `.png` appended when it has no extension. On B4A pass a writable
folder (not `File.DirAssets`) and load the template with that folder as
`BaseDir`.

## ChartaMetrics

Text measurement provider. Metrics are injectable so goldens do not depend on
installed fonts.

| Member | Meaning |
|--------|---------|
| `UseStub` | True uses fixed advances for goldens; `ChartaChart` defaults to platform text (`False`) |
| `MeasureLine` | Single-line advance in points |
| `MeasureBlock` | Wrapping, line widths, ascent/descent and nominal line height |
| `LineHeight` | `SizePt * LineSpacing` (nominal, not platform leading) |

Applications get platform-accurate text by default. Set
`Chart.Metrics.UseStub = True` only for deterministic tests and goldens.
B4J measures with AWT, B4A with Android `Paint`; both fall back to the stub if
measurement is unavailable.

## Diagnostics

`ChartaDiagnostics` exposes `Items`, `Errors`, `Warnings`, `ErrorCount`,
`WarningCount`, `HasErrors` and `ToLines`. Each `ChartaDiagnostic` has
`Severity`, `Code`, `Message`, `Path` and `Hint`.

| Code | Meaning |
|------|---------|
| `E-CHART-001` | Unknown chart type |
| `E-CHART-002` | Width or height is not positive |
| `E-CHART-003` | No series |
| `E-CHART-004` | No categories, or a series length/category mismatch |
| `E-CHART-005` | Negative value in pie/donut |
| `E-CHART-006` | Pie/donut total is not positive |
| `W-CHART-001` | Pie/donut uses the first series only |
| `W-CHART-002` | Categories were generated from the series length |

## Units and rounding

`ChartaUnits` provides points, millimetres, centimetres, inches, explicit-DPI
pixels, `RoundTo`, invariant `FormatNumber`, `AddGrouping` and
`PointsToPixels`. Pixels require an explicit DPI; there is no ambient screen
assumption.

## Determinism

No clock, locale, environment, network or implicit DPI is read. Everything
that varies is an input. SVG output is golden-tested as text; PNG pixel
appearance is a platform tolerance, not a contract.
