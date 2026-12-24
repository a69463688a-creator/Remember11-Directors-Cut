param([string]$Path)
Add-Type -AssemblyName System.Drawing
$sizes = @(16, 24, 32, 48, 64, 128, 256)
$writer = [IO.BinaryWriter]::new([IO.File]::Create($Path))
try {
    $writer.Write([uint16]0)
    $writer.Write([uint16]1)
    $writer.Write([uint16]$sizes.Count)
    $offset = 6 + 16 * $sizes.Count
    $images = [Collections.Generic.List[byte[]]]::new()
    foreach ($size in $sizes) {
        $bmp = [Drawing.Bitmap]::new($size, $size)
        $g = [Drawing.Graphics]::FromImage($bmp)
        $g.ScaleTransform($size / 256.0, $size / 256.0)
        $g.SmoothingMode = 'AntiAlias'
        $sky = [Drawing.Drawing2D.LinearGradientBrush]::new(
            [Drawing.Rectangle]::new(0,0,256,256),
            [Drawing.Color]::FromArgb(12,30,56),[Drawing.Color]::FromArgb(39,99,126),90.0)
        $outline = [Drawing.Drawing2D.GraphicsPath]::new()
        foreach ($arc in @(@(4,4,180), @(172,4,270), @(172,172,0), @(4,172,90))) {
            $outline.AddArc($arc[0],$arc[1],80,80,$arc[2],90)
        }
        $outline.CloseFigure()
        $g.FillPath($sky, $outline)
        $g.SetClip($outline)
        $night = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(10,29,51))
        $gold = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255,221,155))
        $g.FillEllipse($gold,179,25,45,45)
        $g.FillPolygon([Drawing.Brushes]::AliceBlue,[Drawing.Point[]]@('0,224','64,173','122,219','181,161','202,179','229,146','256,177','256,256','0,256'))
        $g.FillPolygon($night,[Drawing.Point[]]@('0,232','64,187','111,224','181,177','200,198','229,159','256,190','256,256','0,256'))
        $digits = [Drawing.Drawing2D.GraphicsPath]::new()
        $family = [Drawing.FontFamily]::new('Georgia')
        $digits.AddString('11', $family, [int][Drawing.FontStyle]::Italic, 190.0, [Drawing.Point]::new(0,0), [Drawing.StringFormat]::GenericTypographic)
        $box = $digits.GetBounds()
        $matrix = [Drawing.Drawing2D.Matrix]::new()
        $matrix.Translate(45.0,45.0)
        $matrix.Scale(128 / $box.Width, 125 / $box.Height)
        $matrix.Translate(-$box.X,-$box.Y)
        $digits.Transform($matrix)
        $g.FillPath([Drawing.Brushes]::White, $digits)
        $ms = [IO.MemoryStream]::new()
        $bmp.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
        $data = $ms.ToArray()
        $images.Add($data)
        $writer.Write([byte]($size % 256))
        $writer.Write([byte]($size % 256))
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]32)
        $writer.Write([uint32]$data.Length)
        $writer.Write([uint32]$offset)
        $offset += $data.Length
        foreach ($item in @($g,$bmp,$outline,$digits,$night,$sky,$gold,$matrix,$family,$ms)) { $item.Dispose() }
    }
    foreach ($data in $images) { $writer.Write($data) }
} finally { $writer.Dispose() }
