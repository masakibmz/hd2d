param(
  [string]$Out=$env:HDSHOTS,
  [string]$Review=$env:HDWORK
)
# Export contacts straight from the runtime atlas at 1:1. The feet sit on
# the row immediately above the hairline. Empty atlas positions stay blank.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
function New-Ink([string]$Hex) { [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#'+$Hex)) }
function New-Type([string]$Face,[int]$Size,[int]$Weight=0) { [Drawing.Font]::new($Face,$Size,$Weight,[Drawing.GraphicsUnit]::Pixel) }
$ink=New-Ink '1b3431'
$light=New-Ink 'faf6eb'
$muted=New-Ink '62736b'
$gold=New-Ink 'd9b579'
$red=New-Ink 'a3402d'
$fill=@((New-Ink 'eae8dc'),(New-Ink 'e0e0d4'))
$ground=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#94a495'),1)
$border=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#b8beb1'),1)
$separator=[Drawing.Pen]::new([Drawing.ColorTranslator]::FromHtml('#728477'),2)
$black=New-Type 'Microsoft YaHei' 22 1
$title=New-Type 'SimSun' 44 1
$plain=New-Type 'Microsoft YaHei' 19
$eng=New-Type 'Consolas' 18
$tiny=New-Type 'Consolas' 16
$map=@{
  idle='待机呼吸';ready='持剑待势';walk='缓步';close='收步';run='疾跑';brake='急停';reverse='折返'
  walk_armed='持剑缓步';close_armed='持剑收步';run_armed='持剑疾跑';brake_armed='持剑急停';reverse_armed='持剑折返'
  rise='轻斜挑';return='反手斜斩';drive='垫步低刺';moon='满月重斩';draw='起手引剑'
  charge='引蓄主帧';tighten='引蓄过渡';full='满蓄';release='暴起前劈';settle='回势'
  dodge='轻功疾掠';thrust='流云贯日';parry='卸势架剑';guard='格挡';bind='接锋'
  taiji='太极卸劲';hurt='受击';kneel='气竭喘息';sink='沉膝'
  execute='处决';sheathe='收剑';sit='落座';tell='出手前势'
}
foreach ($role in @('hero','rival')){
  $src='assets/sprites/'+$role
  $info=Get-Content "$src/layout.json" -Raw -Encoding utf8 | ConvertFrom-Json
  $atlas=[Drawing.Bitmap]::new((Resolve-Path ($src+'/'+$info.image)).Path)
  $name=if($role -eq 'hero'){'主角'}else{'沈霜'}
  $margin=264
  $head=151
  $rows=$info.clips.Count
  $w=$margin+$atlas.Width+28
  $h=$head+$atlas.Height+66
  $result=[Drawing.Bitmap]::new($w,$h,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $gr=[Drawing.Graphics]::FromImage($result)
  $gr.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $gr.Clear($ink.Color)
  $gr.FillRectangle($red,27,26,54,54)
  $gr.DrawString('剑',$black,$light,42,38)
  $gr.DrawString("槐渡问剑    /    $name",$title,$light,103,23)
  $gr.DrawString("像素动作总览     ·     35 组动作     /     3 个朝向     /     555 帧",$black,$gold,704,36)
  $gr.DrawString("128 × 128 px     ·     脚底基准 (64, 93)     ·     侧面向左由引擎镜像     ·     灰线标记落脚边界",$plain,$light,1960,39)
  $gr.DrawString('动作    /    资源名',$plain,$gold,30,103)
  for ($face=0;$face -lt 3;$face++){
    $l=$margin+1024*$face
    $gr.DrawString(@('正面   /   FRONT','侧面   /   SIDE','背面   /   BACK')[$face],$black,$light,$l+17,99)
    $gr.DrawString(('COLUMNS  {0:00} – {1:00}' -f (8*$face),(8*$face+7)),$eng,$gold,$l+795,105)
  }
  foreach($entry in $info.clips){
    $i=$entry[0]
    $key=$entry[1]
    $count=$entry[2]
    $loop=if ($entry[4]){'  LOOP'}else{''}
    $y=$head+128*$i
    $gr.FillRectangle($light,28,$y,($w-56),128)
    $gr.DrawString(('{0:00}' -f $i),$eng,$red,43,($y+16))
    $gr.DrawString($map[$key],$black,$ink,84,($y+11))
    $gr.DrawString($key,$eng,$muted,44,($y+53))
    $gr.DrawString(('{0}f  {1} fps{2}' -f $count,$entry[3],$loop),$tiny,$muted,45,($y+90))
    $gr.DrawLine($border,28,$y,($w-28),$y)
    for ($face=0;$face -lt 3;$face++){
      $l=$margin+1024*$face
      for ($n=0;$n -lt $count;$n++){
        $x=$l+$n*128
        $gr.FillRectangle($fill[($n+$i)%2],$x,$y,128,128)
        $gr.DrawLine($ground,$x,($y+93),($x+127),($y+93))
        $gr.DrawString(('{0:00}' -f ($n+1)),$tiny,$muted,($x+8),($y+102))
      }
      $gr.DrawLine($separator,$l,$y,$l,($y+128))
    }
  }
  $gr.DrawImageUnscaled($atlas,$margin,$head)
  $gr.DrawString("assets/sprites/$role/$($info.image)     +     frames.tres     +     layout.json",$eng,$light,35,($h-41))
  $gr.DrawString("R9     /     01 – 08    帧序号按动画片段排列，空白格不参与播放",$plain,$gold,2607,($h-47))
  $base=Join-Path $Out "$name·像素动作总览.png"
  $result.Save($base,[Drawing.Imaging.ImageFormat]::Png)
  Write-Host $base $w $h
  $gr.Dispose()
  $result.Dispose()
  if($Review){
    # For human review, remove only the unused vertical gutter in each row.
    for($f=0;$f -lt 3;$f++){
      for($q=0;$q -lt 2;$q++){
        $r0=18*$q
        $nr=[Math]::Min(($rows-$r0),18)
        $small=[Drawing.Bitmap]::new(1024,(77*$nr))
        $g=[Drawing.Graphics]::FromImage($small)
        $g.Clear([Drawing.ColorTranslator]::FromHtml('#a09989'))
        for($j=0;$j -lt $nr;$j++){
          $g.DrawLine($ground,0,(77*$j+73),1024,(77*$j+73))
          $r=[Drawing.Rectangle]::new(0,(77*$j),1024,77)
          $g.DrawImage($atlas,$r,($f*1024),(128*($r0+$j)+20),1024,77,[Drawing.GraphicsUnit]::Pixel)
        }
        $small.Save((Join-Path $Review "$role-$f-$q.png"),[Drawing.Imaging.ImageFormat]::Png)
        $g.Dispose()
        $small.Dispose()
      }
    }
  }
  $atlas.Dispose()
}
foreach($resource in @($ink,$light,$muted,$gold,$red,$ground,$border,$separator,$black,$title,$plain,$eng,$tiny)+$fill){$resource.Dispose()}
