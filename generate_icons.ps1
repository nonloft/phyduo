Add-Type -AssemblyName System.Drawing

function Create-RoundedSquareIcon {
    param(
        [int]$size,
        [string]$outputPath
    )

    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    # Margins and radius for rounded square
    # 5% margin to ensure no clipping on rounded corners by launcher
    $margin = [math]::Round($size * 0.05)
    $w = $size - 2 * $margin
    $h = $w
    $radius = [math]::Round($w * 0.22)
    $x = $margin
    $y = $margin

    $d = $radius * 2

    # 3D Duolingo bottom shadow offset
    $shadowYOffset = [math]::Max(2, [math]::Round($size * 0.038))

    # Helper function to build rounded rect path
    function Get-RoundedRectPath($rx, $ry, $rw, $rh, $rd) {
        $p = New-Object System.Drawing.Drawing2D.GraphicsPath
        $p.AddArc($rx, $ry, $rd, $rd, 180, 90)
        $p.AddArc($rx + $rw - $rd, $ry, $rd, $rd, 270, 90)
        $p.AddArc($rx + $rw - $rd, $ry + $rh - $rd, $rd, $rd, 0, 90)
        $p.AddArc($rx, $ry + $rh - $rd, $rd, $rd, 90, 90)
        $p.CloseFigure()
        return $p
    }

    # Shadow path
    $shadowPath = Get-RoundedRectPath $x ($y + $shadowYOffset) $w $h $d
    $shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0x46, 0xA3, 0x02))
    $g.FillPath($shadowBrush, $shadowPath)

    # Main body path
    $bodyPath = Get-RoundedRectPath $x $y $w $h $d
    $bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0x58, 0xCC, 0x02))
    $g.FillPath($bodyBrush, $bodyPath)

    # Minimalist Physics symbol (Greek letter Phi: Φ)
    $cx = [float]($size / 2.0)
    $cy = [float]($size / 2.0 - ($shadowYOffset / 4.0))

    $strokeW = [float][math]::Max(2.5, $size * 0.082)
    $whitePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, $strokeW)
    $whitePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $whitePen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round

    # Center circle
    $cRadius = [float]($w * 0.22)
    $g.DrawEllipse($whitePen, [float]($cx - $cRadius), [float]($cy - $cRadius), [float]($cRadius * 2), [float]($cRadius * 2))

    # Vertical bar through center
    $barHalfH = [float]($w * 0.32)
    $g.DrawLine($whitePen, $cx, [float]($cy - $barHalfH), $cx, [float]($cy + $barHalfH))

    # Cleanup
    $whitePen.Dispose()
    $bodyBrush.Dispose()
    $shadowBrush.Dispose()
    $bodyPath.Dispose()
    $shadowPath.Dispose()
    $g.Dispose()

    $dir = [System.IO.Path]::GetDirectoryName($outputPath)
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    $bmp.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Generated $outputPath ($size x $size)"
}

$baseRes = "C:\Users\nonloft\.gemini\antigravity\scratch\physics_duo\android\app\src\main\res"

Create-RoundedSquareIcon 48  "$baseRes\mipmap-mdpi\ic_launcher.png"
Create-RoundedSquareIcon 72  "$baseRes\mipmap-hdpi\ic_launcher.png"
Create-RoundedSquareIcon 96  "$baseRes\mipmap-xhdpi\ic_launcher.png"
Create-RoundedSquareIcon 144 "$baseRes\mipmap-xxhdpi\ic_launcher.png"
Create-RoundedSquareIcon 192 "$baseRes\mipmap-xxxhdpi\ic_launcher.png"
Create-RoundedSquareIcon 512 "C:\Users\nonloft\.gemini\antigravity\scratch\physics_duo\icon_512.png"
