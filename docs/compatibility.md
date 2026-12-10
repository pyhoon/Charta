# Platform and format compatibility

Status: **0.9.0 release candidate.** B4J desktop/server are verified by the
CI suite; B4A is compile-verified and awaits the emulator smoke run.

## Platform matrix

| Capability | B4J desktop | B4J server (headless) | B4A |
|------------|-------------|-----------------------|-----|
| Chart model and layout | Yes | Yes | Yes |
| PNG export | AWT Java2D | AWT Java2D | Android Canvas |
| SVG export | Yes (pure B4X) | Yes (pure B4X) | Yes (pure B4X) |
| Platform text metrics | AWT | AWT | Android `Paint` |
| Repot bridge | Yes | Yes | Yes, into a writable folder |
| UI example | `examples/b4j-desktop` | n/a | `examples/b4a` |
| CI build | Yes | Yes | Yes |
| Runtime verification | CI build | CI build | Pending; runner provided (`tools\run-b4a-tests.ps1`) |

No JavaFX, DOM or server request types are used in the core. The B4J PNG
backend deliberately uses AWT so it works with `-Djava.awt.headless=true`.

## Format behaviour

### PNG

- Explicit DPI; pixel size is `round(points / 72 * dpi)`.
- B4J: `BufferedImage` plus `Graphics2D`, scaled by `Dpi/72`; fonts render
  with the JVM's AWT fonts.
- B4A: `Bitmap.InitializeMutable` plus `Canvas.Initialize2`; text size is
  divided by the device density because Canvas applies density scaling itself.
  This adjustment is provisional until the emulator smoke run.
- B4A writes through a temporary file in `File.DirInternal`.

### SVG

- Pure B4X, deterministic text output; LF only, fixed precision, escaped.
- Fonts are named, not embedded. A viewer without the requested family will
  substitute; this is a viewer behaviour, not a backend one.
- SVG is the reference output for goldens.

### Repot bridge

- Level 1 only: a generated PNG resource referenced by a `.repot` image
  element. Repot owns layout, pagination, PDF/HTML export and printing.
- Charts do **not** appear in DOCX/ODT/XLSX/ODS exports, because those
  exporters are built from the report data model rather than page operations.
- Office embedding would require a Repot core change, not a Charta change.

## Dependencies

| Platform | Libraries |
|----------|-----------|
| B4J | `jcore`, `json`, `javaobject`; AWT is in the JDK, no extra jar |
| B4A | `core`, `json`, `javaobject`; Canvas and Bitmap are core |

The Repot bridge test additionally needs `Repot.b4xlib` and
`pdfbox-app-3.0.8.jar` in the additional libraries folder. Neither is a
dependency of `Charta.b4xlib`.

## Fidelity tolerances

- Geometry and operation order are identical across platforms; raster pixels
  are not.
- B4J and B4A font metrics differ, so label positions can differ by a small
  amount at the same DPI.
- Goldens use the deterministic stub metrics and therefore do not depend on
  installed fonts. Application output should set
  `Chart.Metrics.UseStub = False`.
- Anti-aliasing, font hinting and text shaping are platform behaviours.

## Determinism

The engine reads no clock, locale, environment, network or implicit DPI.
Outputs vary only with declared inputs: data, chart configuration, metrics
provider and DPI.

## Known limitations in 0.9

- B4A has not been run on an emulator/device in this repository yet. The
  smoke app and runner are ready (`tests\B4A`, `tools\run-b4a-tests.ps1`) and
  assert Canvas PNG dimensions plus Paint metrics once a device is attached.
- AWT/Paint text metrics are opt-in; the chart builder still defaults to the
  stub for reproducible tests.
- SVG does not embed fonts.
- PNG rendering is single-scene-at-a-time per process.
- No interactive charts, animations, gradients, 3D, candles, waterfall,
  radar, bubble or Gantt in this release.
