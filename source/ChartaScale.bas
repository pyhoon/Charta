B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Maps a data value to a normalised 0..1 position.
'
'Kinds:
'  linear    ordinary numeric range
'  log       positive numeric range; values <= 0 clamp to 0
'  category  ordered labels; an index maps to the band or point position
'
'Reverse flips the ratio. A zero span returns 0.5 so callers never divide by
'zero. No clock, locale or DPI is consulted.
Sub Class_Globals
	Public Kind As String
	Public MinValue As Double
	Public MaxValue As Double
	Public Reverse As Boolean
	Public Categories As List
	Public LastError As String
End Sub

Public Sub Initialize
	Kind = "linear"
	MinValue = 0
	MaxValue = 1
	Reverse = False
	Categories.Initialize
	LastError = ""
End Sub

Public Sub SetLinear (MinV As Double, MaxV As Double)
	LastError = ""
	Kind = "linear"
	MinValue = MinV
	MaxValue = MaxV
	If MaxValue <= MinValue Then MaxValue = MinValue + 1
End Sub

Public Sub SetLog (MinV As Double, MaxV As Double)
	LastError = ""
	If MinV <= 0 Or MaxV <= 0 Then
		LastError = "log scale requires positive bounds"
		SetLinear(0, 1)
		Return
	End If
	Kind = "log"
	MinValue = MinV
	MaxValue = MaxV
	If MaxValue <= MinValue Then MaxValue = MinValue * 10
End Sub

'Copies the labels. Index 0..Size-1 maps across the axis.
Public Sub SetCategory (Items As List)
	LastError = ""
	Kind = "category"
	Categories.Initialize
	For Each s As String In Items
		Categories.Add(s)
	Next
	MinValue = 0
	MaxValue = Categories.Size - 1
	If MaxValue < 0 Then MaxValue = 0
End Sub

Public Sub CategoryCount As Int
	Return Categories.Size
End Sub

'Point position for a category index: 0 at the first label, 1 at the last.
'Use CategoryBandRatio for bar charts, where labels are band centres.
Public Sub ValueToRatio (V As Double) As Double
	Dim r As Double
	Select Case Kind
		Case "log"
			If V <= 0 Or MinValue <= 0 Then
				r = 0
			Else
				Dim denom As Double = Logarithm(MaxValue, 10) - Logarithm(MinValue, 10)
				If denom = 0 Then
					r = 0.5
				Else
					r = (Logarithm(V, 10) - Logarithm(MinValue, 10)) / denom
				End If
			End If
		Case "category"
			If Categories.Size <= 1 Then
				r = 0.5
			Else
				r = V / (Categories.Size - 1)
			End If
		Case Else
			Dim range As Double = MaxValue - MinValue
			If range = 0 Then
				r = 0.5
			Else
				r = (V - MinValue) / range
			End If
	End Select
	If Reverse Then r = 1 - r
	Return r
End Sub

'Band centre for a category index: (index + 0.5) / count.
Public Sub CategoryBandRatio (Index As Int) As Double
	If Categories.Size = 0 Then Return 0.5
	Dim r As Double = (Index + 0.5) / Categories.Size
	If Reverse Then r = 1 - r
	Return r
End Sub

Public Sub RatioToValue (Ratio As Double) As Double
	Dim r As Double = Ratio
	If Reverse Then r = 1 - r
	Select Case Kind
		Case "log"
			If MinValue <= 0 Then Return MinValue
			Return MinValue * Power(MaxValue / MinValue, r)
		Case "category"
			If Categories.Size <= 1 Then Return 0
			Return r * (Categories.Size - 1)
		Case Else
			Return MinValue + r * (MaxValue - MinValue)
	End Select
End Sub

Public Sub Span As Double
	Return MaxValue - MinValue
End Sub
