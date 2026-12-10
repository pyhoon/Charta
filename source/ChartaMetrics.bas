B4J=true
Group=Layout
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Text measurement provider.
'
'The chart core asks for numbers, never for appearance. Production builds
'use platform metrics (AWT on B4J, Canvas on B4A, added in M3). Golden tests
'set UseStub = True, whose advance widths are fixed and documented, so a
'golden never depends on the fonts installed on the machine.
'
'Stub rules (v1):
'  - every non-space character advances SizePt * StubCharFactor
'  - a space advances SizePt * StubSpaceFactor
'  - bold adds BoldFactor (3%) to the whole line width
'  - line height is SizePt * LineSpacing
'  - ascent is SizePt * 0.8, descent SizePt * 0.2
'These are deliberately simple and stable, not typographically accurate.
Sub Class_Globals
	Public UseStub As Boolean
	Public PlatformAvailable As Boolean
	Public StubCharFactor As Double
	Public StubSpaceFactor As Double
	Public BoldFactor As Double
	Public LineSpacing As Double

	'B4A Paint used for platform measurement; initialized lazily.
	#If B4A
	Private mPaint As JavaObject
	#End If
End Sub

Public Sub Initialize
	UseStub = True
	PlatformAvailable = False
	StubCharFactor = 0.55
	StubSpaceFactor = 0.28
	BoldFactor = 1.03
	LineSpacing = 1.2
End Sub

Public Sub LineHeight (SizePt As Double) As Double
	Return SizePt * LineSpacing
End Sub

Public Sub MeasureLine (Text As String, Family As String, SizePt As Double, Bold As Boolean, Italic As Boolean) As Double
	If UseStub Then Return StubWidth(Text, SizePt, Bold)
	#If B4J
	Try
		Dim jo As JavaObject
		jo.InitializeStatic("b4j.example.chartametrics")
		Dim w As Double = jo.RunMethod("measure", Array(Text, Family, SizePt, Bold, Italic))
		PlatformAvailable = True
		Return w
	Catch
		PlatformAvailable = False
		Return StubWidth(Text, SizePt, Bold)
	End Try
	#Else If B4A
	Try
		EnsureB4APaint
		Dim sizeF As Float = SizePt
		mPaint.RunMethod("setTextSize", Array(sizeF))
		mPaint.RunMethod("setTypeface", Array(TypefaceForB4A(Bold, Italic)))
		Dim w As Double = mPaint.RunMethod("measureText", Array(Text))
		PlatformAvailable = True
		Return w
	Catch
		PlatformAvailable = False
		Return StubWidth(Text, SizePt, Bold)
	End Try
	#Else
	Return StubWidth(Text, SizePt, Bold)
	#End If
End Sub

'Measures and wraps a block. Explicit CR, LF and CRLF start a new line.
'Tabs are treated as spaces. Trailing whitespace is ignored for width.
'Words wider than MaxWidth are broken by character.
Public Sub MeasureBlock (Text As String, Family As String, SizePt As Double, Bold As Boolean, Italic As Boolean, MaxWidth As Double) As ChartaTextMetrics
	Dim m As ChartaTextMetrics
	m.Initialize
	m.FontKey = FontKey(Family, SizePt, Bold, Italic)
	m.LineHeight = LineHeight(SizePt)
	m.Ascent = SizePt * 0.8
	m.Descent = SizePt * 0.2
	If MaxWidth <= 0 Then MaxWidth = 1000000

	Dim paras As List = SplitParagraphs(Text)
	For Each p As String In paras
		WrapParagraph(p, SizePt, Bold, MaxWidth, m)
	Next
	m.Height = m.Lines.Size * m.LineHeight
	Return m
End Sub

Public Sub FontKey (Family As String, SizePt As Double, Bold As Boolean, Italic As Boolean) As String
	Dim style As String = "r"
	If Bold And Italic Then
		style = "bi"
	Else If Bold Then
		style = "b"
	Else If Italic Then
		style = "i"
	End If
	Return Family & "|" & ChartaUnits.FormatNumber(SizePt, 2) & "|" & style
End Sub

'---------------------------------------------------------------- private

#If B4A
Private Sub EnsureB4APaint
	If mPaint.IsInitialized Then Return
	mPaint.InitializeNewInstance("android.graphics.Paint", Null)
	mPaint.RunMethod("setAntiAlias", Array(True))
End Sub
#End If

#If B4A
'Uses the Android sans-serif family; family names are not resolved on B4A.
Private Sub TypefaceForB4A (Bold As Boolean, Italic As Boolean) As JavaObject
	Dim style As Int = 0
	If Bold Then style = style + 1
	If Italic Then style = style + 2
	Dim tf As JavaObject
	tf.InitializeStatic("android.graphics.Typeface")
	Return tf.RunMethod("create", Array("sans-serif", style))
End Sub
#End If

Private Sub StubWidth (Text As String, SizePt As Double, Bold As Boolean) As Double
	Dim w As Double = 0
	Dim i As Int = 0
	Do While i < Text.Length
		Dim c As String = Text.SubString2(i, i + 1)
		If c = " " Then
			w = w + SizePt * StubSpaceFactor
		Else If c = Chr(9) Then
			w = w + SizePt * StubSpaceFactor
		Else
			w = w + SizePt * StubCharFactor
		End If
		i = i + 1
	Loop
	If Bold Then w = w * BoldFactor
	Return w
End Sub

'Returns one entry per paragraph. A trailing newline produces a final empty
'paragraph, which becomes an empty line.
Private Sub SplitParagraphs (Text As String) As List
	Dim out As List
	out.Initialize
	Dim sb As StringBuilder
	sb.Initialize
	Dim i As Int = 0
	Do While i < Text.Length
		Dim c As String = Text.SubString2(i, i + 1)
		If c = Chr(13) Then
			If i + 1 < Text.Length Then
				If Text.SubString2(i + 1, i + 2) = Chr(10) Then i = i + 1
			End If
			out.Add(sb.ToString)
			sb.Initialize
		Else If c = Chr(10) Then
			out.Add(sb.ToString)
			sb.Initialize
		Else
			sb.Append(c)
		End If
		i = i + 1
	Loop
	out.Add(sb.ToString)
	Return out
End Sub

Private Sub SplitWords (Text As String) As List
	Dim out As List
	out.Initialize
	Dim cur As StringBuilder
	cur.Initialize
	Dim i As Int = 0
	Do While i < Text.Length
		Dim c As String = Text.SubString2(i, i + 1)
		If c = " " Or c = Chr(9) Then
			If cur.Length > 0 Then
				out.Add(cur.ToString)
				cur.Initialize
			End If
		Else
			cur.Append(c)
		End If
		i = i + 1
	Loop
	If cur.Length > 0 Then out.Add(cur.ToString)
	Return out
End Sub

Private Sub WrapParagraph (P As String, SizePt As Double, Bold As Boolean, MaxWidth As Double, M As ChartaTextMetrics)
	Dim words As List = SplitWords(P)
	If words.Size = 0 Then
		M.AddLine("", 0)
		Return
	End If

	Dim spaceW As Double = StubWidth(" ", SizePt, Bold)
	Dim cur As String = ""
	Dim curW As Double = 0

	For Each w As String In words
		Dim ww As Double = StubWidth(w, SizePt, Bold)
		If cur.Length = 0 Then
			If ww <= MaxWidth Then
				cur = w
				curW = ww
			Else
				cur = CharBreak(w, SizePt, Bold, MaxWidth, M)
				curW = StubWidth(cur, SizePt, Bold)
			End If
		Else
			If curW + spaceW + ww <= MaxWidth Then
				cur = cur & " " & w
				curW = curW + spaceW + ww
			Else
				M.AddLine(cur, curW)
				cur = ""
				curW = 0
				If ww <= MaxWidth Then
					cur = w
					curW = ww
				Else
					cur = CharBreak(w, SizePt, Bold, MaxWidth, M)
					curW = StubWidth(cur, SizePt, Bold)
				End If
			End If
		End If
	Next

	If cur.Length > 0 Then M.AddLine(cur, curW)
End Sub

'Emits complete lines while W does not fit and returns the remainder. A
'single character wider than MaxWidth is still emitted, so this always
'makes progress.
Private Sub CharBreak (W As String, SizePt As Double, Bold As Boolean, MaxWidth As Double, M As ChartaTextMetrics) As String
	Dim seg As StringBuilder
	seg.Initialize
	Dim segW As Double = 0
	Dim i As Int = 0
	Do While i < W.Length
		Dim c As String = W.SubString2(i, i + 1)
		Dim cw As Double = StubWidth(c, SizePt, Bold)
		If segW + cw > MaxWidth And seg.Length > 0 Then
			M.AddLine(seg.ToString, segW)
			seg.Initialize
			segW = 0
		End If
		seg.Append(c)
		segW = segW + cw
		i = i + 1
	Loop
	Return seg.ToString
End Sub

#If B4J
#If Java
import java.awt.*;
import java.awt.image.BufferedImage;

private static final BufferedImage metricsImage = new BufferedImage(1, 1, BufferedImage.TYPE_INT_ARGB);

public static double measure(String text, String family, double size, boolean bold, boolean italic) {
    int style = (bold ? Font.BOLD : 0) | (italic ? Font.ITALIC : 0);
    String fam = (family == null || family.length() == 0) ? "SansSerif" : family;
    Font f = new Font(fam, style, 1).deriveFont((float) size);
    Graphics2D g = metricsImage.createGraphics();
    try {
        g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        return g.getFontMetrics(f).stringWidth(text);
    } finally {
        g.dispose();
    }
}
#End If
#End If
