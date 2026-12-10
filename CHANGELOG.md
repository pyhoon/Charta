# Changelog

All notable changes to Charta are recorded here. The format follows
Keep a Changelog; versions follow Semantic Versioning once 1.0 is reached.

## 0.1.0 — unreleased

### Added

- Deterministic core: points/units conversion, half-up rounding, locale-free
  number formatting with grouping and percent, explicit DPI pixel sizing.
- Versioned scene contract (v1) with flat operations: move, line, polyline,
  rect, arc, text, image; 0.01 pt emission rounding; optional plot rectangle.
- Scales: linear, logarithmic and category, with reverse support.
- Tick selection on the 1 / 2 / 2.5 / 5 / 10 grid, plus logarithmic decades
  and category labels.
- Stub metrics provider with documented advances and injected line metrics,
  so goldens do not depend on installed fonts.
- Chart builder (`ChartaChart`): line, grouped bar, stacked bar, horizontal
  bar, pie and donut; automatic value scales, 1/2/2.5/5/10 ticks, category
  labels with overlap thinning, title/subtitle, legend, palette and explicit
  value formats.
- Chart validation diagnostics: unknown type, zero size, missing series,
  category/value length mismatch, negative or zero pie data.
- PNG backend (`ChartaPng`): explicit DPI, B4J Java2D (headless AWT) and B4A
  Android Canvas. B4J renders PNG bytes and files; B4A renders through a
  mutable bitmap and a temp file. PNG signature and pixel dimensions are
  asserted at 72/144/300 DPI.
- Platform text measurement: AWT on B4J, Android Paint on B4A, falling back
  to the deterministic stub when unavailable.
- Structured diagnostics collection (errors, warnings, stable codes).
- B4J and B4A library projects; `dist\Charta.b4xlib` packaging; 117-check
  unit-test harness (`tools/test.ps1`).

### Notes

- No renderer yet: the PNG and SVG backends arrive in M3/M4.
- Scenes are internal; the JSON scene writer is not part of v0.1.
