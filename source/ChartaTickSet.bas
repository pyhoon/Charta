B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'A resolved set of axis ticks. Values are numeric; Labels are already
'formatted and must be drawn verbatim.
Sub Class_Globals
	Public Values As List
	Public Labels As List
	Public StepSize As Double
	Public MinValue As Double
	Public MaxValue As Double
End Sub

Public Sub Initialize
	Values.Initialize
	Labels.Initialize
	StepSize = 0
	MinValue = 0
	MaxValue = 0
End Sub

Public Sub Add (Value As Double, Label As String)
	Values.Add(Value)
	Labels.Add(Label)
End Sub

Public Sub Count As Int
	Return Values.Size
End Sub
