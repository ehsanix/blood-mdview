# Draws the Bloodview icon and writes bloodview.ico (Windows) and bloodview.png (Mac) next to this script.
# Run: powershell -File assets\make-icon.ps1 [-Preview sheet.png]
param([string]$Preview = "")
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

function New-Drop([single]$cx, [single]$top, [single]$bottom, [single]$r) {
    # A circle of radius r at the bottom, drawn up to a point.
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $cy = $bottom - $r
    $k = $r * 0.5523
    $p.AddBezier($cx, $top, ($cx + $r * 0.28), ($top + ($cy - $top) * 0.42), ($cx + $r), ($cy - $r * 0.72), ($cx + $r), $cy)
    $p.AddBezier(($cx + $r), $cy, ($cx + $r), ($cy + $k), ($cx + $k), $bottom, $cx, $bottom)
    $p.AddBezier($cx, $bottom, ($cx - $k), $bottom, ($cx - $r), ($cy + $k), ($cx - $r), $cy)
    $p.AddBezier(($cx - $r), $cy, ($cx - $r), ($cy - $r * 0.72), ($cx - $r * 0.28), ($top + ($cy - $top) * 0.42), $cx, $top)
    $p.CloseFigure()
    return , $p
}

function New-Icon([int]$size) {
    # Draw large on a 256 grid, then shrink, for clean edges at every size.
    $big = New-Object System.Drawing.Bitmap 1024, 1024, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($big)
    $g.SmoothingMode = "AntiAlias"
    $g.ScaleTransform(4, 4)
    $small = $size -le 24
    # Small sizes drop the tile margin and use a larger, heavier drop.
    $m = if ($small) { 0 } else { 10 }
    $w = 256 - 2 * $m
    $d = if ($small) { 96 } else { 108 }
    $tile = New-Object System.Drawing.Drawing2D.GraphicsPath
    $tile.AddArc($m, $m, $d, $d, 180, 90)
    $tile.AddArc(($m + $w - $d), $m, $d, $d, 270, 90)
    $tile.AddArc(($m + $w - $d), ($m + $w - $d), $d, $d, 0, 90)
    $tile.AddArc($m, ($m + $w - $d), $d, $d, 90, 90)
    $tile.CloseFigure()
    $box = New-Object System.Drawing.Rectangle 0, 0, 256, 256
    $dark = New-Object System.Drawing.Drawing2D.LinearGradientBrush $box, ([System.Drawing.Color]::FromArgb(255, 44, 44, 52)), ([System.Drawing.Color]::FromArgb(255, 17, 17, 20)), 90
    $g.FillPath($dark, $tile)
    if ($small) { $drop = New-Drop 128 8 246 88 } else { $drop = New-Drop 128 32 222 70 }
    $red = New-Object System.Drawing.Drawing2D.LinearGradientBrush $box, ([System.Drawing.Color]::FromArgb(255, 255, 104, 104)), ([System.Drawing.Color]::FromArgb(255, 205, 38, 48)), 90
    $g.FillPath($red, $drop)
    # The Markdown "M".
    if ($small) { $x0 = 84; $x1 = 172; $y0 = 122; $y1 = 202; $pw = 25 } else { $x0 = 95; $x1 = 161; $y0 = 124; $y1 = 182; $pw = 16 }
    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), $pw
    $pen.LineJoin = "Round"; $pen.StartCap = "Round"; $pen.EndCap = "Round"
    $pts = [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF $x0, $y1), (New-Object System.Drawing.PointF $x0, $y0),
        (New-Object System.Drawing.PointF 128, ($y0 + ($y1 - $y0) * 0.62)),
        (New-Object System.Drawing.PointF $x1, $y0), (New-Object System.Drawing.PointF $x1, $y1))
    $g.DrawLines($pen, $pts)
    $g.Dispose()
    # Halve step by step so no pixels are skipped.
    $cur = $big
    while ($cur.Width -gt $size) {
        $n = [Math]::Max($size, [int]($cur.Width / 2))
        $next = New-Object System.Drawing.Bitmap $n, $n, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $h = [System.Drawing.Graphics]::FromImage($next)
        $h.InterpolationMode = "HighQualityBicubic"; $h.PixelOffsetMode = "HighQuality"; $h.CompositingMode = "SourceCopy"
        $wrap = New-Object System.Drawing.Imaging.ImageAttributes
        $wrap.SetWrapMode("TileFlipXY")
        $h.DrawImage($cur, (New-Object System.Drawing.Rectangle 0, 0, $n, $n), 0, 0, $cur.Width, $cur.Height, "Pixel", $wrap)
        $h.Dispose(); $cur.Dispose(); $cur = $next
    }
    return $cur
}

$sizes = 16, 20, 24, 32, 40, 48, 64, 128, 256
$images = @($sizes | ForEach-Object { New-Icon $_ })
$blobs = @()
foreach ($b in $images) {
    $ms = New-Object System.IO.MemoryStream
    if ($b.Width -ge 256) {
        $b.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    } else {
        # 32-bit bottom-up bitmap followed by an empty mask, which every Windows version reads.
        $o = New-Object System.IO.BinaryWriter $ms
        $n = $b.Width; $mask = [int]([Math]::Floor(($n + 31) / 32) * 4 * $n)
        $o.Write([int]40); $o.Write([int]$n); $o.Write([int](2 * $n)); $o.Write([int16]1); $o.Write([int16]32)
        $o.Write([int]0); $o.Write([int]($n * $n * 4 + $mask)); $o.Write([int]0); $o.Write([int]0); $o.Write([int]0); $o.Write([int]0)
        for ($y = $n - 1; $y -ge 0; $y--) { for ($x = 0; $x -lt $n; $x++) { $o.Write([int]$b.GetPixel($x, $y).ToArgb()) } }
        $o.Write((New-Object byte[] $mask)); $o.Flush()
    }
    $blobs += , $ms.ToArray()
}
$file = New-Object System.IO.MemoryStream
$out = New-Object System.IO.BinaryWriter $file
$out.Write([int16]0); $out.Write([int16]1); $out.Write([int16]$sizes.Count)
$at = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $dim = [byte]($sizes[$i] % 256)
    $out.Write($dim); $out.Write($dim); $out.Write([byte]0); $out.Write([byte]0); $out.Write([int16]1); $out.Write([int16]32)
    $out.Write([int]$blobs[$i].Length); $out.Write([int]$at)
    $at += $blobs[$i].Length
}
foreach ($blob in $blobs) { $out.Write([byte[]]$blob) }
$out.Flush()
[System.IO.File]::WriteAllBytes((Join-Path $PSScriptRoot "bloodview.ico"), $file.ToArray())
(New-Icon 1024).Save((Join-Path $PSScriptRoot "bloodview.png"), [System.Drawing.Imaging.ImageFormat]::Png)

if ($Preview) {
    # Top: real sizes on light and dark. Bottom: small sizes enlarged.
    $s = New-Object System.Drawing.Bitmap 1000, 640
    $g = [System.Drawing.Graphics]::FromImage($s)
    $g.Clear([System.Drawing.Color]::FromArgb(238, 240, 244))
    $g.FillRectangle([System.Drawing.Brushes]::Black, 0, 320, 1000, 320)
    $g.InterpolationMode = "NearestNeighbor"; $g.PixelOffsetMode = "Half"
    foreach ($row in 0, 320) {
        $x = 20
        $g.DrawImage($images[8], $x, ($row + 30), 256, 256); $x += 280
        foreach ($i in 6, 5, 3, 2, 0) { $g.DrawImage($images[$i], $x, ($row + 30), $sizes[$i], $sizes[$i]); $x += $sizes[$i] + 14 }
        $x = 310
        foreach ($i in 0, 2, 3) { $g.DrawImage($images[$i], $x, ($row + 120), 180, 180); $x += 200 }
    }
    $s.Save($Preview, [System.Drawing.Imaging.ImageFormat]::Png)
}
