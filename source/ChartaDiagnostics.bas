B4J=true
Group=Core
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Ordered diagnostic collection returned by validation and layout.
'Build fails as a whole when ErrorCount > 0; the caller never renders a
'partially correct chart.
Sub Class_Globals
	Public Items As List
End Sub

Public Sub Initialize
	Items.Initialize
End Sub

Public Sub AddError (Code As String, Message As String, Path As String)
	AddOne("error", Code, Message, Path)
End Sub

Public Sub AddWarning (Code As String, Message As String, Path As String)
	AddOne("warning", Code, Message, Path)
End Sub

Private Sub AddOne (Severity As String, Code As String, Message As String, Path As String)
	Dim d As ChartaDiagnostic
	d.Initialize(Severity, Code, Message)
	d.Path = Path
	Items.Add(d)
End Sub

Public Sub ErrorCount As Int
	Dim n As Int = 0
	For Each d As ChartaDiagnostic In Items
		If d.Severity = "error" Then n = n + 1
	Next
	Return n
End Sub

Public Sub WarningCount As Int
	Dim n As Int = 0
	For Each d As ChartaDiagnostic In Items
		If d.Severity = "warning" Then n = n + 1
	Next
	Return n
End Sub

Public Sub HasErrors As Boolean
	Return ErrorCount > 0
End Sub

Public Sub Errors As List
	Dim out As List
	out.Initialize
	For Each d As ChartaDiagnostic In Items
		If d.Severity = "error" Then out.Add(d)
	Next
	Return out
End Sub

Public Sub Warnings As List
	Dim out As List
	out.Initialize
	For Each d As ChartaDiagnostic In Items
		If d.Severity = "warning" Then out.Add(d)
	Next
	Return out
End Sub

Public Sub ToLines As List
	Dim out As List
	out.Initialize
	For Each d As ChartaDiagnostic In Items
		out.Add(d.ToText)
	Next
	Return out
End Sub
