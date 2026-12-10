B4J=true
Group=Tests
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'M1 unit tests for the deterministic core: units, number formats, ticks,
'scales, the scene contract, the stub metrics provider and diagnostics.
'
'No file access and no rendering happen here. The harness in ChartaTests.b4j
'writes a summary line that tools/test.ps1 greps for errors=0.
Sub Class_Globals
	Public Checks As Int
	Public Failures As List
End Sub

Public Sub Initialize
	Checks = 0
	Failures.Initialize
End Sub

Public Sub Run (FixturesDir As String, WriteGolden As Boolean)
	TestVersion
	TestUnits
	TestFormat
	TestTicks
	TestScale
	TestScene
	TestMetrics
	TestDiagnostics
	TestBarChart
	TestLineChart
	TestStackedChart
	TestHBarChart
	TestPieChart
	TestChartValidation
	TestChartDeterminism
	TestPngRender
	TestSvgRender
	RunFixtures(FixturesDir, WriteGolden)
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

Private Sub ContainsDouble (L As List, V As Double) As Boolean
	For Each x As Double In L
		If Abs(x - V) < 0.000001 Then Return True
	Next
	Return False
End Sub

'---------------------------------------------------------------- tests

Private Sub TestVersion
	Check(ChartaVersion.LibraryVersion = "1.0.0", "library version is 0.9.0")
	Check(ChartaVersion.SceneVersion = 1, "scene version is 1")
End Sub

Private Sub TestUnits
	Check(Near(ChartaUnits.Inches(1), 72, 0.000001), "1in = 72pt")
	Check(Near(ChartaUnits.Millimetres(25.4), 72, 0.000001), "25.4mm = 72pt")
	Check(Near(ChartaUnits.Centimetres(2.54), 72, 0.000001), "2.54cm = 72pt")
	Check(Near(ChartaUnits.Pixels(96, 96), 72, 0.000001), "96px at 96dpi = 72pt")
	Check(Near(ChartaUnits.RoundTo(1.234, 2), 1.23, 0.000001), "round 1.234 to 2dp")
	Check(Near(ChartaUnits.RoundTo(-1.236, 2), -1.24, 0.000001), "round -1.236 to 2dp")
	Check(ChartaUnits.PointsToPixels(100, 144) = 200, "100pt at 144dpi = 200px")
	ChartaUnits.Pixels(1, 0)
	Check(ChartaUnits.LastUnitError.Length > 0, "pixels require explicit dpi")
End Sub

Private Sub TestFormat
	Check(ChartaUnits.FormatNumber(1234.5, 2) = "1234.50", "invariant 2dp")
	Check(ChartaUnits.AddGrouping("1234567.89") = "1,234,567.89", "grouping")
	Check(ChartaNumberFormat.Format(1234.5, "#,##0.00") = "1,234.50", "grouped 2dp")
	Check(ChartaNumberFormat.Format(1234567.891, "#,##0.00") = "1,234,567.89", "large grouped")
	Check(ChartaNumberFormat.Format(0.125, "0.0%") = "12.5%", "percent")
	Check(ChartaNumberFormat.Format(0.5, "0%") = "50%", "percent no decimals")
	Check(ChartaNumberFormat.Format(12.5, "$#,##0.00") = "$12.50", "currency prefix")
	Check(ChartaNumberFormat.Format(-12.5, "$#,##0.00") = "-$12.50", "negative currency")
	Check(ChartaNumberFormat.Format(12.5, "0.00;(0.00)") = "12.50", "positive section")
	Check(ChartaNumberFormat.Format(-12.5, "0.00;(0.00)") = "(12.50)", "negative section")
	Check(ChartaNumberFormat.Format(2.5, "") = "2.5", "default trims hash zeros")
	Check(ChartaNumberFormat.Format(2, "0.00") = "2.00", "required zeros stay")
	Check(ChartaNumberFormat.Format(0, "0") = "0", "zero")
End Sub

Private Sub TestTicks
	Dim ts As ChartaTickSet = ChartaTicks.ForLinear(0, 100, 5, "0")
	Check(ts.Count = 6, "linear tick count")
	Check(Near(ts.StepSize, 20, 0.000001), "linear step 20")
	Check(Near(ts.Values.Get(0), 0, 0.000001), "linear first tick")
	Check(Near(ts.Values.Get(ts.Count - 1), 100, 0.000001), "linear last tick")
	Check(ts.Labels.Get(1) = "20", "linear label")

	Dim lg As ChartaTickSet = ChartaTicks.ForLog(1, 1000, "0")
	Check(lg.Count >= 4, "log tick count")
	Check(ContainsDouble(lg.Values, 10), "log contains 10")
	Check(Near(lg.Values.Get(lg.Count - 1), 1000, 0.000001), "log last tick")

	Dim cats As List
	cats.Initialize
	cats.Add("A")
	cats.Add("B")
	cats.Add("C")
	Dim cat As ChartaTickSet = ChartaTicks.ForCategory(cats)
	Check(cat.Count = 3, "category tick count")
	Check(cat.Labels.Get(2) = "C", "category label")

	Check(Near(ChartaTicks.NiceStep(0.9), 1, 0.000001), "nice 0.9")
	Check(Near(ChartaTicks.NiceStep(23), 25, 0.000001), "nice 23")
	Check(Near(ChartaTicks.NiceStep(2.4), 2.5, 0.000001), "nice 2.4")
End Sub

Private Sub TestScale
	Dim s As ChartaScale
	s.Initialize
	s.SetLinear(0, 100)
	Check(Near(s.ValueToRatio(50), 0.5, 0.000001), "linear ratio")
	Check(Near(s.RatioToValue(0.25), 25, 0.000001), "linear inverse")
	Check(Near(s.ValueToRatio(0), 0, 0.000001), "linear start")
	Check(Near(s.ValueToRatio(100), 1, 0.000001), "linear end")

	s.SetLog(1, 100)
	Check(Near(s.ValueToRatio(10), 0.5, 0.000001), "log ratio")
	Check(Near(s.RatioToValue(0.5), 10, 0.000001), "log inverse")

	Dim cats As List
	cats.Initialize
	cats.Add("A")
	cats.Add("B")
	cats.Add("C")
	s.SetCategory(cats)
	Check(Near(s.CategoryBandRatio(0), 1.0 / 6.0, 0.000001), "band 0")
	Check(Near(s.CategoryBandRatio(2), 5.0 / 6.0, 0.000001), "band 2")
	Check(Near(s.ValueToRatio(1), 0.5, 0.000001), "category point ratio")

	s.Reverse = True
	Check(Near(s.ValueToRatio(1), 0.5, 0.000001), "reverse keeps centre")
	s.Reverse = False
End Sub

Private Sub TestScene
	Dim sc As ChartaScene
	sc.Initialize
	Check(sc.Version = 1, "scene version")
	Check(sc.OpCount = 0, "empty scene")

	sc.SetSize(200, 100)
	sc.AddRect(1.234, 2.346, 10.556, 20.444, "#000000", 1, "#ffffff", 0)
	Check(sc.OpCount = 1, "one op")
	Dim op As ChartaOp = sc.Ops.Get(0)
	Check(op.OpType = "rect", "op type rect")
	Check(Near(op.X, 1.23, 0.000001), "rect x rounds")
	Check(Near(op.Y, 2.35, 0.000001), "rect y rounds")
	Check(Near(op.Width, 10.56, 0.000001), "rect width rounds")
	Check(Near(op.Height, 20.44, 0.000001), "rect height rounds")
	Check(op.FillColour = "#ffffff", "fill kept")

	sc.AddLine(0, 0, 100, 50, "#ff0000", 1, "")
	Check(sc.OpCount = 2, "line added")
	Dim ln As ChartaOp = sc.Ops.Get(1)
	Check(Near(ln.X2, 100, 0.000001), "line end x")

	Dim pts As List
	pts.Initialize
	pts.Add(1.234)
	pts.Add(2.346)
	pts.Add(10.555)
	pts.Add(20.444)
	sc.AddPolyline(pts, "#000000", 1, "", "")
	Check(sc.OpCount = 3, "polyline added")
	Dim pl As ChartaOp = sc.Ops.Get(2)
	Check(pl.Points.Size = 4, "polyline points")
	Check(Near(pl.Points.Get(0), 1.23, 0.000001), "polyline rounds")

	sc.SetPlot(1, 2, 3, 4)
	Check(sc.Plot.Size = 4, "plot rect")

	sc.AddText(0, 0, 10, 12, 9, "x", "Arial", 10, False, False, "left", "#000000")
	Check(sc.OpCount = 4, "text added")
	Dim tx As ChartaOp = sc.Ops.Get(3)
	Check(tx.OpType = "text", "text type")
	Check(tx.Align = "left", "text align default")
End Sub

Private Sub TestMetrics
	Dim m As ChartaMetrics
	m.Initialize
	Check(Near(m.LineHeight(10), 12, 0.000001), "line height 10pt")
	Check(Near(m.LineHeight(7.5), 9, 0.000001), "line height 7.5pt")

	Dim tm As ChartaTextMetrics = m.MeasureBlock("hello world", "Arial", 10, False, False, 1000)
	Check(tm.Lines.Size = 1, "single line")
	Check(Near(tm.Height, 12, 0.000001), "block height")
	Check(tm.Width > 0, "block width positive")
	Check(tm.FontKey = "Arial|10.00|r", "font key")

	Dim narrow As ChartaTextMetrics = m.MeasureBlock("hello world", "Arial", 10, False, False, 20)
	Check(narrow.Lines.Size > 1, "wraps narrow")

	Dim a As ChartaTextMetrics = m.MeasureBlock("abc", "Arial", 10, False, False, 1000)
	Dim b As ChartaTextMetrics = m.MeasureBlock("abc", "Arial", 10, False, False, 1000)
	Check(Near(a.Width, b.Width, 0.000001), "stub deterministic")

	Dim multi As ChartaTextMetrics = m.MeasureBlock("a" & Chr(10) & "b", "Arial", 10, False, False, 1000)
	Check(multi.Lines.Size = 2, "explicit newline")

	Dim empty As ChartaTextMetrics = m.MeasureBlock("", "Arial", 10, False, False, 1000)
	Check(empty.Lines.Size = 1, "empty block keeps one line")
End Sub

Private Sub TestDiagnostics
	Dim d As ChartaDiagnostics
	d.Initialize
	Check(d.HasErrors = False, "no errors initially")
	d.AddError("E-001", "bad", "/chart")
	Check(d.HasErrors = True, "error recorded")
	Check(d.ErrorCount = 1, "error count")
	d.AddWarning("W-001", "watch", "")
	Check(d.WarningCount = 1, "warning count")
	Check(d.Items.Size = 2, "item count")
	Check(d.ToLines.Size = 2, "to lines")
End Sub

Private Sub TestBarChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 400
	c.Height = 240
	c.Title = "Revenue"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "bar builds")
	Check(sc.OpCount > 15, "bar ops")
	Check(CountOps(sc, "rect") >= 6, "bar rects")
	Check(CountOps(sc, "text") > 0, "bar text")
	Check(sc.Plot.Size = 4, "bar plot")
End Sub

Private Sub TestLineChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "line"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 15))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "line builds")
	Check(CountOps(sc, "polyline") = 2, "line polylines")
	Check(CountOps(sc, "arc") = 6, "line markers")
End Sub

Private Sub TestStackedChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "stackedbar"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "stacked builds")
	Check(CountOps(sc, "rect") >= 6, "stacked rects")
End Sub

Private Sub TestHBarChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "hbar"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "hbar builds")
	Check(CountOps(sc, "rect") >= 6, "hbar rects")
End Sub

Private Sub TestPieChart
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "pie"
	c.SetCategories(Cats3)
	c.AddSeries("Share", Numbers(10, 20, 30))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "pie builds")
	Check(CountOps(sc, "arc") = 3, "pie slices")

	Dim c2 As ChartaChart
	c2.Initialize
	c2.ChartType = "donut"
	c2.SetCategories(Cats3)
	c2.AddSeries("Share", Numbers(10, 20, 30))
	Dim sc2 As ChartaScene = c2.Build
	Check(c2.Errors.HasErrors = False, "donut builds")
	Check(CountOps(sc2, "arc") = 4, "donut slices plus hole")
End Sub

Private Sub TestChartValidation
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "nope"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(1, 2, 3))
	c.Build
	Check(c.Errors.HasErrors, "unknown type rejected")

	Dim c2 As ChartaChart
	c2.Initialize
	c2.SetCategories(Cats3)
	c2.AddSeries("A", Numbers2(1, 2))
	c2.Build
	Check(c2.Errors.HasErrors, "length mismatch rejected")

	Dim c3 As ChartaChart
	c3.Initialize
	c3.ChartType = "pie"
	c3.SetCategories(Cats3)
	c3.AddSeries("A", Numbers(-1, 2, 3))
	c3.Build
	Check(c3.Errors.HasErrors, "negative pie rejected")

	Dim c4 As ChartaChart
	c4.Initialize
	c4.Width = 0
	c4.SetCategories(Cats3)
	c4.AddSeries("A", Numbers(1, 2, 3))
	c4.Build
	Check(c4.Errors.HasErrors, "zero width rejected")

	Dim c5 As ChartaChart
	c5.Initialize
	c5.AddSeries("A", Numbers(1, 2, 3))
	Dim sc5 As ChartaScene = c5.Build
	Check(c5.Errors.HasErrors = False, "auto categories build")
	Check(c5.Categories.Size = 3, "auto categories count")
	Check(c5.Errors.WarningCount = 1, "auto categories warning")

	Dim c6 As ChartaChart
	c6.Initialize
	c6.Build
	Check(c6.Errors.HasErrors, "empty chart rejected")
End Sub

Private Sub TestChartDeterminism
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(1, 2, 3))
	c.AddSeries("B", Numbers(3, 2, 1))
	Dim a As ChartaScene = c.Build
	Dim n1 As Int = a.OpCount
	Dim x1 As Double = FirstTextX(a)
	Dim b As ChartaScene = c.Build
	Check(b.OpCount = n1, "stable op count")
	Check(Near(FirstTextX(b), x1, 0.000001), "stable text geometry")
End Sub

'---------------------------------------------------------------- chart helpers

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

Private Sub Numbers2 (A As Double, B As Double) As List
	Dim l As List
	l.Initialize
	l.Add(A)
	l.Add(B)
	Return l
End Sub

Private Sub CountOps (sc As ChartaScene, OpType As String) As Int
	Dim n As Int = 0
	For Each op As ChartaOp In sc.Ops
		If op.OpType = OpType Then n = n + 1
	Next
	Return n
End Sub

Private Sub FirstTextX (sc As ChartaScene) As Double
	For Each op As ChartaOp In sc.Ops
		If op.OpType = "text" Then Return op.X
	Next
	Return -1
End Sub

Private Sub TestPngRender
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 400
	c.Height = 240
	c.Title = "PNG"
	c.Metrics.UseStub = False
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "png chart builds")

	Dim p72() As Byte = ChartaPng.Render(sc, 72)
	Check(p72.Length > 100, "png 72 bytes")
	Check(IsPng(p72), "png signature")
	Check(PngInt(p72, 16) = 400, "png 72 width")
	Check(PngInt(p72, 20) = 240, "png 72 height")

	Dim p144() As Byte = ChartaPng.Render(sc, 144)
	Check(PngInt(p144, 16) = 800, "png 144 width")
	Check(PngInt(p144, 20) = 480, "png 144 height")

	Dim p300() As Byte = ChartaPng.Render(sc, 300)
	Check(PngInt(p300, 16) = Round(400 * 300 / 72), "png 300 width")
	Check(PngInt(p300, 20) = Round(240 * 300 / 72), "png 300 height")

	Dim fileOk As Boolean = ChartaPng.RenderToFile(sc, 72, File.DirApp, "charta-test.png")
	Check(fileOk, "png file written")
	Check(File.Exists(File.DirApp, "charta-test.png"), "png file exists")
	File.Delete(File.DirApp, "charta-test.png")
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

'PNG width/height are 4-byte big-endian values at offsets 16 and 20.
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

Private Sub TestSvgRender
	Dim c As ChartaChart
	c.Initialize
	c.ChartType = "bar"
	c.Width = 400
	c.Height = 240
	c.Title = "Revenue & <Profit>"
	c.SetCategories(Cats3)
	c.AddSeries("A", Numbers(10, 20, 30))
	c.AddSeries("B", Numbers(5, 15, 25))
	Dim sc As ChartaScene = c.Build
	Check(c.Errors.HasErrors = False, "svg chart builds")

	Dim svg As String = ChartaSvg.Render(sc)
	Check(svg.StartsWith("<?xml"), "svg header")
	Check(svg.IndexOf("<svg ") >= 0, "svg root")
	Check(svg.IndexOf("viewBox=" & Chr(34) & "0 0 400 240" & Chr(34)) >= 0, "svg viewBox")
	Check(svg.IndexOf("<rect ") >= 0, "svg rect")
	Check(svg.IndexOf("<text ") >= 0, "svg text")
	Check(svg.IndexOf("Revenue &amp; &lt;Profit&gt;") >= 0, "svg escapes")
	Check(svg.IndexOf(Chr(13)) = -1, "svg LF only")
	Check(svg.EndsWith("</svg>" & Chr(10)), "svg close")
	Dim svg2 As String = ChartaSvg.Render(sc)
	Check(svg = svg2, "svg deterministic")

	Dim p As ChartaChart
	p.Initialize
	p.ChartType = "pie"
	p.SetCategories(Cats3)
	p.AddSeries("Share", Numbers(10, 20, 30))
	Dim psc As ChartaScene = p.Build
	Dim psvg As String = ChartaSvg.Render(psc)
	Check(psvg.IndexOf("<path ") >= 0, "svg pie path")
	Check(psvg.IndexOf(" A ") >= 0, "svg arc command")

	Dim l As ChartaChart
	l.Initialize
	l.ChartType = "line"
	l.SetCategories(Cats3)
	l.AddSeries("A", Numbers(10, 20, 15))
	Dim lsc As ChartaScene = l.Build
	Dim lsvg As String = ChartaSvg.Render(lsc)
	Check(lsvg.IndexOf("<polyline ") >= 0, "svg polyline")
End Sub

'---------------------------------------------------------------- fixtures

Public Sub RunFixtures (FixturesDir As String, WriteGolden As Boolean)
	Dim names As List
	Try
		names = File.ListFiles(FixturesDir)
	Catch
		Checks = Checks + 1
		Failures.Add("fixtures folder not found: " & FixturesDir)
		Return
	End Try
	names.Sort(True)
	For Each n As String In names
		Dim dir As String = File.Combine(FixturesDir, n)
		If File.Exists(dir, "spec.json") Then
			CheckFixture(dir, n, WriteGolden)
		End If
	Next
End Sub

Private Sub CheckFixture (Dir As String, Name As String, WriteGolden As Boolean)
	Dim fx As ChartaFixture
	fx.Initialize
	If fx.LoadFile(Dir, "spec.json") = False Then
		Checks = Checks + 1
		Failures.Add(Name & ": " & fx.ErrorMessage)
		Return
	End If

	Dim c As ChartaChart = fx.BuildChart
	Dim sc As ChartaScene = c.Build

	If fx.ExpectError.Length > 0 Then
		Checks = Checks + 1
		If HasCode(c.Errors, fx.ExpectError) = False Then
			Failures.Add(Name & ": expected error " & fx.ExpectError & ", got [" & Codes(c.Errors) & "]")
		End If
		Return
	End If

	If fx.ExpectWarning.Length > 0 Then
		Checks = Checks + 1
		If HasCode(c.Errors, fx.ExpectWarning) = False Then
			Failures.Add(Name & ": expected warning " & fx.ExpectWarning)
		End If
	End If

	If c.Errors.HasErrors Then
		Checks = Checks + 1
		Failures.Add(Name & ": unexpected errors [" & Codes(c.Errors) & "]")
		Return
	End If

	Dim svg As String = ChartaSvg.Render(sc)
	Dim outDir As String = File.Combine(Dir, "expected")

	If WriteGolden Then
		Try
			File.MakeDir(Dir, "expected")
		Catch
			' already exists
		End Try
		File.WriteString(outDir, "scene.svg", svg)
		Checks = Checks + 1
		Return
	End If

	Checks = Checks + 1
	If File.Exists(Dir, "expected\scene.svg") = False Then
		Failures.Add(Name & ": missing expected\scene.svg (run tools\test.ps1 -WriteGolden)")
		Return
	End If
	Dim golden As String = File.ReadString(Dir, "expected\scene.svg")
	If golden <> svg Then
		Failures.Add(Name & ": golden mismatch (" & FirstDiff(golden, svg) & ")")
	End If
End Sub

Private Sub HasCode (D As ChartaDiagnostics, Code As String) As Boolean
	For Each item As ChartaDiagnostic In D.Items
		If item.Code = Code Then Return True
	Next
	Return False
End Sub

Private Sub Codes (D As ChartaDiagnostics) As String
	Dim sb As StringBuilder
	sb.Initialize
	For Each item As ChartaDiagnostic In D.Items
		sb.Append(item.Code).Append(" ")
	Next
	Dim s As String = sb.ToString
	Return s.Trim
End Sub

Private Sub FirstDiff (A As String, B As String) As String
	Dim n As Int = Min(A.Length, B.Length)
	Dim lineNo As Int = 1
	Dim i As Int = 0
	Do While i < n
		Dim ca As String = A.SubString2(i, i + 1)
		Dim cb As String = B.SubString2(i, i + 1)
		If ca <> cb Then Return "line " & lineNo & ", char " & (i + 1)
		If ca = Chr(10) Then lineNo = lineNo + 1
		i = i + 1
	Loop
	If A.Length <> B.Length Then Return "line " & lineNo & ", length " & A.Length & " vs " & B.Length
	Return "identical"
End Sub
