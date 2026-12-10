# Examples

All examples include the Charta source modules by relative path, so they build
from a checkout without installing the library. In a normal application,
install `dist\Charta.b4xlib` into the additional libraries folder and add
`Charta` to the project instead.

| Example | Shows |
|---------|-------|
| [`b4j-server`](b4j-server/README.md) | Headless generation of `chart.png` and `chart.svg`; no UI, no JavaFX |
| [`b4j-desktop`](b4j-desktop/README.md) | A JavaFX window displaying a generated chart |
| [`b4j-gallery`](b4j-gallery/README.md) | All six chart types rendered into PNG, SVG and one `gallery.html` |
| [`b4a`](b4a/README.md) | An Activity displaying a generated chart from `File.DirInternal` |

Build gates (also run by `tools\ci.ps1`):

```powershell
# B4J (from each example folder)
& 'C:\Program Files\B4X\B4J\B4JBuilder.exe' -Task=Build

# B4A
& 'C:\Program Files\B4X\B4A\B4ABuilder.exe' -task=Build -obfuscate=False
```

The B4J examples write their output into `File.DirApp` (the `Objects` folder).
