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

Status: **1.0.0 released.** The core compiles on B4J and B4A. The main suite
passes 140 checks, the Repot bridge 11, and the on-device B4A smoke suite 39
on emulator-5554. `tools/ci.ps1` runs every gate; `-RunEmulator` includes the
device run. `dist\Charta.b4xlib` is built by `tools/package-b4xlib.ps1`. B4J
desktop, B4J server and B4A are runtime-verified for their declared scope.
See [PLAN.md](PLAN.md), [docs/api.md](docs/api.md) and
[docs/compatibility.md](docs/compatibility.md).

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

' Text metrics default to platform measurement; tests set UseStub for goldens.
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
| [`examples/b4j-gallery`](examples/b4j-gallery) | All six chart types in one HTML gallery |
| [`examples/b4a`](examples/b4a) | An Activity displaying a chart |

See [examples/README.md](examples/README.md).

## Documentation

| Guide | Contents |
|-------|----------|
| [Getting started](docs/getting-started.md) | Install, first chart on B4J/B4A, outputs, Repot |
| [API reference](docs/api.md) | `ChartaChart`, scene, backends, metrics, diagnostics |
| [Compatibility](docs/compatibility.md) | Platform matrix, fidelity, dependencies, limits |
| [Developer guide](docs/dev-guide.md) | Architecture, adding chart types/backends, testing, B4X gotchas |
| [Testing](docs/testing.md) | Fixtures, goldens, bridge and B4A device gates |
| [Release notes 1.0.0](docs/release-notes-1.0.0.md) | What shipped |
| [Plan](PLAN.md) / [Changelog](CHANGELOG.md) | Roadmap and history |

## Related projects

- [Repot](https://github.com/pyhoon/Repot) — the reporting engine this library is built to serve.
- `RepotDesigner` — the designer application (separate project).

## License

MIT © 2026 Poon Yip Hoon (Aeric).
