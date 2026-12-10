B4J=true
Group=Tests
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'On-device smoke tests for the B4A path. Proves that the Android Canvas
'renderer and the Paint metrics path actually run, not just compile.
'
'The host Activity logs "CHARTA_B4A PASS checks=N errors=0"; the runner
'tools/run-b4a-tests.ps1 captures it from logcat.
Sub Class_Globals
	Public Checks As Int
	Public Failures As List
End Sub

Public Sub Initialize
	Checks = 0
	Failures.Initialize
End Sub

Public Sub Run
	TestVersion
	TestUnits
	TestFormat
	TestTicks
	TestScale
	TestScene
	TestMetrics
	TestChart
	TestPng
	TestSvg
End Sub

Public Sub SummaryText As String
	Dim sb As StringBuilder
	sb.Initialize
	sb.Append("checks=").Append(Checks).Append(" failures=").Append(Failures.Size)
	For Each f As String In Failures
		sb.Append(CRLF).Append("  ").Append(f)
	Next
	Return sb.ToString
End Sub

'---------------------------------------------------------------- helpers

Private Sub Check (Condition As Boolean, Message As String)
	Checks = Checks + 1
	If Condition = False Then Failures.Add(Message)
End Sub

Private Sub Near (A As Double, B As Double, Tolerance As Double) As Boolean
	Return Abs(A - B) <= Tolerance
End Sub

Private Sub Cats3 As List
	Dim l As List
	l.Initialize
	l.Add("Jan")
	l.Add("Feb")
	l.Add("Mar")
	Return l
End Sub

Private Sub Numbers (A As Double, B As Double, C As Double) As List
	Dim l As List
	l.Initialize
	l.Add(A)
	l.Add(B)
	l.Add(C)
	Return l
End Sub

'---------------------------------------------------------------- tests

Private Sub TestVersion
	Check(ChartaVersion.LibraryVersion = "1.0.0", "library version is 0.9.0")
	Check(ChartaVersion.SceneVersion = 1, "scene version is 1")
End Sub

Private Sub TestUnits
	Check(Near(ChartaUnits.Millimetres(25.4), 72, 0.000001), "25.4mm = 72pt")
	Check(Near(ChartaUnits.RoundTo(1.234, 2), 1.23, 0.000001), "round 1.234")
	Check(ChartaUnits.PointsToPixels(100, 144) = 200, "100pt at 144dpi")
End Sub

Private Sub TestFormat
	Check(ChartaNumberFormat.Format(1234.5, "#,##0.00") = "1,234.50", "grouped format")
	Check(ChartaNumberFormat.Format(0.125, "0.0%") = "12.5%", "percent format")
End Sub

Private Sub TestTicks
	Dim ts As ChartaTickSet = ChartaTicks.ForLinear(0, 100, 5, "0")
	Check(ts.Count = 6, "linear tick count")
	Check(Near(ts.StepSize, 20, 0.000001), "linear step")
	Dim cats As List = Cats3
	Dim cat As ChartaTickSet = ChartaTicks.ForCategory(cats)
	Check(cat.Count = 3, "category tick count")
End Sub

Private Sub TestScale
	Dim s As ChartaScale
	s.Initialize
	s.SetLinear(0, 100)
	Check(Near(s.ValueToRatio(50), 0.5, 0.000001), "linear ratio")
	s.SetLog(1, 100)
	Check(Near(s.ValueToRatio(10), 0.5, 0.000001), "log ratio")
End Sub

Private Sub TestScene
	Dim sc As ChartaScene
	sc.Initialize
	sc.SetSize(200, 100)
	sc.AddRect(1.234, 2.346, 10.556, 20.444, "#000000", 1, "#ffffff", 0)
	Check(sc.Version = 1, "scene version")
	Check(sc.OpCount = 1, "one op")
	Dim op As ChartaOp = sc.Ops.Get(0)
	Check(Near(op.X, 1.23, 0.000001), "rect rounds x")
	Check(Near(op.Y, 2.35, 0.000001), "rect rounds y")
End Sub

Private Sub TestMetrics
	Dim m As ChartaMetrics
	m.Initialize
	Check(Near(m.LineHeight(10), 12, 0.000001), "nominal line height")
	m.UseStub = False
	Dim w As Double = m.MeasureLine("Sample", "Arial", 10, False, False)
	Check(w > 0, "platform measure returns a width")
	Check(m.PlatformAvailable, "Android Paint metrics are available")
End Sub

Private Sub TestChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 400
	c.Height = 240
	c.Title = "B4A chart"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "bar chart builds")
	Check(sc.OpCount > 10, "bar chart emits ops")
	Check(sc.Plot.Size = 4, "bar chart has a plot")

	Dim p As ChartaChart
	p.Initialize
	p.ChartType = "pie"
	p.SetCategories(Cats3)
	p.AddSeries("Share", Numbers(10, 20, 30))
	Dim psc As ChartaScene = p.Build
	Check(p.Errors.HasErrors = False, "pie chart builds")
	Check(CountOps(psc, "arc") = 3, "pie emits slices")
End Sub

Private Sub TestPng
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 400
	c.Height = 240
	c.Title = "B4A PNG"
	c.Metrics.UseStub = False
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "png chart builds")
	Check(c.Metrics.PlatformAvailable, "chart used Android metrics")

	Dim p72() As Byte = ChartaPng.Render(sc, 72)
	Check(p72.Length > 100, "png 72 bytes")
	Check(IsPng(p72), "png signature")
	Check(PngInt(p72, 16) = 400, "png 72 width")
	Check(PngInt(p72, 20) = 240, "png 72 height")

	Dim p144() As Byte = ChartaPng.Render(sc, 144)
	Check(PngInt(p144, 16) = 800, "png 144 width")
	Check(PngInt(p144, 20) = 480, "png 144 height")

	Dim ok As Boolean = ChartaPng.RenderToFile(sc, 144, File.DirInternal, "charta-b4a-chart.png")
	Check(ok, "png file written")
	If File.Exists(File.DirInternal, "charta-b4a-chart.png") Then
		Check(File.Size(File.DirInternal, "charta-b4a-chart.png") > 100, "png file has content")
		File.Delete(File.DirInternal, "charta-b4a-chart.png")
	Else
		Failures.Add("png file missing")
	End If
End Sub

Private Sub TestSvg
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 320
	c.Height = 200
	c.Title = "A & B"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(1, 2, 3))
	Dim sc As ChartaScene = c.Build
	Dim svg As String = ChartaSvg.Render(sc)
	Check(svg.StartsWith("<?xml"), "svg header")
	Check(svg.IndexOf("<svg ") >= 0, "svg root")
	Check(svg.IndexOf("A &amp; B") >= 0, "svg escapes")
	Check(svg.IndexOf(Chr(13)) = -1, "svg LF only")
	Check(svg = ChartaSvg.Render(sc), "svg deterministic")
End Sub

Private Sub CountOps (sc As ChartaScene, OpType As String) As Int
	Dim n As Int = 0
	For Each op As ChartaOp In sc.Ops
		If op.OpType = OpType Then n = n + 1
	Next
	Return n
End Sub

Private Sub IsPng (b() As Byte) As Boolean
	If b.Length < 24 Then Return False
	Dim sig() As Int = Array As Int(137, 80, 78, 71, 13, 10, 26, 10)
	Dim i As Int
	For i = 0 To 7
		If ByteVal(b(i)) <> sig(i) Then Return False
	Next
	Return True
End Sub

Private Sub PngInt (b() As Byte, Offset As Int) As Long
	Dim v As Long = 0
	Dim i As Int
	For i = 0 To 3
		v = v * 256 + ByteVal(b(Offset + i))
	Next
	Return v
End Sub

Private Sub ByteVal (b As Byte) As Int
	Dim v As Int = b
	If v < 0 Then v = v + 256
	Return v
End Sub
