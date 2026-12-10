B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Charta chart builder. Takes a chart specification plus in-memory data and
'emits a versioned scene (docs/decisions/0002-scene-contract.md).
'
'Supported types in 0.1 (M2):
'  line        one polyline and point markers per series
'  bar         grouped vertical bars
'  stackedbar  stacked vertical bars, positive up and negative down
'  hbar        grouped horizontal bars
'  pie         first series, slices start at 12 o'clock and run clockwise
'  donut       as pie with an inner hole
'
'Build fails as a whole when Errors.HasErrors; the returned scene is then
'empty (size 0, no ops). Callers must check Errors before rendering.
'
'All geometry is in points. Text is measured with the injected Metrics
'provider; the default is the deterministic stub. Set Metrics.UseStub=False
'only when a platform metrics implementation is installed (M3).
Sub Class_Globals
	Public Errors As ChartaDiagnostics
	Public Metrics As ChartaMetrics

	Public ChartType As String
	Public Width As Double
	Public Height As Double
	Public Title As String
	Public Subtitle As String

	'Category labels. Empty means 1..n, generated from the longest series.
	Public Categories As List
	Public Series As List
	Public Palette As List

	Public FontFamily As String
	Public ValueFormat As String

	Public ShowLegend As Boolean
	Public ShowGrid As Boolean
	Public AutoScale As Boolean
	Public MinValue As Double
	Public MaxValue As Double

	Public Margin As Double
	Public TitleSize As Double
	Public SubtitleSize As Double
	Public AxisTextSize As Double
	Public LegendTextSize As Double
	Public SeriesStrokeWidth As Double

	Public BackgroundColour As String
	Public PlotBackgroundColour As String
	Public AxisColour As String
	Public GridColour As String
	Public TextColour As String
	Public MutedTextColour As String

	Private mScene As ChartaScene
	Private mAxisMin As Double
	Private mAxisMax As Double
	Private mCatCount As Int
	Private mPlotX As Double
	Private mPlotY As Double
	Private mPlotW As Double
	Private mPlotH As Double
	Private mTitleBottom As Double
	Private mLegendRows As List
	Private mLegendHeight As Double
	Private mRowHeight As Double
End Sub

Public Sub Initialize
	Errors.Initialize

	Metrics.Initialize
	Metrics.UseStub = True

	ChartType = "bar"
	Width = 480
	Height = 240
	Title = ""
	Subtitle = ""

	Categories.Initialize
	Series.Initialize

	Palette.Initialize
	Palette.Add("#1f4e79")
	Palette.Add("#c55a11")
	Palette.Add("#548235")
	Palette.Add("#7030a0")
	Palette.Add("#2e75b6")
	Palette.Add("#bf9000")
	Palette.Add("#c00000")
	Palette.Add("#00b0f0")

	FontFamily = "Arial"
	ValueFormat = "#,##0.###"

	ShowLegend = True
	ShowGrid = True
	AutoScale = True
	MinValue = 0
	MaxValue = 1

	Margin = 12
	TitleSize = 13
	SubtitleSize = 9
	AxisTextSize = 8
	LegendTextSize = 8
	SeriesStrokeWidth = 1.5

	BackgroundColour = "#ffffff"
	PlotBackgroundColour = "#ffffff"
	AxisColour = "#666666"
	GridColour = "#e6e6e6"
	TextColour = "#222222"
	MutedTextColour = "#555555"

	mAxisMin = 0
	mAxisMax = 1
	mCatCount = 0
	mLegendRows.Initialize
	mLegendHeight = 0
	mRowHeight = 0
	mTitleBottom = 0
End Sub

'Replaces the category labels. Entries are converted to text when drawn.
Public Sub SetCategories (Items As List)
	Categories.Initialize
	For Each o As Object In Items
		Categories.Add(o)
	Next
End Sub

'Adds a series. Colour is optional; an empty colour uses the palette by the
'series index. Values must be numeric.
Public Sub AddSeries (Name As String, Values As List) As ChartaSeries
	Dim s As ChartaSeries
	s.Initialize(Name, "")
	s.AddValues(Values)
	Series.Add(s)
	Return s
End Sub

Public Sub SetSeriesColour (Index As Int, Colour As String)
	If Index < 0 Or Index >= Series.Size Then Return
	Dim s As ChartaSeries = Series.Get(Index)
	s.Colour = Colour
End Sub

'Builds the scene. Returns an empty scene when Errors.HasErrors is True.
Public Sub Build As ChartaScene
	Errors.Initialize
	mScene.Initialize

	ChartType = ChartType.Trim.ToLowerCase
	Select Case ChartType
		Case "line", "bar", "stackedbar", "hbar", "pie", "donut"
			'ok
		Case Else
			Errors.AddError("E-CHART-001", "unknown chart type '" & ChartType & "'", "chartType")
	End Select
	If Width <= 0 Or Height <= 0 Then
		Errors.AddError("E-CHART-002", "width and height must be positive", "")
	End If
	If Series.Size = 0 Then
		Errors.AddError("E-CHART-003", "at least one series is required", "series")
	End If
	If Errors.HasErrors Then Return mScene

	NormaliseCategories
	If Errors.HasErrors Then Return mScene

	mScene.SetSize(Width, Height)
	mScene.AddRect(0, 0, Width, Height, "", 0, BackgroundColour, 0)

	mTitleBottom = Margin
	If Title.Length > 0 Then
		mTitleBottom = mTitleBottom + AddTextBlock(Title, Margin, mTitleBottom, Width - 2 * Margin, TitleSize, True, TextColour, "left") + 2
	End If
	If Subtitle.Length > 0 Then
		mTitleBottom = mTitleBottom + AddTextBlock(Subtitle, Margin, mTitleBottom, Width - 2 * Margin, SubtitleSize, False, MutedTextColour, "left") + 2
	End If

	BuildLegend(Width - 2 * Margin)

	If IsPie Then
		BuildPie
	Else
		BuildCartesian
	End If
	DrawLegend

	Return mScene
End Sub

'---------------------------------------------------------------- validation

Private Sub NormaliseCategories
	Dim maxLen As Int = 0
	For Each s As ChartaSeries In Series
		If s.Values.Size > maxLen Then maxLen = s.Values.Size
	Next

	mCatCount = Categories.Size
	If mCatCount = 0 Then
		mCatCount = maxLen
		Dim i As Int
		For i = 0 To mCatCount - 1
			Categories.Add("" & (i + 1))
		Next
		If mCatCount > 0 Then
			Errors.AddWarning("W-CHART-002", "categories were generated from series length", "categories")
		End If
	End If

	If mCatCount = 0 Then
		Errors.AddError("E-CHART-004", "no category data", "categories")
		Return
	End If

	For Each s As ChartaSeries In Series
		If s.Values.Size <> mCatCount Then
			Errors.AddError("E-CHART-004", "series '" & s.Name & "' has " & s.Values.Size & " values for " & mCatCount & " categories", "series")
		End If
	Next

	If IsPie Then
		If Series.Size > 1 Then
			Errors.AddWarning("W-CHART-001", "pie and donut use the first series only", "series")
		End If
		Dim firstSeries As ChartaSeries = Series.Get(0)
		Dim total As Double = 0
		For Each v As Double In firstSeries.Values
			If v < 0 Then
				Errors.AddError("E-CHART-005", "pie values must not be negative", "series")
			End If
			total = total + v
		Next
		If total <= 0 Then
			Errors.AddError("E-CHART-006", "pie values must sum to a positive number", "series")
		End If
	End If
End Sub

Private Sub IsPie As Boolean
	Return ChartType = "pie" Or ChartType = "donut"
End Sub

'---------------------------------------------------------------- cartesian

Private Sub BuildCartesian
	Dim includeZero As Boolean = ChartType <> "line"
	Dim range As List = DataRange(ChartType = "stackedbar")
	Dim ts As ChartaTickSet = BuildValueAxis(range.Get(0), range.Get(1), includeZero, ValueFormat)

	If ChartType = "hbar" Then
		BuildHBarLayout(ts)
	Else
		BuildVerticalLayout(ts)
	End If
End Sub

'Returns [dataMin, dataMax]. Stacked sums each category's positive and
'negative parts separately so a mixed series does not cancel itself.
Private Sub DataRange (Stacked As Boolean) As List
	Dim lo As Double = 0
	Dim hi As Double = 0
	Dim first As Boolean = True

	If Stacked Then
		Dim i As Int
		For i = 0 To mCatCount - 1
			Dim pos As Double = 0
			Dim neg As Double = 0
			For Each s As ChartaSeries In Series
				Dim v As Double = s.Values.Get(i)
				If v >= 0 Then
					pos = pos + v
				Else
					neg = neg + v
				End If
			Next
			If first Then
				lo = neg
				hi = pos
				first = False
			Else
				lo = Min(lo, neg)
				hi = Max(hi, pos)
			End If
		Next
	Else
		For Each s As ChartaSeries In Series
			For Each v As Double In s.Values
				If first Then
					lo = v
					hi = v
					first = False
				Else
					lo = Min(lo, v)
					hi = Max(hi, v)
				End If
			Next
		Next
	End If

	If first Then
		lo = 0
		hi = 1
	End If
	Dim out As List
	out.Initialize
	out.Add(lo)
	out.Add(hi)
	Return out
End Sub

'Chooses a nice step and extends the axis to whole steps so ticks sit on the
'plot edges. Sets mAxisMin and mAxisMax to the tick bounds.
Private Sub BuildValueAxis (DataMin As Double, DataMax As Double, IncludeZero As Boolean, Pattern As String) As ChartaTickSet
	Dim lo As Double = DataMin
	Dim hi As Double = DataMax

	If AutoScale = False Then
		lo = MinValue
		hi = MaxValue
	Else If IncludeZero Then
		If lo > 0 Then lo = 0
		If hi < 0 Then hi = 0
	End If

	If hi <= lo Then
		If lo = 0 Then
			hi = 1
		Else
			hi = lo + Abs(lo) * 0.25
			If hi <= lo Then hi = lo + 1
		End If
	End If

	Dim rawStep As Double = (hi - lo) / 5
	Dim tickStep As Double = ChartaTicks.NiceStep(rawStep)
	If tickStep <= 0 Then tickStep = 1

	Dim axisLo As Double = Floor(lo / tickStep + 0.0000001) * tickStep
	Dim axisHi As Double = Ceil(hi / tickStep - 0.0000001) * tickStep
	If axisHi <= axisLo Then axisHi = axisLo + tickStep

	Dim ts As ChartaTickSet = ChartaTicks.ForLinear(axisLo, axisHi, 5, Pattern)
	If ts.Count < 2 Then
		ts.Initialize
		ts.Add(axisLo, ChartaNumberFormat.Format(axisLo, Pattern))
		ts.Add(axisHi, ChartaNumberFormat.Format(axisHi, Pattern))
		ts.StepSize = tickStep
		ts.MinValue = axisLo
		ts.MaxValue = axisHi
	End If

	mAxisMin = ts.MinValue
	mAxisMax = ts.MaxValue
	If mAxisMax <= mAxisMin Then
		mAxisMin = axisLo
		mAxisMax = axisHi
	End If
	Return ts
End Sub

Private Sub BuildVerticalLayout (Ticks As ChartaTickSet)
	Dim maxLabelW As Double = 0
	For Each lab As String In Ticks.Labels
		Dim w As Double = Metrics.MeasureLine(lab, FontFamily, AxisTextSize, False, False)
		If w > maxLabelW Then maxLabelW = w
	Next

	Dim labelH As Double = Metrics.LineHeight(AxisTextSize)
	Dim plotX As Double = Margin + maxLabelW + 6 + 3
	Dim plotY As Double = mTitleBottom
	Dim plotBottom As Double = Height - Margin - mLegendHeight - (labelH + 6 + 3)
	Dim plotW As Double = Width - plotX - Margin
	Dim plotH As Double = plotBottom - plotY
	If plotW < 20 Then plotW = 20
	If plotH < 20 Then plotH = 20
	SetPlotBox(plotX, plotY, plotW, plotH)

	Dim i As Int
	For i = 0 To Ticks.Count - 1
		Dim y As Double = ValueY(Ticks.Values.Get(i))
		If ShowGrid Then mScene.AddLine(mPlotX, y, mPlotX + mPlotW, y, GridColour, 0.5, "")
		DrawLabelRight(Ticks.Labels.Get(i), mPlotX - 6, y, AxisTextSize, MutedTextColour)
		mScene.AddLine(mPlotX - 3, y, mPlotX, y, AxisColour, 0.5, "")
	Next

	mScene.AddLine(mPlotX, mPlotY + mPlotH, mPlotX + mPlotW, mPlotY + mPlotH, AxisColour, 0.5, "")
	mScene.AddLine(mPlotX, mPlotY, mPlotX, mPlotY + mPlotH, AxisColour, 0.5, "")

	Dim bandW As Double = mPlotW / mCatCount
	Dim maxCatW As Double = 0
	For Each c As Object In Categories
		Dim label As String = c
		Dim cw As Double = Metrics.MeasureLine(label, FontFamily, AxisTextSize, False, False)
		If cw > maxCatW Then maxCatW = cw
	Next
	Dim labelStep As Int = 1
	If bandW > 0 And maxCatW > bandW Then labelStep = Ceil(maxCatW / bandW)

	For i = 0 To mCatCount - 1
		Dim cx As Double = mPlotX + bandW * (i + 0.5)
		mScene.AddLine(cx, mPlotY + mPlotH, cx, mPlotY + mPlotH + 3, AxisColour, 0.5, "")
		If i Mod labelStep = 0 Then
			Dim key As String = Categories.Get(i)
			DrawLabelCentre(key, cx, mPlotY + mPlotH + 5, AxisTextSize, TextColour)
		End If
	Next

	Select Case ChartType
		Case "line"
			DrawLineSeries
		Case "bar"
			DrawVerticalBars(False)
		Case "stackedbar"
			DrawVerticalBars(True)
	End Select
End Sub

Private Sub BuildHBarLayout (Ticks As ChartaTickSet)
	Dim maxCatW As Double = 0
	For Each c As Object In Categories
		Dim label As String = c
		Dim cw As Double = Metrics.MeasureLine(label, FontFamily, AxisTextSize, False, False)
		If cw > maxCatW Then maxCatW = cw
	Next

	Dim labelH As Double = Metrics.LineHeight(AxisTextSize)
	Dim plotX As Double = Margin + maxCatW + 6 + 3
	Dim plotY As Double = mTitleBottom
	Dim plotBottom As Double = Height - Margin - mLegendHeight - (labelH + 6 + 3)
	Dim plotW As Double = Width - plotX - Margin
	Dim plotH As Double = plotBottom - plotY
	If plotW < 20 Then plotW = 20
	If plotH < 20 Then plotH = 20
	SetPlotBox(plotX, plotY, plotW, plotH)

	Dim i As Int
	For i = 0 To Ticks.Count - 1
		Dim x As Double = ValueX(Ticks.Values.Get(i))
		If ShowGrid Then mScene.AddLine(x, mPlotY, x, mPlotY + mPlotH, GridColour, 0.5, "")
		DrawLabelCentre(Ticks.Labels.Get(i), x, mPlotY + mPlotH + 5, AxisTextSize, MutedTextColour)
		mScene.AddLine(x, mPlotY + mPlotH, x, mPlotY + mPlotH + 3, AxisColour, 0.5, "")
	Next

	mScene.AddLine(mPlotX, mPlotY + mPlotH, mPlotX + mPlotW, mPlotY + mPlotH, AxisColour, 0.5, "")
	mScene.AddLine(mPlotX, mPlotY, mPlotX, mPlotY + mPlotH, AxisColour, 0.5, "")

	Dim bandH As Double = mPlotH / mCatCount
	Dim labelStep As Int = 1
	If bandH > 0 And labelH > bandH Then labelStep = Ceil(labelH / bandH)

	For i = 0 To mCatCount - 1
		Dim cy As Double = mPlotY + bandH * (i + 0.5)
		mScene.AddLine(mPlotX - 3, cy, mPlotX, cy, AxisColour, 0.5, "")
		If i Mod labelStep = 0 Then
			Dim key As String = Categories.Get(i)
			DrawLabelRight(key, mPlotX - 6, cy, AxisTextSize, TextColour)
		End If
	Next

	DrawHBars
End Sub

Private Sub DrawVerticalBars (Stacked As Boolean)
	Dim bandW As Double = mPlotW / mCatCount
	Dim i As Int
	Dim s As Int

	If Stacked Then
		Dim barW As Double = bandW * 0.6
		For i = 0 To mCatCount - 1
			Dim pos As Double = 0
			Dim neg As Double = 0
			Dim cx As Double = mPlotX + bandW * (i + 0.5)
			For s = 0 To Series.Size - 1
				Dim ser As ChartaSeries = Series.Get(s)
				Dim v As Double = ser.Values.Get(i)
				Dim startV As Double
				If v >= 0 Then
					startV = pos
					pos = pos + v
				Else
					startV = neg
					neg = neg + v
				End If
				Dim yA As Double = ValueY(startV)
				Dim yB As Double = ValueY(startV + v)
				Dim top As Double = Min(yA, yB)
				Dim h As Double = Abs(yB - yA)
				If h > 0 Then mScene.AddRect(cx - barW / 2, top, barW, h, "", 0, SeriesColour(s), 0)
			Next
		Next
	Else
		Dim groupW As Double = bandW * 0.7
		Dim barW As Double = groupW / Series.Size
		For i = 0 To mCatCount - 1
			Dim x0 As Double = mPlotX + bandW * i + (bandW - groupW) / 2
			For s = 0 To Series.Size - 1
				Dim ser2 As ChartaSeries = Series.Get(s)
				Dim v2 As Double = ser2.Values.Get(i)
				Dim y0 As Double = ValueY(0)
				Dim y1 As Double = ValueY(v2)
				Dim top2 As Double = Min(y0, y1)
				Dim h2 As Double = Abs(y1 - y0)
				If h2 > 0 Then mScene.AddRect(x0 + s * barW + 0.5, top2, barW - 1, h2, "", 0, SeriesColour(s), 0)
			Next
		Next
	End If
End Sub

Private Sub DrawHBars
	Dim bandH As Double = mPlotH / mCatCount
	Dim groupH As Double = bandH * 0.7
	Dim barH As Double = groupH / Series.Size
	Dim i As Int
	Dim s As Int
	For i = 0 To mCatCount - 1
		Dim y0 As Double = mPlotY + bandH * i + (bandH - groupH) / 2
		For s = 0 To Series.Size - 1
			Dim ser As ChartaSeries = Series.Get(s)
			Dim v As Double = ser.Values.Get(i)
			Dim x0 As Double = ValueX(0)
			Dim x1 As Double = ValueX(v)
			Dim left As Double = Min(x0, x1)
			Dim w As Double = Abs(x1 - x0)
			If w > 0 Then mScene.AddRect(left, y0 + s * barH + 0.5, w, barH - 1, "", 0, SeriesColour(s), 0)
		Next
	Next
End Sub

Private Sub DrawLineSeries
	Dim i As Int
	Dim s As Int
	For s = 0 To Series.Size - 1
		Dim ser As ChartaSeries = Series.Get(s)
		Dim bandW As Double = mPlotW / mCatCount
		Dim pts As List
		pts.Initialize
		For i = 0 To mCatCount - 1
			Dim v As Double = ser.Values.Get(i)
			Dim x As Double = mPlotX + bandW * (i + 0.5)
			Dim y As Double = ValueY(v)
			pts.Add(x)
			pts.Add(y)
		Next
		mScene.AddPolyline(pts, SeriesColour(s), SeriesStrokeWidth, "", "")
		For i = 0 To mCatCount - 1
			Dim px As Double = pts.Get(i * 2)
			Dim py As Double = pts.Get(i * 2 + 1)
			mScene.AddArc(px, py, 2, 0, 360, "", 0, SeriesColour(s))
		Next
	Next
End Sub

'---------------------------------------------------------------- pie

Private Sub BuildPie
	Dim firstSeries As ChartaSeries = Series.Get(0)
	Dim total As Double = 0
	For Each v As Double In firstSeries.Values
		total = total + v
	Next
	If total <= 0 Then Return

	Dim areaTop As Double = mTitleBottom
	Dim areaBottom As Double = Height - Margin - mLegendHeight
	Dim areaH As Double = areaBottom - areaTop
	Dim areaW As Double = Width - 2 * Margin
	Dim radius As Double = Min(areaW, areaH) / 2 * 0.85
	If radius < 10 Then radius = 10
	Dim cx As Double = Width / 2
	Dim cy As Double = areaTop + areaH / 2

	Dim start As Double = -90
	Dim i As Int
	For i = 0 To mCatCount - 1
		Dim v As Double = firstSeries.Values.Get(i)
		If v > 0 Then
			Dim sweep As Double = v / total * 360
			mScene.AddArc(cx, cy, radius, start, sweep, "#ffffff", 1, PaletteColour(i))
			start = start + sweep
		End If
	Next
	If ChartType = "donut" Then
		mScene.AddArc(cx, cy, radius * 0.55, 0, 360, "", 0, BackgroundColour)
	End If
End Sub

'---------------------------------------------------------------- legend

Private Sub BuildLegend (AvailW As Double)
	mLegendRows.Initialize
	mLegendHeight = 0
	If ShowLegend = False Then Return

	Dim items As List = LegendItems
	If items.Size = 0 Then Return
	mRowHeight = Metrics.LineHeight(LegendTextSize) + 4

	Dim row As List
	row.Initialize
	Dim x As Double = 0
	For Each it As Map In items
		Dim label As String = it.Get("label")
		Dim w As Double = 12 + Metrics.MeasureLine(label, FontFamily, LegendTextSize, False, False)
		If row.Size > 0 And x + w > AvailW Then
			mLegendRows.Add(row)
			row.Initialize
			x = 0
		End If
		row.Add(it)
		x = x + w + 10
	Next
	If row.Size > 0 Then mLegendRows.Add(row)
	mLegendHeight = mLegendRows.Size * mRowHeight + 6
End Sub

Private Sub LegendItems As List
	Dim items As List
	items.Initialize
	If IsPie Then
		Dim i As Int
		For i = 0 To mCatCount - 1
			Dim name As String = Categories.Get(i)
			If name.Length = 0 Then name = "Slice " & (i + 1)
			items.Add(LegendItem(name, PaletteColour(i)))
		Next
	Else
		Dim s As Int
		For s = 0 To Series.Size - 1
			Dim ser As ChartaSeries = Series.Get(s)
			Dim name2 As String = ser.Name
			If name2.Length = 0 Then name2 = "Series " & (s + 1)
			items.Add(LegendItem(name2, SeriesColour(s)))
		Next
	End If
	Return items
End Sub

Private Sub LegendItem (Label As String, Colour As String) As Map
	Dim m As Map
	m.Initialize
	m.Put("label", Label)
	m.Put("colour", Colour)
	Return m
End Sub

Private Sub DrawLegend
	If mLegendRows.Size = 0 Then Return
	Dim y As Double = Height - Margin - mLegendHeight + 3
	For Each row As List In mLegendRows
		Dim x As Double = Margin
		For Each it As Map In row
			Dim label As String = it.Get("label")
			Dim colour As String = it.Get("colour")
			mScene.AddRect(x, y + 2, 8, 8, "", 0, colour, 0)
			Dim lw As Double = Metrics.MeasureLine(label, FontFamily, LegendTextSize, False, False)
			Dim lh As Double = Metrics.LineHeight(LegendTextSize)
			mScene.AddText(x + 12, y, lw, lh, LegendTextSize * 0.8, label, FontFamily, LegendTextSize, False, False, "left", TextColour)
			x = x + 12 + lw + 10
		Next
		y = y + mRowHeight
	Next
End Sub

'---------------------------------------------------------------- geometry

Private Sub SetPlotBox (X As Double, Y As Double, W As Double, H As Double)
	mPlotX = X
	mPlotY = Y
	mPlotW = W
	mPlotH = H
	mScene.SetPlot(X, Y, W, H)
	mScene.AddRect(X, Y, W, H, "", 0, PlotBackgroundColour, 0)
End Sub

Private Sub ValueY (V As Double) As Double
	Dim r As Double = (V - mAxisMin) / (mAxisMax - mAxisMin)
	If r < 0 Then r = 0
	If r > 1 Then r = 1
	Return mPlotY + mPlotH - r * mPlotH
End Sub

Private Sub ValueX (V As Double) As Double
	Dim r As Double = (V - mAxisMin) / (mAxisMax - mAxisMin)
	If r < 0 Then r = 0
	If r > 1 Then r = 1
	Return mPlotX + r * mPlotW
End Sub

'---------------------------------------------------------------- text

'Adds a wrapped text block and returns its height in points.
Private Sub AddTextBlock (Text As String, X As Double, Y As Double, MaxW As Double, Size As Double, Bold As Boolean, Colour As String, Align As String) As Double
	Dim m As ChartaTextMetrics = Metrics.MeasureBlock(Text, FontFamily, Size, Bold, False, MaxW)
	Dim i As Int
	For i = 0 To m.Lines.Size - 1
		Dim line As String = m.Lines.Get(i)
		Dim lw As Double = m.Widths.Get(i)
		Dim lx As Double = X
		If Align = "center" Then
			lx = X + (MaxW - lw) / 2
		Else If Align = "right" Then
			lx = X + MaxW - lw
		End If
		mScene.AddText(lx, Y + i * m.LineHeight, lw, m.LineHeight, m.Ascent, line, FontFamily, Size, Bold, False, Align, Colour)
	Next
	Return m.Height
End Sub

Private Sub DrawLabelLeft (Text As String, X As Double, TopY As Double, Size As Double, Colour As String)
	Dim w As Double = Metrics.MeasureLine(Text, FontFamily, Size, False, False)
	Dim lh As Double = Metrics.LineHeight(Size)
	mScene.AddText(X, TopY, w, lh, Size * 0.8, Text, FontFamily, Size, False, False, "left", Colour)
End Sub

Private Sub DrawLabelCentre (Text As String, CentreX As Double, TopY As Double, Size As Double, Colour As String)
	Dim w As Double = Metrics.MeasureLine(Text, FontFamily, Size, False, False)
	Dim lh As Double = Metrics.LineHeight(Size)
	mScene.AddText(CentreX - w / 2, TopY, w, lh, Size * 0.8, Text, FontFamily, Size, False, False, "center", Colour)
End Sub

Private Sub DrawLabelRight (Text As String, RightX As Double, CentreY As Double, Size As Double, Colour As String)
	Dim w As Double = Metrics.MeasureLine(Text, FontFamily, Size, False, False)
	Dim lh As Double = Metrics.LineHeight(Size)
	mScene.AddText(RightX - w, CentreY - lh / 2, w, lh, Size * 0.8, Text, FontFamily, Size, False, False, "right", Colour)
End Sub

'---------------------------------------------------------------- colours

Private Sub SeriesColour (Index As Int) As String
	If Index >= 0 And Index < Series.Size Then
		Dim s As ChartaSeries = Series.Get(Index)
		If s.Colour.Length > 0 Then Return s.Colour
	End If
	Return PaletteColour(Index)
End Sub

Private Sub PaletteColour (Index As Int) As String
	If Palette.Size = 0 Then Return "#333333"
	Dim i As Int = Index Mod Palette.Size
	If i < 0 Then i = 0
	Return Palette.Get(i)
End Sub
