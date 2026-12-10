B4J=true
Group=Export
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'Repot Level-1 bridge.
'
'Charta stays independent of Repot: this module only renders a scene to a PNG
'resource in a folder. The .repot template references that file with an
'<image> element, so Repot keeps ownership of layout, pagination and export.
'
'Workflow:
'  1. Build a ChartaChart (set Metrics.UseStub = False for real text).
'  2. Call RenderResource with the template's resource folder.
'  3. Reference the returned name in the template's image element.
'
'On B4A the template folder is usually read-only (File.DirAssets). Render
'into a writable cache folder and load the template with LoadTemplateText and
'that folder as BaseDir, or copy the template to the writable folder first.

Sub Process_Globals

End Sub

'Builds the chart, renders it and returns the resource file name. Returns an
'empty string when the chart has errors or the PNG cannot be written.
Public Sub RenderResource (Chart As ChartaChart, Dpi As Double, Dir As String, Name As String) As String
	If Chart = Null Then Return ""
	Dim scene As ChartaScene = Chart.Build
	If Chart.Errors.HasErrors Then Return ""
	Return RenderSceneResource(scene, Dpi, Dir, Name)
End Sub

'Renders an already-built scene and returns the resource file name. Name is
'given ".png" when it has no extension. Returns an empty string on failure.
Public Sub RenderSceneResource (Scene As ChartaScene, Dpi As Double, Dir As String, Name As String) As String
	If Scene = Null Then Return ""
	If Scene.OpCount = 0 Then Return ""
	If Dir.Length = 0 Then Return ""

	Dim resource As String = Name
	If resource.Length = 0 Then resource = "chart.png"
	If resource.ToLowerCase.EndsWith(".png") = False Then resource = resource & ".png"
	If ChartaPng.RenderToFile(Scene, Dpi, Dir, resource) = False Then Return ""
	Return resource
End Sub
