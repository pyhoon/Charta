B4J=true
Group=Render
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Immutable-by-convention output of chart layout.
'
'The scene is versioned because it is compared by golden tests and consumed
'by every backend. Build once, render to PNG and SVG many times. Do not
'mutate a scene after Build has returned it.
'
'Geometry is in points, origin top-left, y growing downward. Coordinates and
'sizes are rounded half-up to 0.01 pt at emission.
Sub Class_Globals
	Public Version As Int
	Public Width As Double
	Public Height As Double
	Public Ops As List
	Public Anchors As List
	'Optional plot rectangle as [x, y, w, h]; empty when not set.
	Public Plot As List
End Sub

Public Sub Initialize
	Version = ChartaVersion.SceneVersion
	Width = 0
	Height = 0
	Ops.Initialize
	Anchors.Initialize
	Plot.Initialize
End Sub

Public Sub SetSize (W As Double, H As Double)
	Width = W
	Height = H
End Sub

Public Sub SetPlot (X As Double, Y As Double, W As Double, H As Double)
	Plot.Initialize
	Plot.Add(R(X))
	Plot.Add(R(Y))
	Plot.Add(R(W))
	Plot.Add(R(H))
End Sub

Public Sub AddMove (X As Double, Y As Double) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "move"
	op.X = R(X)
	op.Y = R(Y)
	Ops.Add(op)
	Return op
End Sub

Public Sub AddLine (X1 As Double, Y1 As Double, X2 As Double, Y2 As Double, StrokeColour As String, StrokeWidth As Double, Dash As String) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "line"
	op.X = R(X1)
	op.Y = R(Y1)
	op.X2 = R(X2)
	op.Y2 = R(Y2)
	op.StrokeColour = StrokeColour
	op.StrokeWidth = StrokeWidth
	op.Dash = Dash
	Ops.Add(op)
	Return op
End Sub

'Points is a list of x,y pairs. The list is copied and each value is rounded.
Public Sub AddPolyline (Points As List, StrokeColour As String, StrokeWidth As Double, FillColour As String, Dash As String) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "polyline"
	For Each v As Double In Points
		op.Points.Add(R(v))
	Next
	op.StrokeColour = StrokeColour
	op.StrokeWidth = StrokeWidth
	op.FillColour = FillColour
	op.Dash = Dash
	Ops.Add(op)
	Return op
End Sub

Public Sub AddRect (X As Double, Y As Double, W As Double, H As Double, StrokeColour As String, StrokeWidth As Double, FillColour As String, Radius As Double) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "rect"
	op.X = R(X)
	op.Y = R(Y)
	op.Width = R(W)
	op.Height = R(H)
	op.StrokeColour = StrokeColour
	op.StrokeWidth = StrokeWidth
	op.FillColour = FillColour
	op.Radius = R(Radius)
	Ops.Add(op)
	Return op
End Sub

'Centre X,Y; radius W; start angle X2 (degrees clockwise from east); sweep
'Y2 (degrees, positive clockwise).
Public Sub AddArc (CX As Double, CY As Double, Radius As Double, StartDegrees As Double, SweepDegrees As Double, StrokeColour As String, StrokeWidth As Double, FillColour As String) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "arc"
	op.X = R(CX)
	op.Y = R(CY)
	op.Width = R(Radius)
	op.X2 = StartDegrees
	op.Y2 = SweepDegrees
	op.StrokeColour = StrokeColour
	op.StrokeWidth = StrokeWidth
	op.FillColour = FillColour
	Ops.Add(op)
	Return op
End Sub

Public Sub AddText (X As Double, Y As Double, W As Double, H As Double, Baseline As Double, Text As String, FontFamily As String, FontSize As Double, Bold As Boolean, Italic As Boolean, Align As String, Colour As String) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "text"
	op.X = R(X)
	op.Y = R(Y)
	op.Width = R(W)
	op.Height = R(H)
	op.Baseline = R(Baseline)
	op.Text = Text
	op.FontFamily = FontFamily
	op.FontSize = FontSize
	op.Bold = Bold
	op.Italic = Italic
	If Align.Length = 0 Then
		op.Align = "left"
	Else
		op.Align = Align
	End If
	op.Colour = Colour
	Ops.Add(op)
	Return op
End Sub

'ResourcePath is a normalised path; Handle is process-local and never
'serialised.
Public Sub AddImage (X As Double, Y As Double, W As Double, H As Double, ResourcePath As String, Handle As Object) As ChartaOp
	Dim op As ChartaOp
	op.Initialize
	op.OpType = "image"
	op.X = R(X)
	op.Y = R(Y)
	op.Width = R(W)
	op.Height = R(H)
	op.ResourcePath = ResourcePath
	op.Handle = Handle
	Ops.Add(op)
	Return op
End Sub

Public Sub OpCount As Int
	Return Ops.Size
End Sub

'Rounds a drawing coordinate or size half-up to 0.01 pt.
Private Sub R (Value As Double) As Double
	Return ChartaUnits.RoundTo(Value, 2)
End Sub
