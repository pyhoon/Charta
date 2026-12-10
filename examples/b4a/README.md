# B4A example

Builds a pie chart, writes it to `File.DirInternal`, and displays it in an
`ImageView`.

```powershell
cd examples\b4a
& 'C:\Program Files\B4X\B4A\B4ABuilder.exe' -task=Build -obfuscate=False
adb install -r Objects\ChartaExample.apk
adb shell am start -n b4a.example/.main
```

This exercises the Android Canvas PNG backend and Android `Paint` metrics.
