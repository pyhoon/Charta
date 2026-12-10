# Charta 1.0.0

Released 2026-12-10.

Charta is a headless-first charting library for B4X. It turns in-memory data
into a deterministic scene and renders it to PNG at an explicit DPI or to SVG.
It runs on B4J desktop, headless on a B4J server, and on B4A, from one shared
source, and it complements Repot reports without depending on Repot.

## Highlights

- **Six chart types:** line, grouped bar, stacked bar, horizontal bar, pie,
  donut.
- **Deterministic scene:** versioned flat display list in points, 0.01 pt
  emission rounding, no clock/locale/ambient DPI.
- **PNG:** B4J AWT Java2D (headless) and B4A Android Canvas, explicit DPI.
- **SVG:** pure B4X, LF-only and diff-friendly; ideal for HTML and goldens.
- **Repot bridge:** render a chart PNG into a template resource folder and
  reference it from an `image` element. Repot keeps layout and export.
- **Platform text metrics:** AWT on B4J, Android `Paint` on B4A, with a
  deterministic stub for tests and goldens.
- **MIT**, no LGPL or donationware in the core; core manifest depends on
  `JavaObject` only.
- **Examples:** a headless server example, a desktop window, an all-chart
  gallery (`examples/b4j-gallery`) and a B4A Activity.
- **Verification:** 140 main checks, 11 Repot bridge checks and 39 on-device
  B4A checks.

## Install

Copy `Charta.b4xlib` to `C:\B4X\Additional\B4X\` and add **Charta** to the
project's libraries. Dependencies: `JavaObject`. No PDFBox, no JavaFX.

## Quick start

```vb
Dim c As ChartaChart
c.Initialize
c.ChartType = "bar"
c.Width = 480
c.Height = 240
c.Title = "Revenue"
c.SetCategories(Months)
c.AddSeries("Revenue", Values)

Dim sc As ChartaScene = c.Build
If c.Errors.HasErrors Then Return
ChartaPng.RenderToFile(sc, 144, File.DirApp, "chart.png")
```

See `docs/getting-started.md` for B4J, B4A and Repot examples.

## Known limitations

- B4A visual density can differ from desktop at the same DPI; geometry and
  operation order are identical.
- SVG names fonts but does not embed them.
- PNG rendering is single-scene-at-a-time per process.
- Charts are not included in DOCX/ODT/XLSX/ODS exports.
- Area, scatter, bubble, candle, waterfall, radar, Gantt and a time scale are
  post-1.0.

## Links

- [Getting started](../docs/getting-started.md)
- [API](../docs/api.md)
- [Compatibility](../docs/compatibility.md)
- [Developer guide](../docs/dev-guide.md)
- [Testing](../docs/testing.md)
- [Changelog](../CHANGELOG.md)
