# Charta — a headless-first charting library for B4X

Status: **planning; M0-M7 complete, 0.9.0 release candidate (2026-12-10).**
This document is the plan of record for a standalone charting library that
complements Repot without becoming part of its engine.

- Repository: `C:\Projects\Charta` (sibling of `Repot` and `RepotDesigner`)
- Library package: `Charta.b4xlib`
- Module prefix: `Charta*`
- License: MIT (copyright holder to be filled in before first commit)
- First consumer: Repot reports (image resource path), optional op bridge later

## 1. Why this project exists

The B4X ecosystem has mature *UI* chart controls and several platform-locked
wrappers, but no library that is all of:

1. **headless** (no Android view, no JavaFX window, usable from a B4J server),
2. **deterministic** (same data in, same scene out, golden-testable),
3. **vector-capable** (SVG, and PNG at an explicit DPI),
4. **cross-platform** (B4J and B4A from one source), and
5. **MIT** (no LGPL or donationware in the core).

Repot's own commitments — headless server export, explicit DPI, no ambient
clock/locale, build-once-export-many — cannot be met by wrapping xChart,
jCharts, JFreeChart or MPAndroidChart. Charta closes that gap, and is useful
outside Repot (dashboards, exports, thumbnails, server jobs).

The survey that motivates this plan is in [§11 References](#11-references-prior-art).

## 2. Name

**Charta** (pronounced *KAR-ta*): Latin for paper, sheet, or charter. It reads
as "chart", evokes print, and is a sibling in tone to "Repot" (a plain word
with a second meaning). It does not use the `x…` prefix that Klaus's library
family (`xChart`, `xGraph`, `xGantt`) already occupies, so it cannot be
mistaken for a fork.

Alternatives considered, in case the name is rejected:

| Name | Why | Risk |
|------|-----|------|
| **Octavo** | Book/print format; precise, memorable | Less obviously about charts |
| **Inkline** | Ink + line chart; print feel | Two-word compound |
| **Quire** | A gathering of paper sheets | Homophone with "choir" |
| **Plotline** | Narrative + data line | Several analytics products use it |
| **B4XPlot** | Maximum search discoverability | Implies an official B4X library |

Rename cost is low while the repo is empty; do it before the first b4xlib is
published.

### 2.1 Identity and collision check (2026-12-10)

Decision record: [ADR 0001](docs/decisions/0001-project-identity.md).

The published identity is qualified as **Charta for B4X**:

| Artefact | Value |
|----------|-------|
| Repository folder | `C:\Projects\Charta` |
| Library package | `Charta.b4xlib` |
| Module prefix | `Charta*` |
| Public title | "Charta for B4X" |
| Git repository | `pyhoon/Charta` |

There is **no B4X collision**: no existing B4X library or forum thread uses the
name. Outside B4X, however, Charta is crowded in the same functional space:
`getcharta.ai` (programmatic chart API), `@charta/mcp` (SVG/PNG chart server),
PyPI `charta` (dashboards), Go `charta` (interactive charts), NuGet `Charta`
(PDF generation) and Charta Health. The name is therefore never presented as a
global brand, and the `pyhoon/Charta` repository disambiguates searches by
owner. If
the project is ever published beyond B4X, rename to `Octavo` or `Inkline`
rather than compete with the existing products.

## 3. Scope and non-goals

### 3.1 In scope (v1.0)

- A chart **specification model** (type, data, palette, axes, legend, title).
- A deterministic **scene** (flat display list), analogous to Repot's render
  document, versioned from day one.
- **Scales**: linear, logarithmic, category, and time. Tick selection on the
  1 / 2 / 2.5 / 5 / 10 grid (the convention xChart and xGraph use).
- **Chart types**: line, area, vertical bar, stacked bar, horizontal bar,
  pie, donut, scatter, bubble. Later: candle, waterfall, radar, Gantt.
- **Backends**: PNG (B4J via AWT Java2D; B4A via Canvas) and SVG (pure B4X
  string output, works headless everywhere).
- **Text**: title, subtitle, axis labels, tick labels, legend, value labels.
- **Deterministic formatting**: explicit number formats, explicit palette,
  explicit fonts, explicit DPI, no locale or clock reads.
- **Golden tests** from a text SVG scene, plus PNG structural checks.
- **Repot bridge**: render a chart to a PNG resource that a `.repot`
  template references with an `image` element.

### 3.2 Out of scope (v1.0)

- Interactive charts (zoom, touch, hover, cursors). A separate optional UI
  module may wrap `xChart`/`xGraph` snapshots later.
- Animations, transitions, gradients, 3D.
- Chart embedding in DOCX/ODT/XLSX/ODS output. Repot's Office exporters do
  not consume page ops; changing that is a Repot core decision, not Charta.
- A visual chart designer.
- Data access. Like Repot, Charta never opens a database; the host supplies
  arrays/lists.
- Native render-document ops inside Repot's paginated pages (Level 3). Tracked
  as a possibility, not a promise.
- B4i. The architecture must not preclude it, but no claim is made.

## 4. Architecture

### 4.1 Pipeline

```text
  spec (type, data, style)
        │
        ▼
  ┌──────────────────────────────────────────────┐
  │ ChartaChart: validate → scale → layout        │
  │ (axes, ticks, series geometry, legend, text)  │
  └───────────────────┬──────────────────────────┘
                      ▼
  ChartaScene (versioned flat display list, points)
        │
        ├──► ChartaPngB4J   (AWT Java2D → PNG, works headless)
        ├──► ChartaPngB4A   (Canvas → PNG)
        ├──► ChartaSvg      (pure B4X → SVG text)
        └──► adapters       (xChart snapshot, Chart.js HTML, Repot ops)
```

Only `ChartaChart` knows what a chart is. Backends know only the scene. This
is the same discipline as Repot: layout once, export many.

### 4.2 Layers and allowed dependencies

| Layer | Responsibility | May depend on |
|-------|----------------|---------------|
| Spec | Public model: chart type, series, axes, style, formats | nothing platform-specific |
| Scale | Value → position: linear/log/category/time, ticks, nice numbers | spec |
| Layout | Series geometry, axis boxes, legend/title boxes, label placement | scale, metrics |
| Scene | Immutable, versioned flat ops in points | layout output only |
| Backend | Encode scene to PNG or SVG | scene, platform APIs |
| Metrics | Text measurement and font resolution | platform APIs |
| Adapter | Repot resource bridge, snapshot bridges | Scene, host API |

Dependencies point downward. No backend may re-run scaling or re-measure text
(except to draw the exact lines the scene already resolved).

### 4.3 Units and determinism

- Geometry unit: **points** (1/72 inch), `Double`, rounded half-up to 0.01 pt
  at scene emission. Same rule and precision as Repot.
- Raster DPI is an **explicit argument**. There is no implicit screen DPI.
- Font sizes in points. Stroke widths in points.
- No reads of `DateTime.Now`, default locale, environment, network, or the
  filesystem. The host supplies every varying input.
- Category series are sorted deterministically; ties break by declared order.
- Number formatting uses an explicit pattern, not the platform locale.
- SVG output uses fixed decimal places and a fixed operation order so it can
  be diffed as text.
- Font *metrics* are injected (see 4.6), so goldens do not depend on the
  machine's installed fonts.

### 4.4 Scene contract (v1, frozen before layout is written)

```text
ChartaScene
  Version = 1
  Width, Height        points
  Ops[]                paint order
  Plot[]               optional named regions (plot area, legend, title)
  Anchors[]            named positions for tooltips/links (future)

ChartaOp
  Type                 move | line | polyline | rect | arc | text | image
  X, Y, X2, Y2, W, H
  Points()             flat x,y pairs for polyline
  StrokeColour         #rrggbb, empty = none
  FillColour           #rrggbb, empty = none
  StrokeWidth          points
  Dash                 empty | dash names
  Text, FontFamily, FontSize, Bold, Italic, Align, Colour
```

A flat op class is used for the same reason Repot uses one: B4X has no stable
interface mechanism at this boundary, and a canonical writer can serialise it
without reflection. Changing the contract requires a new scene version.

### 4.5 Backends

| Backend | Platform | Mechanism | Headless | Output |
|---------|----------|-----------|----------|--------|
| `ChartaPngB4J` | B4J | Inline Java + AWT `BufferedImage`/`Graphics2D` | **Yes** (AWT is already used by Repot's measurement) | PNG bytes/file |
| `ChartaPngB4A` | B4A | `B4XCanvas` / `BitmapCreator` | App process only | PNG bytes/file |
| `ChartaSvg` | B4J / B4A | Pure B4X string builder | **Yes** | SVG string |

Design notes:

- B4J's AWT path is deliberate: Repot already measures with AWT on B4J, so
  fonts, antialiasing and headlessness behave consistently with report text.
  Do **not** use JavaFX for the core raster backend.
- The B4A Canvas backend will not match B4J pixel-for-pixel. Document this as
  a fidelity tolerance, exactly as Repot does for platform fonts.
- SVG is the deterministic reference output: no platform fonts are embedded,
  text is `<text>` with explicit `font-family`/`font-size`, and geometry is
  fixed-precision. This is what goldens compare.
- A later `ChartaPngDpi` helper computes pixel size as
  `round(points / 72 * dpi)` with a documented rounding rule.

### 4.6 Metrics provider

Text-driven layout (tick label spacing, legend width, title height) must not
silently depend on the host font.

```vb
' Injected by the caller; production uses the platform metrics.
Sub Measure(Text As String, Family As String, SizePt As Double, Bold As Boolean, Italic As Boolean) As ChartaTextMetrics
Sub LineHeight(...) As Double
```

Ship two implementations:

- `ChartaMetricsAwt` (B4J) — real font metrics.
- `ChartaMetricsStub` (tests) — deterministic fixed-width metrics.

Goldens use `ChartaMetricsStub`. Report/app output uses the platform metrics.
This mirrors Repot's "ask for numbers, lay out deterministically" rule.

### 4.7 Public API (draft)

```vb
Dim Chart As ChartaChart
Chart.Initialize
Chart.ChartType = "bar"               ' line|bar|stackedbar|hbar|pie|donut|scatter|bubble
Chart.Width = 480                     ' points
Chart.Height = 240
Chart.Title = "Revenue by month"
Chart.Palette = Array("#1f4e79", "#c55a11", "#548235")
Chart.ValueFormat = "#,##0"

Chart.SetCategories(Months)           ' List of String
Chart.AddSeries("Revenue", Revenue)   ' List of Double
Chart.AddSeries("Cost", Cost)

Dim Scene As ChartaScene = Chart.Build
If Chart.Errors.Size > 0 Then
    For Each D As ChartaDiagnostic In Chart.Errors
        Log(D.Code & ": " & D.Message)
    Next
    Return
End If

' PNG at an explicit DPI (B4J and B4A share the call site).
File.WriteBytes(Dir, "chart.png", ChartaPng.Render(Scene, 144))

' SVG, usable headless and in HTML reports.
Dim Svg As String = ChartaSvg.Render(Scene)
```

Diagnostics follow Repot's shape: stable code, element path, message,
severity. Build fails as a whole or not at all.

## 5. Repot integration

Three levels, in order of cost. Only Level 1 is promised for Charta v1.0.

### Level 1 — image resource (recommended, no Repot change)

1. Charta renders `chart.png` into the template's resource directory (or a
   writable cache dir on B4A, which cannot write `File.DirAssets`).
2. The `.repot` template has an `image` element with a fixed rectangle.
3. Repot validates, paginates and exports as usual.

This works with today's PDF, HTML and B4A print paths and needs zero changes
to Repot. It also respects Repot's rule that layout owns geometry: the chart
gets exactly the rectangle the template reserved.

### Level 2 — adapter emits scene ops (experimental, no core change)

`ChartaRepot.ToOps(Scene, X, Y, Scale)` maps scene ops to Repot
`line`/`rect`/`text` ops. This gives vector charts in PDF and HTML without a
new op type. It must be treated as an **adapter**, not a supported mutation
of `ReportRenderDocument`; prefer a pre-layout template rewrite or a reserved
placeholder so space is allocated before pagination.

### Level 3 — native chart op (not planned)

A `chart` op in Repot's render document, accepted by the validator and
implemented by every visual exporter, is a Repot milestone with its own ADR,
version bump and golden regeneration. Charta can supply the geometry, but the
contract change belongs to Repot.

**Office exports:** DOCX/ODT/XLSX/ODS are built from `ReportDefinition` and
`ReportDataBinder`, not from page ops, so charts will not appear there via
either Level 1 or 2. Say so up front.

## 6. Packaging and dependencies

- One `Charta.b4xlib` containing the shared modules. Source-only, like
  `Repot.b4xlib`.
- Shared modules live at `source/*.bas`; platform branches use `#If B4J` /
  `#If B4A` as Repot does.
- B4J manifest: `B4J.DependsOn=Json, JavaObject` (AWT is in the JDK; no jar).
- B4A manifest: `B4A.DependsOn=Json, JavaObject` plus the canvas dependency
  actually used (`BitmapCreator` if required).
- No third-party jar in the core. No LGPL component is linked into the
  library; optional adapters document their own licenses.
- `tools/package-b4xlib.ps1` mirrors Repot's script: build check, stage
  modules, write `manifest.txt`, zip to `dist\Charta.b4xlib`.

## 7. Testing and goldens

| Test | Gate | What it proves |
|------|------|----------------|
| Scale unit tests | B4J | Tick selection, log domains, category positions |
| Scene goldens (SVG text) | B4J | Deterministic geometry, op order, text content |
| Number-format tests | B4J | Explicit patterns, no locale leakage |
| PNG structure | B4J | PNG magic, pixel dimensions for a given DPI |
| B4A smoke | B4A (emulator) | Build succeeds, PNG non-empty, expected dimensions |
| Repot fixture | B4J | A real `.repot` renders the generated chart image |

Goldens live in `fixtures/<name>/expected/scene.svg` plus the input
`spec.json`. PNG pixel comparison is not a gate; it is a manual inspection
for print quality.

## 8. Milestones

Estimates assume one developer with agent assistance, planning ranges only.

| Milestone | Scope | Estimate |
|-----------|-------|----------|
| M0 | Repo skeleton, ADR 0001 (scope + scene v1), LICENSE owner, build/package scripts, name check | 1 week |
| M1 | Units, scales (linear/log/category/time), ticks, number formats, spec model, diagnostics | 2 weeks |
| M2 | Line, area, bar, stacked bar, horizontal bar, pie, donut, scatter; axes, ticks, legend, title | 2–3 weeks |
| M3 | B4J AWT PNG backend; B4A Canvas PNG backend; explicit DPI; B4A smoke | 1–2 weeks |
| M4 | Pure-B4X SVG backend with fixed precision and stable ordering | 1 week |
| M5 | Stub metrics provider, fixtures, SVG goldens, PNG checks, CI script | 1 week |
| M6 | Repot Level-1 bridge + one end-to-end fixture; Level-2 spike behind a flag | 1 week |
| M7 | Docs (API, compatibility, testing), examples (B4J desktop, B4J server, B4A), CI, packaging; 0.9.0 RC. v1.0 is gated on the B4A emulator smoke run | done |

Indicative: v0.1 (PNG only) at M0–M3, about 6–8 weeks; v1.0 at M0–M7,
about 8–11 weeks. Vector/SVG is deliberately early because it is the real
differentiator and the cheapest golden format.

**Progress (2026-12-10):** M0–M7 are complete; the repository is at
**0.9.0 release candidate**. The deterministic core, the chart builder, the
PNG backends, the pure-B4X SVG backend, the fixture/golden harness, the
Level-1 Repot bridge, three examples and the CI driver are in place. The main
suite passes 140 checks, the bridge 11, and `tools/ci.ps1` passes every gate
including the B4J examples, B4A library and B4A example builds.

The v1.0 gate has two remaining items:

1. Run the B4A smoke suite on an emulator/device. The app and runner are
   ready: `tests\B4A` builds and `tools\run-b4a-tests.ps1` installs, launches
   and checks the `CHARTA_B4A` summary line. It asserts Canvas PNG dimensions
   at 72/144 DPI and that Android Paint metrics are available. No emulator is
   attached in this environment.
2. Flip the chart builder's `Metrics.UseStub` default to platform text once
   that run confirms the B4A density adjustment.

Until then the release stays at 0.9.0 and the B4A PNG backend is marked
compile-verified, not runtime-verified.

Post-1.0, demand-gated: candle, waterfall, radar, bubble, Gantt (learn from
`xGantt`), interactive UI wrapper (xChart snapshots), Chart.js HTML adapter,
B4i backend.

## 9. Risks

| Risk | Mitigation |
|------|------------|
| Font metrics differ across platforms and machines | Injectable metrics provider; goldens with stub metrics; document tolerances |
| Raster print quality | SVG as the fidelity target; explicit high-DPI PNG; no silent DPI |
| Scope creep into interactive charts | Core is a renderer; interaction is a separate optional module |
| Temptation to link LGPL (JFreeChart, Pygal) | Core stays MIT; adapters are optional and documented |
| B4A Canvas divergence | B4J is the golden platform; B4A is smoke + tolerance |
| Name collision outside B4X | Publish as "Charta for B4X" and `charta-b4x`; rename to Octavo/Inkline before any non-B4X release (ADR 0001) |
| Repot coupling | No reverse dependency: Repot must never reference Charta |

## 10. Open questions

1. Is headless B4J server chart generation a hard requirement for v1?
   (Assumed **yes**; it drives the AWT and SVG backends.)
2. Which chart types are must-have for the first public release? Draft:
   line, bar, stacked bar, pie/donut.
3. Is a chart required inside DOCX/XLSX exports, or is PDF/HTML enough?
4. For Repot, is Level 1 (image resource) sufficient for v1, or is the
   Level-2 op bridge expected?
5. Copyright holder name for the MIT header.
6. Publish under which GitHub account/organisation, and whether to keep the
   repo private until v0.1.

## 11. References (prior art)

| Reference | What to take | License note |
|-----------|--------------|--------------|
| [xChart](https://www.b4x.com/android/forum/threads/b4x-xui-xchart-class-and-b4xlib.91830/) | Chart-type coverage, 1/2/2.5/5/10 ticks, `Snapshot` pipeline | MIT repo (author Klaus) |
| [xGraph](https://www.b4x.com/android/forum/threads/b4x-xui-xgraph-class-and-b4xlib.108764/) | Curve engine, `.bas` source, cursor/scale model | MIT repo |
| [xGantt](https://www.b4x.com/android/forum/threads/b4x-xgantt-chart.145355/) | Timeline geometry (post-1.0) | MIT repo |
| [3D Charts](https://www.b4x.com/android/forum/threads/b4x-xui-b4j-b4a-3d-charts-library.172332/) | Chart → printable artifact flow | No license stated; ideas only |
| ModernUI `MUChartKit` | Minimal pure-B4X canvas drawing | No license stated; ideas only |
| [SithasoMPACharts](https://www.b4x.com/android/forum/threads/172242/) | 127-example feature checklist | DonationWare; MPAndroidChart Apache-2.0 |
| [jCharts](https://www.b4x.com/b4j/help/jcharts.html) | Axis/label styling; `Snapshot` | JavaFX GPLv2+CE |
| [JFreeChart wrapper](https://b4x.com/android/forum/threads/beta-jfreechart-wrapper-starting-with-one-charttype.125908/) | `dataset → plot → renderer → Graphics2D` separation | JFreeChart LGPL 2.1 |
| [Chart.js in WebView](https://www.b4x.com/android/forum/threads/126878/) | HTML-report chart option | MIT |
| [Pygal via PyBridge](https://www.b4x.com/android/forum/threads/pybridge-pygal-nice-charting-library.165711/) | Headless SVG precedent | LGPL-3.0 |

Nothing in this table is copied into the core. Algorithms are reimplemented
or used as conceptual references; any borrowed MIT code is credited.

## 12. Repository layout

```text
Charta/
  README.md
  PLAN.md                 this document
  LICENSE                 MIT (owner to fill)
  .gitignore
  docs/
    decisions/            ADR 0001 (scope + scene v1), later ADRs
    architecture.md       extracted from §4 once code exists
    api.md                public API reference
  source/
    ChartaChart.bas       spec + scale + layout
    ChartaScale.bas
    ChartaTicks.bas
    ChartaNumberFormat.bas
    ChartaScene.bas
    ChartaOp.bas
    ChartaMetrics.bas     provider interface + stub
    ChartaPng.bas         facade selecting the platform backend
    ChartaSvg.bas
    ChartaRepot.bas       optional Level-1 bridge
    B4J/
      Charta.b4j          B4J project (build check)
      ChartaMetricsAwt.bas
      ChartaPngAwt.bas    inline Java / JavaObject
    B4A/
      Charta.b4a          B4A project (build check)
      ChartaPngCanvas.bas
  tests/
    B4J/                  unit + golden harness
    B4A/                  smoke
  fixtures/
    <name>/spec.json
    <name>/expected/scene.svg
  examples/
    b4j-desktop/
    b4j-server/
    b4a/
  tools/
    package-b4xlib.ps1
    run-fixtures.ps1
  dist/
    Charta.b4xlib         built artifact (git-ignored)
```

## 13. Definition of done for v1.0

- A host can describe a line/bar/stacked/pie chart with in-memory data and
  produce a PNG at a chosen DPI on B4J desktop, B4J server (headless), and
  B4A — or an SVG string from any of them.
- Identical input produces byte-identical SVG and identical scene geometry
  on every run and machine.
- A Repot template can reference the generated PNG and export to PDF and
  HTML unchanged.
- The B4J fixture gate passes; the B4A smoke check passes.
- `dist/Charta.b4xlib` installs and compiles with only the declared
  dependencies; no third-party jar and no LGPL code in the core.
