B4J=true
Group=Export
ModulesStructureVersion=1
Type=Code
Version=10.7
@EndOfDesignText@
'PNG backend for Charta scenes.
'
'B4J uses AWT Java2D through inline Java. It is headless: no JavaFX, no
'window, no display. The Graphics2D is scaled by Dpi/72, so every scene
'coordinate and font size stays in points and the backing image carries the
'pixel dimensions for the requested DPI.
'
'B4A uses the Android Canvas on a mutable bitmap. Text sizes are divided by
'the device scale because Canvas.DrawText applies density scaling itself;
'geometry is multiplied by Dpi/72. The B4A path is provisional until the
'emulator smoke test lands (M3 follow-up).
'
'Both paths draw the scene as-is: they never re-measure, re-scale values or
're-evaluate the chart. An empty scene produces an empty/transparent image.
'
'Threading: B4J keeps the AWT image in static fields, so render one scene at
'a time per process. The same restriction applies to the B4A temp file.

Sub Process_Globals
	#If B4A
	Private Const TEMP_PNG As String = "charta_render_tmp.png"
	#End If
End Sub

'Renders the scene to PNG bytes at an explicit DPI. Dpi <= 0 means 72.
Public Sub Render (Scene As ChartaScene, Dpi As Double) As Byte()
	If Dpi <= 0 Then Dpi = 72
	#If B4J
	Dim jo As JavaObject
	jo.InitializeStatic("b4j.example.chartapng")
	jo.RunMethod("begin", Array(Scene.Width, Scene.Height, Dpi))
	EmitOps(jo, Scene)
	Dim out() As Byte = jo.RunMethod("endBytes", Null)
	Return out
	#Else If B4A
	Return RenderB4A(Scene, Dpi)
	#Else
	Dim empty(0) As Byte
	Return empty
	#End If
End Sub

'Renders the scene to Dir/FileName. Returns False when the write fails.
Public Sub RenderToFile (Scene As ChartaScene, Dpi As Double, Dir As String, FileName As String) As Boolean
	If Dpi <= 0 Then Dpi = 72
	#If B4J
	Try
		Dim jo As JavaObject
		jo.InitializeStatic("b4j.example.chartapng")
		jo.RunMethod("begin", Array(Scene.Width, Scene.Height, Dpi))
		EmitOps(jo, Scene)
		Dim ok As Boolean = jo.RunMethod("endFile", Array(File.Combine(Dir, FileName)))
		Return ok
	Catch
		Return False
	End Try
	#Else If B4A
	Try
		Dim data() As Byte = RenderB4A(Scene, Dpi)
		If data.Length = 0 Then Return False
		File.WriteBytes(Dir, FileName, data)
		Return True
	Catch
		Return False
	End Try
	#Else
	Return False
	#End If
End Sub

#If B4J
Private Sub EmitOps (jo As JavaObject, Scene As ChartaScene)
	For Each op As ChartaOp In Scene.Ops
		Select Case op.OpType
			Case "rect"
				jo.RunMethod("rect", Array(op.X, op.Y, op.Width, op.Height, op.StrokeColour, op.StrokeWidth, op.FillColour))
			Case "line"
				jo.RunMethod("line", Array(op.X, op.Y, op.X2, op.Y2, op.StrokeColour, op.StrokeWidth, op.Dash))
			Case "polyline"
				jo.RunMethod("polyline", Array(ToDoubles(op.Points), op.StrokeColour, op.StrokeWidth, op.FillColour, op.Dash))
			Case "arc"
				jo.RunMethod("arc", Array(op.X, op.Y, op.Width, op.X2, op.Y2, op.StrokeColour, op.StrokeWidth, op.FillColour))
			Case "text"
				jo.RunMethod("text", Array(op.Text, op.X, op.Y, op.FontFamily, op.FontSize, op.Bold, op.Italic, op.Baseline, op.Colour))
		End Select
	Next
End Sub

Private Sub ToDoubles (L As List) As Double()
	Dim a(L.Size) As Double
	Dim i As Int
	For i = 0 To L.Size - 1
		a(i) = L.Get(i)
	Next
	Return a
End Sub
#End If

#If B4A
Private Sub RenderB4A (Scene As ChartaScene, Dpi As Double) As Byte()
	Dim pxW As Int = ChartaUnits.PointsToPixels(Scene.Width, Dpi)
	Dim pxH As Int = ChartaUnits.PointsToPixels(Scene.Height, Dpi)
	If pxW < 1 Then pxW = 1
	If pxH < 1 Then pxH = 1

	Dim bmp As Bitmap
	bmp.InitializeMutable(pxW, pxH)
	Dim cvs As Canvas
	cvs.Initialize2(bmp)
	cvs.AntiAlias = True
	EmitOpsB4A(cvs, Scene, Dpi / 72.0)

	Dim out As OutputStream = File.OpenOutput(File.DirInternal, TEMP_PNG, False)
	bmp.WriteToStream(out, 100, "PNG")
	out.Close
	Dim data() As Byte = File.ReadBytes(File.DirInternal, TEMP_PNG)
	File.Delete(File.DirInternal, TEMP_PNG)
	Return data
End Sub

Private Sub EmitOpsB4A (cvs As Canvas, Scene As ChartaScene, F As Double)
	Dim dens As Double = GetDeviceLayoutValues.Scale
	If dens <= 0 Then dens = 1

	For Each op As ChartaOp In Scene.Ops
		Select Case op.OpType
			Case "rect"
				Dim left As Int = Round(op.X * F)
				Dim top As Int = Round(op.Y * F)
				Dim right As Int = Round((op.X + op.Width) * F)
				Dim bottom As Int = Round((op.Y + op.Height) * F)
				If right < left Then
					Dim t As Int = left
					left = right
					right = t
				End If
				If bottom < top Then
					Dim t2 As Int = top
					top = bottom
					bottom = t2
				End If
				Dim r As Rect
				r.Initialize(left, top, right, bottom)
				If op.FillColour.Length > 0 Then cvs.DrawRect(r, Colour(op.FillColour), True, 0)
				If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
					cvs.DrawRect(r, Colour(op.StrokeColour), False, Max(1, op.StrokeWidth * F))
				End If
			Case "line"
				If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
					cvs.DrawLine(op.X * F, op.Y * F, op.X2 * F, op.Y2 * F, Colour(op.StrokeColour), Max(1, op.StrokeWidth * F))
				End If
			Case "polyline"
				DrawPolylineB4A(cvs, op, F)
			Case "arc"
				DrawArcB4A(cvs, op, F)
			Case "text"
				DrawTextB4A(cvs, op, F, dens)
		End Select
	Next
End Sub

Private Sub DrawPolylineB4A (cvs As Canvas, op As ChartaOp, F As Double)
	If op.Points.Size < 4 Then Return
	Dim p As Path
	Dim i As Int = 0
	Dim first As Boolean = True
	Dim firstX As Double = 0
	Dim firstY As Double = 0
	Do While i < op.Points.Size
		Dim x As Double = op.Points.Get(i) * F
		Dim y As Double = op.Points.Get(i + 1) * F
		If first Then
			p.Initialize(x, y)
			firstX = x
			firstY = y
			first = False
		Else
			p.LineTo(x, y)
		End If
		i = i + 2
	Loop
	If op.FillColour.Length > 0 Then
		p.LineTo(firstX, firstY)
		cvs.DrawPath(p, Colour(op.FillColour), True, 0)
	End If
	If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
		cvs.DrawPath(p, Colour(op.StrokeColour), False, Max(1, op.StrokeWidth * F))
	End If
End Sub

'Android Canvas has no pie/arc primitive here, so the slice is approximated
'with a polygon in 2 degree steps. Full circles use DrawCircle.
Private Sub DrawArcB4A (cvs As Canvas, op As ChartaOp, F As Double)
	Dim cx As Double = op.X * F
	Dim cy As Double = op.Y * F
	Dim radius As Double = op.Width * F
	If radius <= 0 Then Return
	Dim sweep As Double = op.Y2
	If Abs(sweep) < 0.01 Then Return
	Dim strokeW As Double = Max(1, op.StrokeWidth * F)

	If Abs(sweep) >= 359.9 Then
		If op.FillColour.Length > 0 Then cvs.DrawCircle(cx, cy, radius, Colour(op.FillColour), True, 0)
		If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then cvs.DrawCircle(cx, cy, radius, Colour(op.StrokeColour), False, strokeW)
		Return
	End If

	Dim steps As Int = Max(8, Ceil(Abs(sweep) / 2))
	Dim p As Path
	Dim filled As Boolean = op.FillColour.Length > 0
	Dim startRad As Double = op.X2
	If filled Then
		p.Initialize(cx, cy)
		p.LineTo(cx + radius * CosD(startRad), cy + radius * SinD(startRad))
	Else
		p.Initialize(cx + radius * CosD(startRad), cy + radius * SinD(startRad))
	End If
	Dim k As Int
	For k = 1 To steps
		Dim ang As Double = startRad + sweep * k / steps
		p.LineTo(cx + radius * CosD(ang), cy + radius * SinD(ang))
	Next
	If filled Then p.LineTo(cx, cy)
	If filled Then cvs.DrawPath(p, Colour(op.FillColour), True, 0)
	If op.StrokeColour.Length > 0 And op.StrokeWidth > 0 Then
		cvs.DrawPath(p, Colour(op.StrokeColour), False, strokeW)
	End If
End Sub

Private Sub DrawTextB4A (cvs As Canvas, op As ChartaOp, F As Double, Den As Double)
	If op.Text.Length = 0 Then Return
	Dim sizePx As Double = op.FontSize * F / Den
	Dim baseline As Double = (op.Y + op.Baseline) * F
	cvs.DrawText(op.Text, op.X * F, baseline, TypefaceForB4A(op.Bold, op.Italic), sizePx, Colour(op.Colour), AlignB4A(op.Align))
End Sub

Private Sub TypefaceForB4A (Bold As Boolean, Italic As Boolean) As Typeface
	Dim style As Int = 0
	If Bold Then style = style + 1
	If Italic Then style = style + 2
	If style = 0 Then Return Typeface.DEFAULT
	Return Typeface.CreateNew(Typeface.DEFAULT, style)
End Sub

Private Sub AlignB4A (Align As String) As String
	If Align = "center" Then Return "CENTER"
	If Align = "right" Then Return "RIGHT"
	Return "LEFT"
End Sub

Private Sub Colour (Hex As String) As Int
	If Hex.Length = 0 Then Return Colors.Black
	Dim s As String = Hex
	If s.StartsWith("#") Then s = s.SubString(1)
	If s.Length = 6 Then
		Dim r As Int = Bit.ParseInt(s.SubString2(0, 2), 16)
		Dim g As Int = Bit.ParseInt(s.SubString2(2, 4), 16)
		Dim b As Int = Bit.ParseInt(s.SubString2(4, 6), 16)
		Return Colors.RGB(r, g, b)
	End If
	Return Colors.Black
End Sub
#End If

#If B4J
#If Java
import java.awt.*;
import java.awt.geom.*;
import java.awt.image.BufferedImage;
import java.io.*;
import javax.imageio.ImageIO;

private static BufferedImage image;
private static Graphics2D g;

public static void begin(double widthPt, double heightPt, double dpi) {
    double scale = dpi / 72.0;
    int w = (int) Math.round(widthPt * scale);
    int h = (int) Math.round(heightPt * scale);
    image = new BufferedImage(Math.max(1, w), Math.max(1, h), BufferedImage.TYPE_INT_ARGB);
    g = image.createGraphics();
    g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
    g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
    g.setRenderingHint(RenderingHints.KEY_STROKE_CONTROL, RenderingHints.VALUE_STROKE_PURE);
    g.scale(scale, scale);
}

private static Color color(String hex) {
    if (hex == null || hex.length() == 0) return null;
    String s = hex.startsWith("#") ? hex.substring(1) : hex;
    try {
        long v = Long.parseLong(s, 16);
        if (s.length() == 6) {
            return new Color((int)((v >> 16) & 0xFF), (int)((v >> 8) & 0xFF), (int)(v & 0xFF));
        } else if (s.length() == 8) {
            return new Color((int)((v >> 16) & 0xFF), (int)((v >> 8) & 0xFF), (int)(v & 0xFF), (int)((v >> 24) & 0xFF));
        }
    } catch (Exception e) {
        // fall through to black
    }
    return Color.BLACK;
}

private static BasicStroke stroke(double width, String dash) {
    float w = (float) Math.max(0.1, width);
    if (dash == null || dash.length() == 0) {
        return new BasicStroke(w, BasicStroke.CAP_BUTT, BasicStroke.JOIN_MITER);
    }
    float[] arr = dash.equals("dot") ? new float[]{1f, 2f} : new float[]{4f, 3f};
    return new BasicStroke(w, BasicStroke.CAP_BUTT, BasicStroke.JOIN_MITER, 10f, arr, 0f);
}

public static void rect(double x, double y, double w, double h, String strokeHex, double sw, String fillHex) {
    if (w < 0) { x += w; w = -w; }
    if (h < 0) { y += h; h = -h; }
    if (w <= 0 || h <= 0) return;
    Color fill = color(fillHex);
    if (fill != null) {
        g.setColor(fill);
        g.fill(new Rectangle2D.Double(x, y, w, h));
    }
    Color sc = color(strokeHex);
    if (sc != null && sw > 0) {
        g.setColor(sc);
        g.setStroke(stroke(sw, null));
        g.draw(new Rectangle2D.Double(x, y, w, h));
    }
}

public static void line(double x1, double y1, double x2, double y2, String hex, double sw, String dash) {
    Color c = color(hex);
    if (c == null || sw <= 0) return;
    g.setColor(c);
    g.setStroke(stroke(sw, dash));
    g.draw(new Line2D.Double(x1, y1, x2, y2));
}

public static void polyline(double[] pts, String strokeHex, double sw, String fillHex, String dash) {
    if (pts == null || pts.length < 4) return;
    Path2D.Double p = new Path2D.Double();
    p.moveTo(pts[0], pts[1]);
    for (int i = 2; i + 1 < pts.length; i += 2) {
        p.lineTo(pts[i], pts[i + 1]);
    }
    Color fill = color(fillHex);
    if (fill != null) {
        p.closePath();
        g.setColor(fill);
        g.fill(p);
    }
    Color sc = color(strokeHex);
    if (sc != null && sw > 0) {
        g.setColor(sc);
        g.setStroke(stroke(sw, dash));
        g.draw(p);
    }
}

public static void arc(double cx, double cy, double r, double start, double sweep, String strokeHex, double sw, String fillHex) {
    if (r <= 0 || Math.abs(sweep) < 0.01) return;
    Color fill = color(fillHex);
    Color sc = color(strokeHex);
    if (Math.abs(sweep) >= 359.9) {
        Ellipse2D.Double oval = new Ellipse2D.Double(cx - r, cy - r, 2 * r, 2 * r);
        if (fill != null) {
            g.setColor(fill);
            g.fill(oval);
        }
        if (sc != null && sw > 0) {
            g.setColor(sc);
            g.setStroke(stroke(sw, null));
            g.draw(oval);
        }
        return;
    }
    Arc2D.Double a = new Arc2D.Double(cx - r, cy - r, 2 * r, 2 * r, -start, -sweep, Arc2D.PIE);
    if (fill != null) {
        g.setColor(fill);
        g.fill(a);
    }
    if (sc != null && sw > 0) {
        g.setColor(sc);
        g.setStroke(stroke(sw, null));
        g.draw(a);
    }
}

public static void text(String text, double x, double y, String family, double size, boolean bold, boolean italic, double baseline, String hex) {
    if (text == null || text.length() == 0) return;
    Color c = color(hex);
    if (c == null) c = Color.BLACK;
    int style = (bold ? Font.BOLD : 0) | (italic ? Font.ITALIC : 0);
    String fam = (family == null || family.length() == 0) ? "SansSerif" : family;
    g.setColor(c);
    g.setFont(new Font(fam, style, 1).deriveFont((float) size));
    g.drawString(text, (float) x, (float) (y + baseline));
}

public static byte[] endBytes() {
    try {
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        ImageIO.write(image, "png", bos);
        return bos.toByteArray();
    } catch (Exception e) {
        return new byte[0];
    } finally {
        if (g != null) g.dispose();
        g = null;
    }
}

public static boolean endFile(String path) {
    try {
        ImageIO.write(image, "png", new File(path));
        return true;
    } catch (Exception e) {
        return false;
    } finally {
        if (g != null) g.dispose();
        g = null;
    }
}
#End If
#End If
