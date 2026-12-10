# Getting started

## Install

1. Copy `dist\Charta.b4xlib` into `C:\B4X\Additional\B4X\` (or the per-IDE
   additional libraries folder).
2. Add **Charta** to the project's libraries.
3. Dependencies: `JavaObject` (declared in the manifest). B4A also uses core
   `Canvas`/`Bitmap`. Charta needs no PDFBox and no JavaFX.

## First chart (B4J)

```vb
Sub AppStart (Args() As String)
    Dim c As ChartaChart
    c.Initialize
    c.ChartType = "bar"
    c.Width = 480
    c.Height = 240
    c.Title = "Revenue by quarter"
    c.ValueFormat = "#,##0"

    Dim cats As List
    cats.Initialize
    cats.Add("Q1")
    cats.Add("Q2")
    cats.Add("Q3")
    cats.Add("Q4")

    Dim vals As List
    vals.Initialize
    vals.Add(1200)
    vals.Add(1450)
    vals.Add(1600)
    vals.Add(1800)

    c.SetCategories(cats)
    c.AddSeries("Revenue", vals)

    Dim sc As ChartaScene = c.Build
    If c.Errors.HasErrors Then
        For Each d As ChartaDiagnostic In c.Errors.Items
            Log(d.Code & ": " & d.Message)
        Next
        Return
    End If

    ChartaPng.RenderToFile(sc, 144, File.DirApp, "chart.png")
    File.WriteString(File.DirApp, "chart.svg", ChartaSvg.Render(sc))
End Sub
```

`Build` fails as a whole: check `Errors` before rendering. `RenderToFile`
returns a Boolean; `Render` returns PNG bytes.

## First chart (B4A)

```vb
Dim c As ChartaChart
c.Initialize
c.ChartType = "pie"
c.Width = 380
c.Height = 260
c.SetCategories(Months)
c.AddSeries("Share", Shares)

Dim sc As ChartaScene = c.Build
ChartaPng.RenderToFile(sc, 144, File.DirInternal, "chart.png")
ImageView1.Bitmap = LoadBitmap(File.DirInternal, "chart.png")
```

Use a writable folder (`File.DirInternal` or `xui.DefaultFolder`). The template
folder for a Repot report is often read-only; see the bridge note below.

## Chart types and options

`ChartType`: `line`, `bar`, `stackedbar`, `hbar`, `pie`, `donut`.

Common options: `Title`, `Subtitle`, `ValueFormat`, `Palette`,
`ShowLegend`, `ShowGrid`, `AutoScale`, `MinValue`, `MaxValue`, `Margin`, text
sizes and colours. See [api.md](api.md).

## Output

- **PNG**: explicit DPI; pixel size is `round(points / 72 * dpi)`.
- **SVG**: deterministic text, pure B4X, ideal for HTML reports and goldens.
- **Repot bridge**: render a PNG into the template's resource folder, then
  reference it from an `image` element. See [api.md](api.md#chartarepot) and
  [compatibility.md](compatibility.md).

## Text metrics

Applications use platform text metrics by default (AWT on B4J, Android
`Paint` on B4A). Tests and goldens set `Chart.Metrics.UseStub = True` so fonts
on the machine cannot change output.

## Troubleshooting

| Symptom | Check |
|---------|-------|
| `E-CHART-001` | `ChartType` spelling; supported types are listed above |
| `E-CHART-004` | Every series must have one value per category |
| `E-CHART-005/006` | Pie values must be non-negative and sum above zero |
| Blank PNG on B4A | Use a writable folder, not `File.DirAssets` |
| SVG text looks different | The SVG names fonts but does not embed them |
| Repot says the image is missing | Render the chart before `LoadTemplate` |

## Next

- [Chart gallery](gallery.md)
- [API reference](api.md)
- [Platform and format compatibility](compatibility.md)
- [Developer guide](dev-guide.md)
- [Examples](../examples/README.md)
