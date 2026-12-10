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

Status: **M2 complete (basic charts).** The core compiles on B4J and B4A and
passes 106 unit checks (`tools/test.ps1`); `dist\Charta.b4xlib` is built by
`tools/package-b4xlib.ps1`. Implemented: line, bar, stacked bar, horizontal
bar, pie and donut, with axes, ticks, title and legend. No renderer yet: the
PNG/SVG backends are M3/M4. See [PLAN.md](PLAN.md) for architecture,
milestones and scope, and [docs/decisions](docs/decisions/README.md) for the
accepted identity (ADR 0001) and scene contract (ADR 0002). Nothing is
published yet.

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

Dim Scene As ChartaScene = Chart.Build
If Chart.Errors.HasErrors Then
    ' inspect Chart.Errors.Items
End If

' PNG backend arrives in M3; SVG in M4. The scene above is the contract.
File.WriteBytes(Dir, "chart.png", ChartaPng.Render(Scene, 144))
```

Then reference `chart.png` from a `.repot` template's `image` element, or use
the SVG output directly in an HTML report.

## Related projects

- [Repot](https://github.com/pyhoon/Repot) — the reporting engine this library is built to serve.
- `RepotDesigner` — the designer application (separate project).

## License

MIT © 2026 pyhoon.
