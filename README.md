# Charta
Version: 1.0.0

[![B4X](https://img.shields.io/badge/B4X-B4J%20%7C%20B4A-2563EB?style=flat-square)](https://www.b4x.com/)
[![Output](https://img.shields.io/badge/output-PNG%20%7C%20SVG-22B8EA?style=flat-square)](docs/api.md)
[![Headless](https://img.shields.io/badge/headless-B4J%20server-2EA44F?style=flat-square)](docs/compatibility.md)
[![License](https://img.shields.io/badge/license-MIT-2EA44F?style=flat-square)](https://github.com/pyhoon/Charta/blob/main/LICENSE)
[![Version](https://img.shields.io/badge/version-1.0.0-blue?style=flat-square)](CHANGELOG.md)
[![Docs](https://img.shields.io/badge/docs-online-0E8FC0?style=flat-square)](https://pyhoon.github.io/Charta/)

📚 **[Full documentation](https://pyhoon.github.io/Charta/)** · [Getting started](https://pyhoon.github.io/Charta/#/docs/getting-started) · [API reference](https://pyhoon.github.io/Charta/#/docs/api) · [Compatibility](https://pyhoon.github.io/Charta/#/docs/compatibility) · [Developer guide](https://pyhoon.github.io/Charta/#/docs/dev-guide)

<img src="logo.svg" width="420" alt="Charta logo" />

A headless-first, deterministic charting library for B4X (B4J and B4A).

Charta turns a chart specification and in-memory data into a versioned display
list ("scene") and renders it to **PNG** (at an explicit DPI) or **SVG**. It
runs on B4J desktop, headless on a B4J server, and on B4A, from one shared
source. It is designed to complement [Repot](https://github.com/pyhoon/Repot)
reports without being part of the Repot engine.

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
| [`examples/b4j-server`](examples/b4j-server/README.md) | Headless PNG and SVG generation |
| [`examples/b4j-desktop`](examples/b4j-desktop/README.md) | A JavaFX window displaying a chart |
| [`examples/b4j-gallery`](examples/b4j-gallery/README.md) | All six chart types in one HTML gallery |
| [`examples/b4a`](examples/b4a/README.md) | An Activity displaying a chart |

See [examples/README.md](examples/README.md).

## Documentation

| Guide | Contents |
|-------|----------|
| [Documentation site](https://pyhoon.github.io/Charta/) | Searchable Docsify site |
| [Getting started](docs/getting-started.md) | Install, first chart on B4J/B4A, outputs, Repot |
| [Chart gallery](docs/gallery.md) | Every chart type with SVG previews |
| [API reference](docs/api.md) | `ChartaChart`, scene, backends, metrics, diagnostics |
| [Compatibility](docs/compatibility.md) | Platform matrix, fidelity, dependencies, limits |
| [Developer guide](docs/dev-guide.md) | Architecture, adding chart types/backends, testing, B4X gotchas |
| [Testing](docs/testing.md) | Fixtures, goldens, bridge and B4A device gates |
| [Release notes 1.0.0](docs/release-notes-1.0.0.md) | What shipped |
| [Plan](PLAN.md) / [Changelog](CHANGELOG.md) | Roadmap and history |

The Docsify site is built from `site/` plus these Markdown files and deployed
by `.github/workflows/pages.yml`. To preview it locally:

```powershell
.\tools\build-docs.ps1
python -m http.server 8080 --directory _site
# or: npx serve _site
```

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before
opening an issue or pull request. Scene changes need an ADR, regenerated
goldens and a green `tools\ci.ps1 -RunEmulator` where a device is available.

## Support

- Read the [documentation](https://pyhoon.github.io/Charta/).
- Report bugs in [GitHub Issues](https://github.com/pyhoon/Charta/issues).
- Ask usage questions in an issue if the docs do not cover them.
- Star the repository if you find it useful.

## Sponsor

If Charta saves you time, you can support ongoing development:

[![PayPal](https://img.shields.io/badge/PayPal-donate-00457C?style=flat-square&logo=paypal&logoColor=white)](https://www.paypal.com/paypalme/aeric80)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-support-FF5E5B?style=flat-square&logo=kofi&logoColor=white)](https://ko-fi.com/aeric80)

## Related projects

- [Repot](https://github.com/pyhoon/Repot) — the reporting engine this library is built to serve.
- `RepotDesigner` — the designer application (separate project).

## License

MIT — see [LICENSE](https://github.com/pyhoon/Charta/blob/main/LICENSE). © 2026 Poon Yip Hoon (Aeric).
