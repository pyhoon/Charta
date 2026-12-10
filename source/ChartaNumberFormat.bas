B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'Explicit, locale-free number formatting for tick and value labels.
'
'Supported pattern features:
'  0 and #      digit placeholders (the count after "." sets decimals)
'  ,            thousands grouping
'  %            multiply by 100 and append a percent sign
'  ;            negative section, for example "0.00;(0.00)"
'  any other    literal prefix/suffix, for example "$#,##0.00" or "0 kg"
'
'An empty pattern means "0.###". There is no exponent and no locale lookup.
'This is deliberately a small subset: charts label axes, they do not format
'currency according to a user's regional settings.

Sub Process_Globals

End Sub

Public Sub Format (Value As Double, Pattern As String) As String
	Dim pat As String = Pattern
	If pat.Length = 0 Then pat = "0.###"

	Dim negPat As String = ""
	Dim semi As Int = pat.IndexOf(";")
	If semi >= 0 Then
		negPat = pat.SubString(semi + 1)
		pat = pat.SubString2(0, semi)
	End If
	If Value < 0 And negPat.Length > 0 Then
		Return Format(Abs(Value), negPat)
	End If

	Dim first As Int = FirstPlaceholder(pat)
	Dim last As Int = LastPlaceholder(pat)
	Dim numericPart As String = pat
	If first >= 0 And last >= first Then numericPart = pat.SubString2(first, last + 1)

	Dim percent As Boolean = pat.IndexOf("%") >= 0
	Dim grouping As Boolean = numericPart.IndexOf(",") >= 0
	Dim decimals As Int = CountDecimals(pat)
	Dim required As Int = RequiredDecimals(pat)

	Dim prefix As String = ""
	If first > 0 Then prefix = pat.SubString2(0, first)
	Dim suffix As String = ""
	If last >= 0 And last < pat.Length - 1 Then suffix = pat.SubString(last + 1)

	Dim v As Double = Value
	If percent Then v = v * 100
	Dim negative As Boolean = v < 0
	Dim s As String = ChartaUnits.FormatNumber(Abs(v), decimals)
	'Trailing optional (hash) digits are removed; required (zero) digits stay.
	If decimals > required Then
		Dim remaining As Int = decimals
		Do While remaining > required And s.EndsWith("0")
			s = s.SubString2(0, s.Length - 1)
			remaining = remaining - 1
		Loop
		If s.EndsWith(".") Then s = s.SubString2(0, s.Length - 1)
	End If
	If grouping Then s = ChartaUnits.AddGrouping(s)
	If negative Then
		Return "-" & prefix & s & suffix
	Else
		Return prefix & s & suffix
	End If
End Sub

Private Sub CountDecimals (pat As String) As Int
	Dim dot As Int = pat.IndexOf(".")
	If dot < 0 Then Return 0
	Dim n As Int = 0
	Dim i As Int = dot + 1
	Do While i < pat.Length
		Dim c As String = pat.SubString2(i, i + 1)
		If c = "0" Or c = "#" Then
			n = n + 1
		Else
			Exit
		End If
		i = i + 1
	Loop
	Return n
End Sub

'Number of digits that must always be shown (zeros after the dot). Hashes
'after the dot are optional and are trimmed when they are trailing zeros.
Private Sub RequiredDecimals (pat As String) As Int
	Dim dot As Int = pat.IndexOf(".")
	If dot < 0 Then Return 0
	Dim n As Int = 0
	Dim i As Int = dot + 1
	Do While i < pat.Length
		Dim c As String = pat.SubString2(i, i + 1)
		If c = "0" Then
			n = n + 1
		Else If c = "#" Then
			' optional digit
		Else
			Exit
		End If
		i = i + 1
	Loop
	Return n
End Sub

Private Sub FirstPlaceholder (pat As String) As Int
	Dim i As Int = 0
	Do While i < pat.Length
		Dim c As String = pat.SubString2(i, i + 1)
		If c = "0" Or c = "#" Then Return i
		i = i + 1
	Loop
	Return -1
End Sub

Private Sub LastPlaceholder (pat As String) As Int
	Dim i As Int = pat.Length - 1
	Do While i >= 0
		Dim c As String = pat.SubString2(i, i + 1)
		If c = "0" Or c = "#" Then Return i
		i = i - 1
	Loop
	Return -1
End Sub
