B4J=true
Group=Core
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'One named data series. Values are typed Doubles in the order supplied by the
'host; the chart decides how they map to the x axis.
Sub Class_Globals
	Public Name As String
	Public Colour As String
	Public Values As List
	'Optional per-series value format; empty uses the chart default.
	Public LabelPattern As String
End Sub

Public Sub Initialize (Name1 As String, Colour1 As String)
	Name = Name1
	Colour = Colour1
	Values.Initialize
	LabelPattern = ""
End Sub

Public Sub AddValue (Value As Double)
	Values.Add(Value)
End Sub

Public Sub AddValues (Items As List)
	For Each v As Double In Items
		Values.Add(v)
	Next
End Sub

Public Sub Count As Int
	Return Values.Size
End Sub
