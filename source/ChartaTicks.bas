B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'Deterministic tick selection.
'
'Linear and logarithmic axes use the 1 / 2 / 2.5 / 5 / 10 step grid. Labels
'are produced by ChartaNumberFormat with the pattern supplied by the caller,
'never by a locale-aware formatter.
'
'Category axes use the labels themselves and integer values 0..n-1.

Sub Process_Globals

End Sub

Public Sub ForLinear (MinV As Double, MaxV As Double, TargetCount As Int, Pattern As String) As ChartaTickSet
	Dim ts As ChartaTickSet
	ts.Initialize
	If TargetCount < 2 Then TargetCount = 5
	If MaxV <= MinV Then MaxV = MinV + 1

	Dim tickStep As Double = NiceStep((MaxV - MinV) / TargetCount)
	If tickStep <= 0 Then tickStep = 1

	Dim k As Int = Ceil(MinV / tickStep - 0.0000001)
	Dim kEnd As Int = Floor(MaxV / tickStep + 0.0000001)
	If kEnd - k < 1 Then kEnd = k + 1
	If kEnd - k > 500 Then kEnd = k + 500

	Dim i As Int
	For i = k To kEnd
		Dim v As Double = ChartaUnits.RoundTo(i * tickStep, 6)
		ts.Add(v, ChartaNumberFormat.Format(v, Pattern))
	Next
	ts.StepSize = tickStep
	ts.MinValue = ChartaUnits.RoundTo(k * tickStep, 6)
	ts.MaxValue = ChartaUnits.RoundTo(kEnd * tickStep, 6)
	Return ts
End Sub

Public Sub ForLog (MinV As Double, MaxV As Double, Pattern As String) As ChartaTickSet
	Dim ts As ChartaTickSet
	ts.Initialize
	If MinV <= 0 Then MinV = 0.001
	If MaxV <= MinV Then MaxV = MinV * 10

	Dim e0 As Int = Floor(Logarithm(MinV, 10)) - 1
	Dim e1 As Int = Ceil(Logarithm(MaxV, 10)) + 1
	Dim mults() As Double = Array As Double(1, 2, 5)
	Dim e As Int
	For e = e0 To e1
		Dim decade As Double = Power(10, e)
		For Each m As Double In mults
			Dim v As Double = m * decade
			If v >= MinV - 0.0000001 And v <= MaxV + 0.0000001 Then
				ts.Add(ChartaUnits.RoundTo(v, 6), ChartaNumberFormat.Format(v, Pattern))
			End If
		Next
	Next

	If ts.Count = 0 Then
		ts.Add(MinV, ChartaNumberFormat.Format(MinV, Pattern))
		ts.Add(MaxV, ChartaNumberFormat.Format(MaxV, Pattern))
	End If
	ts.StepSize = 0
	ts.MinValue = MinV
	ts.MaxValue = MaxV
	Return ts
End Sub

Public Sub ForCategory (Categories As List) As ChartaTickSet
	Dim ts As ChartaTickSet
	ts.Initialize
	Dim i As Int = 0
	For Each s As String In Categories
		ts.Add(i, s)
		i = i + 1
	Next
	ts.StepSize = 1
	ts.MinValue = 0
	ts.MaxValue = Max(0, Categories.Size - 1)
	Return ts
End Sub

'Rounds a raw step up to the next 1 / 2 / 2.5 / 5 / 10 value in the same
'decade. Returns 1 for a non-positive input.
Public Sub NiceStep (RawStep As Double) As Double
	If RawStep <= 0 Then Return 1
	Dim exponent As Int = Floor(Logarithm(RawStep, 10))
	Dim base As Double = Power(10, exponent)
	Dim f As Double = RawStep / base
	Dim n As Double
	If f <= 1 Then
		n = 1
	Else If f <= 2 Then
		n = 2
	Else If f <= 2.5 Then
		n = 2.5
	Else If f <= 5 Then
		n = 5
	Else
		n = 10
	End If
	Return n * base
End Sub
