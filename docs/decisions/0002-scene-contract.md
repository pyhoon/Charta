# ADR 0002 — Scene contract v1

- Status: accepted; frozen before layout code is written
- Date: 2026-12-10
- Supersedes: none

## Context

Every backend — PNG on B4J, PNG on B4A, SVG, and any future adapter — needs the
result of chart layout. Three shapes were possible:

1. **Backend callbacks during layout.** Each backend re-implements axes,
   ticks, legends and label placement. Cheap for one backend, divergent and
   untestable with several.
2. **Keep the chart spec and let each backend lay out.** Every backend gets the
   chart semantics and repeats the geometry. No golden can span formats.
3. **A flat, resolved display list (a scene).** Layout runs once; backends are
   dumb translators.

Repot already chose option 3 for pages (ADR 0008 / `render-document.md`) and it
works. Charts have the same requirements: build once, render to PNG and SVG,
compare goldens as text.

## Decision

Layout emits a versioned **scene**: a width and height in points plus an ordered
list of flat drawing operations. The scene is the only thing a backend reads.

```text
ChartaScene
  Version = 1
  Width, Height          points, full precision
  Ops[]                  paint order
  Plot                  optional named plot rectangle
  Anchors[]              named positions for future links/tooltips

ChartaOp
  Type                   move | line | polyline | rect | arc | text | image
  X, Y, X2, Y2, W, H
  Points()               flat x,y pairs for polyline
  StrokeColour           #rrggbb, empty = none
  FillColour             #rrggbb, empty = none
  StrokeWidth            points
  Dash                   empty or a documented dash name
  Text, FontFamily, FontSize, Bold, Italic, Align, Colour
```

Rules:

- **Units.** Geometry is in points (1/72 inch), `Double`. Raster DPI is an
  explicit backend argument; the scene never contains pixels or device units.
- **Rounding.** Every emitted coordinate and size is rounded half-up to
  **0.01 pt**. Layout decisions use unrounded values.
- **Resolved.** No chart spec, series, expression, scale or style reference
  remains in the scene. Text is final; the backend does not wrap, re-measure or
  re-scale.
- **Deterministic.** Same spec and data produce the same operations in the same
  order. No clock, locale, environment, network or ambient font lookup.
- **Versioned.** A schema version exists from day one. A breaking change is a
  new version plus regenerated goldens, not a quiet extension.
- **Flat.** One `ChartaOp` class with an `OpType` discriminator, for the same
  reason Repot uses `ReportDrawOp`: B4X has no stable interface mechanism at
  this boundary and a canonical writer can serialise it without reflection.

Field mapping for the less obvious operations:

- `polyline`: `Points` holds flat x,y pairs (`x0,y0,x1,y1,…`). `StrokeWidth`
  and `StrokeColour` draw the open path; `FillColour` fills it as a closed
  polygon.
- `arc`: `X` and `Y` are the centre; `W` is the radius; `X2` is the start
  angle in degrees clockwise from east; `Y2` is the sweep in degrees (positive
  clockwise). `FillColour` fills the sector, `StrokeColour` draws its outline.
- `image`: `X`, `Y`, `W`, `H` are the destination rectangle; `ResourcePath` is
  a normalised path; `Handle` is a process-local object and is never
  serialised.

## Text and metrics

Label placement needs text measurement, which is platform-specific. The scene
is therefore built with an **injected metrics provider**:

```vb
Sub Measure(Text As String, Family As String, SizePt As Double, Bold As Boolean, Italic As Boolean) As ChartaTextMetrics
Sub LineHeight(...) As Double
```

Production uses platform metrics (`ChartaMetricsAwt` on B4J, a Canvas-backed
implementation on B4A). Golden tests use `ChartaMetricsStub`, whose widths are
fixed and documented, so goldens do not depend on installed fonts. This mirrors
Repot's rule that layout asks the platform for numbers, never for appearance.

## Backends

| Backend | Platform | Mechanism | Headless |
|---------|----------|-----------|----------|
| `ChartaPngB4J` | B4J | Inline Java + AWT `BufferedImage`/`Graphics2D` | Yes |
| `ChartaPngB4A` | B4A | `B4XCanvas` / `BitmapCreator` | App process only |
| `ChartaSvg` | B4J / B4A | Pure B4X string builder | Yes |

AWT is chosen for B4J deliberately: Repot already measures text with AWT on
B4J, AWT rasterises headlessly, and it avoids a JavaFX dependency in the core.
SVG is the deterministic reference output; PNG is the placement artifact.

## Consequences

- Backends cannot invent geometry or typography. Intentional.
- Adding paths with curves, gradients, rich text or images with alpha requires
  a scene version bump and an ADR.
- The scene can be serialised to canonical JSON for diagnostics; it is not an
  interchange format and may change with the version.
- A serialised scene cannot be rendered where the original font is absent. Text
  fidelity is the caller's responsibility; SVG names the font but does not embed
  it in v1.
- Pixel-identical output across B4J and B4A is not promised. The contract is
  identical geometry and operation order; raster appearance is a documented
  tolerance.

## Alternatives considered

- **Backend callbacks during layout.** Rejected: one layout per backend and no
  cross-format goldens.
- **Spec-driven backends.** Rejected: axis and legend logic duplicated, with
  silent divergence.
- **SVG as the internal contract.** Rejected: couples PNG to text parsing and
  makes text metrics round-trip through markup.
- **Reuse Repot's `ReportRenderDocument`.** Rejected: creates a reverse
  dependency and forces chart ops into Repot's page model before Repot has a
  chart element.
