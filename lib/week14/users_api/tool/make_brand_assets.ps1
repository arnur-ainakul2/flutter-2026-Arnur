# Generates the app's own icon and splash images with no external tools.
# Run from the project root:  powershell -ExecutionPolicy Bypass -File tool/make_brand_assets.ps1
#
# Output (all 1:1 PNGs):
#   assets/branding/icon.png             1024  full-bleed legacy / iOS icon
#   assets/branding/icon_foreground.png  1024  transparent adaptive foreground
#   assets/branding/splash.png            768  transparent logo for the splash
#   assets/branding/splash_android12.png 1152  transparent, inside the 768 circle

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root 'assets\branding'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$bgTop = [System.Drawing.ColorTranslator]::FromHtml('#1F2A44')
$bgBottom = [System.Drawing.ColorTranslator]::FromHtml('#3B4CCA')
$white = [System.Drawing.Color]::White

function New-Bitmap([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bmp.SetResolution(96, 96)
    return $bmp
}

function New-Graphics($bmp) {
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)
    return $g
}

function New-RoundedPath([single]$x, [single]$y, [single]$w, [single]$h, [single]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

# Three "people" rows (head + name bar), drawn in a 1024x1024 design space and
# scaled by $s around the centre of a $size canvas.
function Draw-Glyph($g, [single]$size, [single]$s, $color) {
    $brush = New-Object System.Drawing.SolidBrush($color)
    $cx = $size / 2
    $cy = $size / 2
    $rows = @(300, 512, 724)   # design-space y centres
    foreach ($ry in $rows) {
        $headD = 96 * $s
        $hx = $cx + (-290 * $s)
        $hy = $cy + (($ry - 512) * $s) - ($headD / 2)
        $g.FillEllipse($brush, [single]$hx, [single]$hy, [single]$headD, [single]$headD)

        $barW = 300 * $s
        $barH = 72 * $s
        $bx = $cx + (-140 * $s)
        $by = $cy + (($ry - 512) * $s) - ($barH / 2)
        $path = New-RoundedPath $bx $by $barW $barH ($barH / 2)
        $g.FillPath($brush, $path)
        $path.Dispose()
    }
    $brush.Dispose()
}

# --- icon.png: full-bleed gradient, white glyph over the safe area ----------
$size = 1024
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
$rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
$grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    $rect, $bgTop, $bgBottom, [System.Drawing.Drawing2D.LinearGradientMode]::ForwardDiagonal)
$g.FillRectangle($grad, $rect)
# A barely visible centre disc adds depth without a second colour.
$halo = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(18, 255, 255, 255))
$g.FillEllipse($halo, 32, 32, 960, 960)
$halo.Dispose()
Draw-Glyph $g $size 0.9 $white
$grad.Dispose()
$g.Dispose()
$bmp.Save((Join-Path $out 'icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- icon_foreground.png: transparent, glyph inside the 66% safe zone -------
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.55 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'icon_foreground.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- splash.png: 768 transparent logo --------------------------------------
$size = 768
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.62 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'splash.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# --- splash_android12.png: 1152, glyph inside the central 768 circle -------
$size = 1152
$bmp = New-Bitmap $size
$g = New-Graphics $bmp
Draw-Glyph $g $size 0.48 $white
$g.Dispose()
$bmp.Save((Join-Path $out 'splash_android12.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

Get-ChildItem $out | ForEach-Object {
    $img = [System.Drawing.Image]::FromFile($_.FullName)
    "{0}: {1}x{2}, {3:N1} KB" -f $_.Name, $img.Width, $img.Height, ($_.Length / 1KB)
    $img.Dispose()
}
