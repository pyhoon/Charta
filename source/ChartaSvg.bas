B4J=true
Group=Export
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'SVG backend for Charta scenes. Pure B4X: no platform API, no jar, and it
'runs on B4J, B4A and headless servers.
'
'Output is deterministic and diff-friendly:
'  - LF line endings only
'  - scene order preserved, one element per operation
'  - numbers with at most two decimals, trailing zeros trimmed
'  - no timestamps, ids, locale or ambient state
'  - text is escaped and emitted as <text> with an explicit font family/size
'
'Text X is the left edge of the line box (docs/decisions/0002-scene-contract.md),
'so text-anchor is always start. Fonts are named, not embedded, in v1.

Sub Process_Globals

End Sub

Public Sub Render (Scene As ChartaScene) As String
	Dim sb As StringBuilder
	sb.Initialize
	sb.Append("<?xml version=").Append(Q("1.0")).Append(" encoding=").Append(Q("UTF-8")).Append("?>").Append(Chr(10))
	sb.Append("<svg xmlns=").Append(Q("http://www.w3.org/2000/svg"))
	sb.Append(" version=").Append(Q("1.1"))
	sb.Append(" width=").Append(Q(Num(Scene.Width)))
	sb.Append(" height=").Append(Q(Num(Scene.Height)))
	sb.Append(" viewBox=").Append(Q("0 0 " & Num(Scene.Width) & " " & Num(Scene.Height)))
	sb.Append(" data-charta-scene=").Append(Q("" & Scene.Version))
	sb.Append(">").Append(Chr(10))

	For Each op As ChartaOp In Scene.Ops
		AppendOp(sb, op)
	Next

	sb.Append("</svg>").Append(Chr(10))
	Return sb.ToString
End Sub

'--------------------------------------------------------------- operations

Private Sub AppendOp (sb As StringBuilder, op As ChartaOp)
	Select Case op.OpType
		Case "rect"
			AppendRect(sb, op)
		Case "line"
			AppendLine(sb, op)
		Case "polyline"
			AppendPolyline(sb, op)
		Case "arc"
			AppendArc(sb, op)
		Case "text"
			AppendText(sb, op)
		Case "image"
			AppendImage(sb, op)
	End Select
End Sub

Private Sub AppendRect (sb As StringBuilder, op As ChartaOp)
	sb.Append("<rect x=").Append(Q(Num(op.X)))
	sb.Append(" y=").Append(Q(Num(op.Y)))
	sb.Append(" width=").Append(Q(Num(op.Width)))
	sb.Append(" height=").Append(Q(Num(op.Height)))
	Dim fill As String = op.FillColour
	If fill.Length = 0 Then fill = "none"
	sb.Append(" fill=").Append(Q(Esc(fill)))
	If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
		sb.Append(" stroke=").Append(Q(Esc(op.StrokeColour)))
		sb.Append(" stroke-width=").Append(Q(Num(op.StrokeWidth)))
	End If
	If op.Radius > 0 Then
		sb.Append(" rx=").Append(Q(Num(op.Radius)))
		sb.Append(" ry=").Append(Q(Num(op.Radius)))
	End If
	sb.Append("/>").Append(Chr(10))
End Sub

Private Sub AppendLine (sb As StringBuilder, op As ChartaOp)
	If op.StrokeColour.Length = 0 Or op.StrokeWidth <= 0 Then Return
	sb.Append("<line x1=").Append(Q(Num(op.X)))
	sb.Append(" y1=").Append(Q(Num(op.Y)))
	sb.Append(" x2=").Append(Q(Num(op.X2)))
	sb.Append(" y2=").Append(Q(Num(op.Y2)))
	sb.Append(" stroke=").Append(Q(Esc(op.StrokeColour)))
	sb.Append(" stroke-width=").Append(Q(Num(op.StrokeWidth)))
	Dim dash As String = DashArray(op.Dash)
	If dash.Length > 0 Then sb.Append(" stroke-dasharray=").Append(Q(dash))
	sb.Append("/>").Append(Chr(10))
End Sub

Private Sub AppendPolyline (sb As StringBuilder, op As ChartaOp)
	If op.Points.Size < 4 Then Return
	Dim tag As String = "polyline"
	Dim fill As String = "none"
	If op.FillColour.Length > 0 Then
		tag = "polygon"
		fill = Esc(op.FillColour)
	End If
	sb.Append("<").Append(tag)
	sb.Append(" points=").Append(Q(PointsText(op.Points)))
	sb.Append(" fill=").Append(Q(fill))
	If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
		sb.Append(" stroke=").Append(Q(Esc(op.StrokeColour)))
		sb.Append(" stroke-width=").Append(Q(Num(op.StrokeWidth)))
		Dim dash As String = DashArray(op.Dash)
		If dash.Length > 0 Then sb.Append(" stroke-dasharray=").Append(Q(dash))
	End If
	sb.Append("/>").Append(Chr(10))
End Sub

'Arc angles are degrees clockwise from east (y down). SVG's sweep flag is 1
'for positive angles in that coordinate system, so a positive scene sweep
'maps directly. Full circles use two half arcs.
Private Sub AppendArc (sb As StringBuilder, op As ChartaOp)
	If op.Width <= 0 Or Abs(op.Y2) < 0.01 Then Return
	Dim cx As Double = op.X
	Dim cy As Double = op.Y
	Dim r As Double = op.Width
	Dim start As Double = op.X2
	Dim sweep As Double = op.Y2
	Dim filled As Boolean = op.FillColour.Length > 0
	Dim d As String

	If Abs(sweep) >= 359.9 Then
		Dim left As Double = cx - r
		Dim right As Double = cx + r
		d = "M " & Num(left) & " " & Num(cy) & " A " & Num(r) & " " & Num(r) & " 0 1 0 " & Num(right) & " " & Num(cy) & " A " & Num(r) & " " & Num(r) & " 0 1 0 " & Num(left) & " " & Num(cy)
		If filled Then d = d & " Z"
	Else
		Dim x1 As Double = cx + r * CosD(start)
		Dim y1 As Double = cy + r * SinD(start)
		Dim x2 As Double = cx + r * CosD(start + sweep)
		Dim y2 As Double = cy + r * SinD(start + sweep)
		Dim large As Int = 0
		If Abs(sweep) > 180 Then large = 1
		Dim sflag As Int = 0
		If sweep > 0 Then sflag = 1
		If filled Then
			d = "M " & Num(cx) & " " & Num(cy) & " L " & Num(x1) & " " & Num(y1) & " A " & Num(r) & " " & Num(r) & " 0 " & large & " " & sflag & " " & Num(x2) & " " & Num(y2) & " Z"
		Else
			d = "M " & Num(x1) & " " & Num(y1) & " A " & Num(r) & " " & Num(r) & " 0 " & large & " " & sflag & " " & Num(x2) & " " & Num(y2)
		End If
	End If

	sb.Append("<path d=").Append(Q(d))
	If filled Then
		sb.Append(" fill=").Append(Q(Esc(op.FillColour)))
	Else
		sb.Append(" fill=").Append(Q("none"))
	End If
	If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
		sb.Append(" stroke=").Append(Q(Esc(op.StrokeColour)))
		sb.Append(" stroke-width=").Append(Q(Num(op.StrokeWidth)))
	End If
	sb.Append("/>").Append(Chr(10))
End Sub

Private Sub AppendText (sb As StringBuilder, op As ChartaOp)
	If op.Text.Length = 0 Then Return
	Dim fam As String = op.FontFamily
	If fam.Length = 0 Then fam = "sans-serif"
	Dim fill As String = op.Colour
	If fill.Length = 0 Then fill = "#000000"
	Dim baselineY As Double = op.Y + op.Baseline

	sb.Append("<text x=").Append(Q(Num(op.X)))
	sb.Append(" y=").Append(Q(Num(baselineY)))
	sb.Append(" font-family=").Append(Q(Esc(fam)))
	sb.Append(" font-size=").Append(Q(Num(op.FontSize)))
	If op.Bold Then sb.Append(" font-weight=").Append(Q("bold"))
	If op.Italic Then sb.Append(" font-style=").Append(Q("italic"))
	If op.Underline Then sb.Append(" text-decoration=").Append(Q("underline"))
	sb.Append(" fill=").Append(Q(Esc(fill)))
	sb.Append(" xml:space=").Append(Q("preserve"))
	sb.Append(">").Append(Esc(op.Text)).Append("</text>").Append(Chr(10))
End Sub

Private Sub AppendImage (sb As StringBuilder, op As ChartaOp)
	If op.ResourcePath.Length = 0 Then Return
	sb.Append("<image x=").Append(Q(Num(op.X)))
	sb.Append(" y=").Append(Q(Num(op.Y)))
	sb.Append(" width=").Append(Q(Num(op.Width)))
	sb.Append(" height=").Append(Q(Num(op.Height)))
	sb.Append(" href=").Append(Q(Esc(op.ResourcePath)))
	sb.Append(" preserveAspectRatio=").Append(Q("none"))
	sb.Append("/>").Append(Chr(10))
End Sub

'--------------------------------------------------------------- helpers

'Attributes are built with Q so the quote rule lives in one place.
Private Sub Q (S As String) As String
	Return Chr(34) & S & Chr(34)
End Sub

'Escapes text and attribute values for XML.
Private Sub Esc (S As String) As String
	Dim r As String = S.Replace("&", "&amp;")
	r = r.Replace("<", "&lt;")
	r = r.Replace(">", "&gt;")
	r = r.Replace(Chr(34), "&quot;")
	r = r.Replace(Chr(39), "&apos;")
	Return r
End Sub

'At most two decimals, trailing zeros trimmed, negative zero folded to zero.
Private Sub Num (V As Double) As String
	If Abs(V) < 0.005 Then Return "0"
	Dim s As String = ChartaUnits.FormatNumber(V, 2)
	Dim dot As Int = s.IndexOf(".")
	If dot >= 0 Then
		Do While s.EndsWith("0")
			s = s.SubString2(0, s.Length - 1)
		Loop
		If s.EndsWith(".") Then s = s.SubString2(0, s.Length - 1)
	End If
	Return s
End Sub

Private Sub PointsText (Pts As List) As String
	Dim sb As StringBuilder
	sb.Initialize
	Dim i As Int = 0
	Do While i + 1 < Pts.Size
		If i > 0 Then sb.Append(" ")
		sb.Append(Num(Pts.Get(i))).Append(",").Append(Num(Pts.Get(i + 1)))
		i = i + 2
	Loop
	Return sb.ToString
End Sub

Private Sub DashArray (Dash As String) As String
	If Dash = "dot" Then Return "1 2"
	If Dash = "dash" Then Return "4 3"
	Return ""
End Sub
