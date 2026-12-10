# B4J server example

Headless generation of a chart PNG and SVG. No UI and no JavaFX.

```powershell
cd examples\b4j-server
& 'C:\Program Files\B4X\B4J\B4JBuilder.exe' -Task=Build
# Run the jar with the Java configured in B4J (b4xV5.ini JavaBin),
# or run it from the B4J IDE.
```

Output lands in `Objects\`:

- `chart.png` at 144 DPI
- `chart.svg`

This is the same path a B4J server job would use for scheduled reports.
