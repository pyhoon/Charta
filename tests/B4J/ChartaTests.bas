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

Public Sub Run
	TestVersion
	TestUnits
	TestFormat
	TestTicks
	TestScale
	TestScene
	TestMetrics
	TestDiagnostics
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
	Check(ChartaVersion.LibraryVersion = "0.1", "library version is 0.1")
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
