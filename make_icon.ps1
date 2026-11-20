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
    $margin = [math]::Round($size * 0.06)
    $w = $size - 2 * $margin
    $h = $w
    $radius = [math]::Round($w * 0.22)
    $x = $margin
    $y = $margin

    # Function to create rounded rect path
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $radius * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()

    # 3D Duolingo bottom shadow
    $shadowYOffset = [math]::Max(2, [math]::Round($size * 0.035))
    $shadowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $shadowPath.AddArc($x, $y + $shadowYOffset, $d, $d, 180, 90)
    $shadowPath.AddArc($x + $w - $d, $y + $shadowYOffset, $d, $d, 270, 90)
    $shadowPath.AddArc($x + $w - $d, $y + $h - $d + $shadowYOffset, $d, $d, 0, 90)
    $shadowPath.AddArc($x, $y + $h - $d + $shadowYOffset, $d, $d, 90, 90)
    $shadowPath.CloseFigure()

    # Fill shadow (#46A302)
    $shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0x46, 0xA3, 0x02))
    $g.FillPath($shadowBrush, $shadowPath)

    # Fill main body (#58CC02)
    $bodyBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 0x58, 0xCC, 0x02))
    $g.FillPath($bodyBrush, $path)

    # Draw minimalist physics symbol: Greek letter Phi (Φ)
    # Circle part
    $cx = $size / 2.0
    $cy = $size / 2.0 - ($shadowYOffset / 4.0)
    $circleRadius = $w * 0.23
    $strokeWidth = [math]::Max(2.5, $size * 0.08)

    $whitePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, $strokeWidth)
    $whitePen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $whitePen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round

    # Center circle/oval
    $g.DrawEllipse($whitePen, [float]($cx - $circleRadius), [float]($cy - $circleRadius), [float]($circleRadius * 2), [float]($circleRadius * 2))

    # Vertical bar through center
    $barHalfH = $w * 0.33
    $g.DrawLine($whitePen, [float]$cx, [float]($cy - $barHalfH), [float]$cx, [float]($cy + $barHalfH))

    # Dispose
    $whitePen.Dispose()
    $bodyBrush.Dispose()
    $shadowBrush.Dispose()
    $path.Dispose()
    $shadowPath.Dispose()
    $g.Dispose()

    $bmp.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "Created icon $outputPath ($size x $size)"
}

$testPath = "C:\Users\nonloft\.gemini\antigravity\scratch\physics_duo\test_icon.png"
Create-RoundedSquareIcon 192 $testPath
