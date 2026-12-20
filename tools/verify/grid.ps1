param(
  [string]$Source=$env:HDSHOTS,
  [string]$Names='',
  [string]$Out=(Join-Path $env:HDWORK 'grid.png'),
  [int]$Columns=3,
  [int]$Width=680,
  [int]$Height=500,
  [int]$Tile=390,
  [int]$Y=405,
  [int]$X=960
)
# Review-only index of centre crops. Preserve the unscaled original PNGs.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$labels=$Names -split ' '
$rows=[int][Math]::Ceiling($labels.Length / $Columns)
$tileH=[int][Math]::Round($Height*$Tile/$Width)
$sheet=[Drawing.Bitmap]::new($Columns*$Tile, $rows*($tileH+24))
$gr=[Drawing.Graphics]::FromImage($sheet)
$gr.Clear([Drawing.Color]::FromArgb(28,36,35))
$gr.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$gr.PixelOffsetMode=[Drawing.Drawing2D.PixelOffsetMode]::Half
$font=[Drawing.Font]::new('Microsoft YaHei',13,0,2)
$index=0
foreach ($name in $labels){
  $path=Join-Path $Source ($name+'.png')
  if (Test-Path -LiteralPath $path){
    $frame=[Drawing.Image]::FromFile((Resolve-Path -LiteralPath $path).Path)
    $left=($index % $Columns)*$Tile
    $top=[int][Math]::Floor($index/$Columns)*($tileH+24)
    $rect=[Drawing.Rectangle]::new($left,$top,$Tile,$tileH)
    $gr.DrawImage($frame,$rect,($X-$Width/2),($Y-$Height/2),$Width,$Height,[Drawing.GraphicsUnit]::Pixel)
    $gr.DrawString($name,$font,[Drawing.Brushes]::Ivory,$left+5,$top+$tileH+2)
    $frame.Dispose()
  } else {Write-Host 'missing' $name}
  $index++
}
$sheet.Save($Out,[Drawing.Imaging.ImageFormat]::Png)
$gr.Dispose()
$sheet.Dispose()
$font.Dispose()
