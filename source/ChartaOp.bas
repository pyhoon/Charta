B4J=true
Group=Render
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'One flat drawing operation in a scene.
'
'OpType selects the meaning; unused fields keep their initial values. A flat
'class is used because B4X has no stable interface mechanism at this boundary
'and a canonical writer can serialise it without reflection. See
'docs/decisions/0002-scene-contract.md.
'
'Field mapping for the less obvious types:
'  polyline  Points holds flat x,y pairs
'  arc       X,Y centre; W radius; X2 start degrees; Y2 sweep degrees
'  image     ResourcePath plus a process-local Handle (never serialised)
Sub Class_Globals
	Public OpType As String

	Public X As Double
	Public Y As Double
	Public X2 As Double
	Public Y2 As Double
	Public Width As Double
	Public Height As Double
	Public Baseline As Double

	Public Points As List

	Public StrokeColour As String
	Public FillColour As String
	Public StrokeWidth As Double
	Public Dash As String
	Public Radius As Double

	Public Text As String
	Public FontFamily As String
	Public FontSize As Double
	Public Bold As Boolean
	Public Italic As Boolean
	Public Underline As Boolean
	Public Align As String
	Public Colour As String

	Public ResourcePath As String
	Public Handle As Object
End Sub

Public Sub Initialize
	OpType = ""
	X = 0
	Y = 0
	X2 = 0
	Y2 = 0
	Width = 0
	Height = 0
	Baseline = 0
	Points.Initialize
	StrokeColour = ""
	FillColour = ""
	StrokeWidth = 0
	Dash = ""
	Radius = 0
	Text = ""
	FontFamily = ""
	FontSize = 0
	Bold = False
	Italic = False
	Underline = False
	Align = ""
	Colour = ""
	ResourcePath = ""
	Handle = Null
End Sub
