B4J=true
Group=Tests
ModulesStructureVersion=1
Type=Class
Version=10.7
@EndOfDesignText@
'Builds a ChartaChart from a fixture spec.json. This is test tooling, not
'part of the library: the public API stays B4X code-first.
'
'Spec keys (all optional except series):
'  type, width, height, title, subtitle, valueFormat,
'  showLegend, showGrid, autoScale, minValue, maxValue, margin,
'  palette: [colour, ...]
'  categories: [label, ...]
'  series: [{ name, colour, values: [number, ...] }, ...]
'  expectError, expectWarning: diagnostic code the harness should find
Sub Class_Globals
	Public Spec As Map
	Public ExpectError As String
	Public ExpectWarning As String
	Public ErrorMessage As String
End Sub

Public Sub Initialize
	Spec.Initialize
	ExpectError = ""
	ExpectWarning = ""
	ErrorMessage = ""
End Sub

Public Sub LoadFile (Dir As String, FileName As String) As Boolean
	ErrorMessage = ""
	Spec.Initialize
	Try
		Dim txt As String = File.ReadString(Dir, FileName)
		Dim parser As JSONParser
		parser.Initialize(txt)
		Dim o As Object = parser.NextObject
		If o Is Map Then
			Spec = o
			ExpectError = Str(Spec, "expectError")
			ExpectWarning = Str(Spec, "expectWarning")
			Return True
		Else
			ErrorMessage = "spec must be a JSON object"
		End If
	Catch
		ErrorMessage = "parse error: " & LastException.Message
	End Try
	Return False
End Sub

Public Sub BuildChart As ChartaChart
	Dim c As ChartaChart
	c.Initialize
	'Goldens must not depend on installed fonts.
	c.Metrics.UseStub = True

	Dim t As String = Str(Spec, "type")
	If t.Length > 0 Then c.ChartType = t
	c.Width = NumOr(Spec, "width", 480)
	c.Height = NumOr(Spec, "height", 240)
	c.Title = Str(Spec, "title")
	c.Subtitle = Str(Spec, "subtitle")
	Dim vf As String = Str(Spec, "valueFormat")
	If vf.Length > 0 Then c.ValueFormat = vf
	c.ShowLegend = BoolOr(Spec, "showLegend", True)
	c.ShowGrid = BoolOr(Spec, "showGrid", True)
	c.AutoScale = BoolOr(Spec, "autoScale", True)
	If Spec.ContainsKey("minValue") Then c.MinValue = NumOr(Spec, "minValue", 0)
	If Spec.ContainsKey("maxValue") Then c.MaxValue = NumOr(Spec, "maxValue", 1)
	If Spec.ContainsKey("margin") Then c.Margin = NumOr(Spec, "margin", 12)

	Dim cats As Object = Spec.GetDefault("categories", Null)
	If cats Is List Then
		Dim cl As List = cats
		c.SetCategories(cl)
	End If

	Dim pal As Object = Spec.GetDefault("palette", Null)
	If pal Is List Then
		Dim pl As List = pal
		c.Palette.Initialize
		For Each p As String In pl
			c.Palette.Add(p)
		Next
	End If

	Dim ser As Object = Spec.GetDefault("series", Null)
	If ser Is List Then
		Dim sl As List = ser
		For Each sm As Map In sl
			Dim vals As List = ListOf(sm, "values")
			Dim s As ChartaSeries = c.AddSeries(Str(sm, "name"), vals)
			Dim col As String = Str(sm, "colour")
			If col.Length > 0 Then s.Colour = col
		Next
	End If

	Return c
End Sub

'---------------------------------------------------------------- helpers

Private Sub Str (M As Map, Key As String) As String
	If M.ContainsKey(Key) = False Then Return ""
	Dim o As Object = M.Get(Key)
	If o = Null Then Return ""
	Return o
End Sub

Private Sub NumOr (M As Map, Key As String, Default As Double) As Double
	If M.ContainsKey(Key) = False Then Return Default
	Dim o As Object = M.Get(Key)
	If o = Null Then Return Default
	If IsNumber(o) = False Then Return Default
	Return o
End Sub

Private Sub BoolOr (M As Map, Key As String, Default As Boolean) As Boolean
	If M.ContainsKey(Key) = False Then Return Default
	Dim o As Object = M.Get(Key)
	If o Is Boolean Then Return o
	Return Default
End Sub

Private Sub ListOf (M As Map, Key As String) As List
	Dim out As List
	out.Initialize
	If M.ContainsKey(Key) = False Then Return out
	Dim o As Object = M.Get(Key)
	If o Is List Then Return o
	Return out
End Sub
