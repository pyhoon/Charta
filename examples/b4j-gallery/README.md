# Gallery demo (B4J)

Renders every 1.0 chart type, writes PNG and SVG files, and builds a
self-contained `gallery.html` with inline SVG.

```powershell
cd examples\b4j-gallery
& 'C:\Program Files\B4X\B4J\B4JBuilder.exe' -Task=Build
# Run from the B4J IDE, or use the Java from B4J's b4xV5.ini JavaBin.
java "-Djava.awt.headless=true" -jar Objects\ChartaGalleryDemo.jar
start Objects\gallery.html
```

No UI or JavaFX is required; this is the headless path. Output lands in
`Objects\`:

- `gallery.html`
- `monthly-trend.png` / `.svg`
- `quarterly-revenue.png` / `.svg`
- `cost-structure.png` / `.svg`
- `regional-sales.png` / `.svg`
- `market-share.png` / `.svg`
- `traffic-sources.png` / `.svg`
