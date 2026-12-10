B4J=true
Group=Core
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'Charta unit conversion and deterministic number formatting.
'
'Internal geometry is always points (1/72 inch). Raster backends take an
'explicit DPI; there is no ambient screen assumption. Rounding is half-up to
'0.01 pt at scene emission, matching docs/decisions/0002-scene-contract.md.
'
'FormatNumber and AddGrouping are locale-free: they always use an invariant
'dot and a comma group separator.

Sub Process_Globals
	Public LastUnitError As String
End Sub

Public Sub ResetUnitError
	LastUnitError = ""
End Sub

Public Sub Points (Value As Double) As Double
	Return Value
End Sub

Public Sub Millimetres (Value As Double) As Double
	Return Value * 72.0 / 25.4
End Sub

Public Sub Centimetres (Value As Double) As Double
	Return Value * 72.0 / 2.54
End Sub

Public Sub Inches (Value As Double) As Double
	Return Value * 72.0
End Sub

'Converts pixels to points at an explicit DPI. Returns 0 and sets
'LastUnitError when the DPI is missing.
Public Sub Pixels (Value As Double, Dpi As Double) As Double
	ResetUnitError
	If Dpi <= 0 Then
		LastUnitError = "pixel lengths require an explicit dpi"
		Return 0
	End If
	Return Value * 72.0 / Dpi
End Sub

'Rounds half-up to a fixed number of decimals. Negative values round away
'from zero at the half. Decimal places are clamped to 0..6.
Public Sub RoundTo (Value As Double, Decimals As Int) As Double
	If Decimals < 0 Then Decimals = 0
	If Decimals > 6 Then Decimals = 6
	Dim scale As Double = 1
	Dim k As Int
	For k = 1 To Decimals
		scale = scale * 10
	Next
	Dim scaled As Long = Round(Abs(Value) * scale)
	Dim result As Double = scaled / scale
	If Value < 0 Then result = -result
	Return result
End Sub

'Formats with an invariant dot and exactly Decimals fraction digits.
'Used for goldens and diagnostics so output never depends on a locale.
Public Sub FormatNumber (Value As Double, Decimals As Int) As String
	If Decimals < 0 Then Decimals = 0
	If Decimals > 6 Then Decimals = 6

	Dim negative As Boolean = Value < 0
	Dim a As Double = Abs(Value)
	Dim scale As Long = 1
	Dim k As Int
	For k = 1 To Decimals
		scale = scale * 10
	Next
	Dim scaled As Long = Round(a * scale)
	Dim whole As Long = Floor(scaled / scale)
	Dim frac As Long = scaled - whole * scale

	Dim s As String = whole
	If Decimals > 0 Then
		Dim fs As String = frac
		Do While fs.Length < Decimals
			fs = "0" & fs
		Loop
		s = s & "." & fs
	End If
	If negative And scaled <> 0 Then s = "-" & s
	Return s
End Sub

'Inserts comma separators in the integer part of an invariant number string;
'the fraction part (if any) is returned unchanged.
Public Sub AddGrouping (s As String) As String
	Dim dot As Int = s.IndexOf(".")
	Dim intPart As String
	Dim fracPart As String
	If dot >= 0 Then
		intPart = s.SubString2(0, dot)
		fracPart = s.SubString(dot)
	Else
		intPart = s
		fracPart = ""
	End If
	Dim negative As Boolean = intPart.StartsWith("-")
	If negative Then intPart = intPart.SubString(1)
	Dim out As StringBuilder
	out.Initialize
	Dim i As Int = intPart.Length - 1
	Dim count As Int = 0
	Do While i >= 0
		If count > 0 And count Mod 3 = 0 Then out.Insert(0, ",")
		out.Insert(0, intPart.SubString2(i, i + 1))
		count = count + 1
		i = i - 1
	Loop
	If negative Then out.Insert(0, "-")
	Return out.ToString & fracPart
End Sub

'Pixel size for a point size at an explicit DPI, rounded half-up to whole
'pixels. A 100 x 50 pt chart at 144 dpi is 200 x 100 px.
Public Sub PointsToPixels (Pt As Double, Dpi As Double) As Int
	If Dpi <= 0 Then Dpi = 72
	Return Round(Pt / 72.0 * Dpi)
End Sub
