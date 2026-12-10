B4J=true
Group=Core
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'One structured diagnostic. Codes are stable strings; see docs/errors.md
'(added when the error registry exists).
Sub Class_Globals
	Public Severity As String
	Public Code As String
	Public Message As String
	Public Path As String
	Public Hint As String
End Sub

Public Sub Initialize (Severity1 As String, Code1 As String, Message1 As String)
	Severity = Severity1
	Code = Code1
	Message = Message1
	Path = ""
	Hint = ""
End Sub

Public Sub ToText As String
	Dim s As String = Severity & " " & Code
	If Path.Length > 0 Then s = s & " " & Path
	Return s & ": " & Message
End Sub
