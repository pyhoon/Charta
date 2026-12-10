# Charta

A headless-first, deterministic charting library for B4X (B4J and B4A).

Charta turns a chart specification and in-memory data into a versioned display
list ("scene") and renders it to **PNG** (at an explicit DPI) or **SVG**. It
runs on B4J desktop, headless on a B4J server, and on B4A, from one shared
source. It is designed to complement [Repot](../Repot) reports without being
part of the Repot engine.

- **Headless:** no Android view and no JavaFX window required (B4J uses AWT).
- **Deterministic:** no ambient clock, locale, or screen DPI; SVG output is
  golden-tested as text.
- **Vector-capable:** SVG for HTML and print fidelity; PNG for fixed-layout
  placement.
- **MIT core:** no LGPL or donationware dependency.

Status: **0.9.0 release candidate (M7 complete).** The core compiles on B4J
and B4A; the main suite passes 140 checks and the Repot bridge passes 11.
`tools/ci.ps1` runs every gate: main suite, bridge, B4J server/desktop
examples, B4A library, B4A example and packaging. `dist\Charta.b4xlib` is
built by `tools/package-b4xlib.ps1`. The B4A backend is compile-verified and
awaits the emulator smoke run. 1.0 is gated on that run and on flipping the
chart builder's metrics default to platform text. See [PLAN.md](PLAN.md),
[docs/api.md](docs/api.md) and [docs/compatibility.md](docs/compatibility.md).
Nothing is published yet.

The name is always qualified as **"Charta for B4X"**; the bare name is used by
several unrelated chart and PDF products outside the B4X ecosystem.

## Intended use

```vb
Dim Chart As ChartaChart
Chart.Initialize
Chart.ChartType = "bar"
Chart.Width = 480
Chart.Height = 240
Chart.Title = "Revenue by month"
Chart.ValueFormat = "#,##0"
Chart.SetCategories(Months)
Chart.AddSeries("Revenue", Revenue)

' Platform-accurate text; leave the default stub for reproducible tests.
Chart.Metrics.UseStub = False

Dim Scene As ChartaScene = Chart.Build
If Chart.Errors.HasErrors Then
    ' inspect Chart.Errors.Items
End If

' 144 DPI PNG bytes, or write straight to a folder.
File.WriteBytes(Dir, "chart.png", ChartaPng.Render(Scene, 144))
ChartaPng.RenderToFile(Scene, 144, Dir, "chart.png")

' Deterministic SVG, usable headless and in HTML reports.
Dim Svg As String = ChartaSvg.Render(Scene)
```

Then reference `chart.png` from a `.repot` template's `image` element, or use
the SVG output directly in an HTML report.

## Repot integration

Charta never depends on Repot. The Level-1 bridge only writes a PNG resource:

```vb
Dim Resource As String = ChartaRepot.RenderResource(Chart, 144, TemplateDir, "chart.png")
```

The template references it with a normal image element:

```json
{ "type": "image", "id": "chart", "bounds": [0, 32, 510, 200],
  "resource": "chart.png", "fit": "contain" }
```

Repot then owns layout, pagination, PDF/HTML export and printing. The chart
appears in PDF, HTML and B4A print output; Office exports (DOCX/XLSX) are built
from the data model, not page ops, so they do not include the image.

On B4A the template folder is usually read-only; render into a writable cache
folder and load the template with that folder as `BaseDir` (or copy the
template there first).

## Testing

`tools/test.ps1` builds the B4J harness and runs unit checks, PNG checks and
SVG golden fixtures. `-WriteGolden` regenerates
`fixtures/*/expected/scene.svg`. `tools/test-repot.ps1` runs the end-to-end
Repot bridge fixture (requires `Repot.b4xlib` and PDFBox in the additional
libraries folder). `tools/run-b4a-tests.ps1` runs the on-device B4A smoke
suite; `tools/ci.ps1 -RunEmulator` includes it. See
[docs/testing.md](docs/testing.md).

## Examples

| Example | Shows |
|---------|-------|
| [`examples/b4j-server`](examples/b4j-server) | Headless PNG and SVG generation |
| [`examples/b4j-desktop`](examples/b4j-desktop) | A JavaFX window displaying a chart |
| [`examples/b4a`](examples/b4a) | An Activity displaying a chart |

See [examples/README.md](examples/README.md).

## Related projects

- [Repot](https://github.com/pyhoon/Repot) — the reporting engine this library is built to serve.
- `RepotDesigner` — the designer application (separate project).

## License

MIT © 2026 pyhoon.
