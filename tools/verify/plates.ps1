param([string]$Root=$env:HDSHOTS,[string]$Shots=(Join-Path $Root '图鉴'))
# Assemble labelled plates from unaltered Forward+ viewport captures.
# Cropping is uniform within each comparison. The originals remain available.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
function New-Ink([string]$Hex) { [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#'+$Hex)) }
function New-Type([string]$Face,[int]$Size,[int]$Weight=0) { [Drawing.Font]::new($Face,$Size,$Weight,[Drawing.GraphicsUnit]::Pixel) }
$ink=New-Ink '172b29'
$light=New-Ink 'f4efdf'
$muted=New-Ink '4e6358'
$gold=New-Ink 'dac092'
$red=New-Ink 'a3402d'
$title=New-Type 'SimSun' 42 1
$plain=New-Type 'Microsoft YaHei' 19
$bold=New-Type 'Microsoft YaHei' 22 1
$eng=New-Type 'Consolas' 19
function Write-Plate($Number,$Label,$Caption,[int]$Cols,[int]$CW,[int]$CH,[int]$TW,[array]$Items) {
  $rows=[int][Math]::Ceiling($items.Count/$Cols)
  $th=[int][Math]::Round($tw*$ch/$cw)
  $h=148+($th+82)*$rows+54
  $w=56+$tw*$cols+($cols-1)*12
  $plate=[Drawing.Bitmap]::new($w,$h,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $gr=[Drawing.Graphics]::FromImage($plate)
  $gr.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  $gr.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $gr.PixelOffsetMode=[Drawing.Drawing2D.PixelOffsetMode]::Half
  $gr.Clear($light.Color)
  $gr.FillRectangle($ink,0,0,$w,132)
  $gr.FillRectangle($red,28,23,56,56)
  $gr.DrawString($Number,$bold,$light,40,35)
  $gr.DrawString($Label,$title,$light,101,24)
  $gr.DrawString($Caption,$plain,$gold,30,86)
  $gr.DrawString('槐渡问剑    /    第一章    ·    槐渡镇',$bold,$gold,($w-383),38)
  $idx=0
  foreach ($item in $Items){
    $spec=$item -split '\|'
    $file=Join-Path $Shots ($spec[0]+'.png')
    $im=[Drawing.Image]::FromFile((Resolve-Path -LiteralPath $file).Path)
    if($im.Width -ne 1920 -or $im.Height -ne 810){ throw "Unexpected screenshot size $file" }
    $x=28+($idx%$Cols)*($TW+12)
    $y=148+[int][Math]::Floor($idx/$Cols)*($th+82)
    $sx=if($spec.Length -ge 4){[int]$spec[3]}else{960}
    $sy=if($spec.Length -ge 5){[int]$spec[4]}else{405}
    $rect=[Drawing.Rectangle]::new($x,$y,$tw,$th)
    $gr.DrawImage($im,$rect,($sx-$cw/2),($sy-$ch/2),$cw,$ch,[Drawing.GraphicsUnit]::Pixel)
    $gr.FillRectangle($red,$x,($y+$th+16),4,22)
    $gr.DrawString($spec[1],$bold,$ink,($x+15),($y+$th+11))
    if($spec.Length -ge 3){$gr.DrawString($spec[2],$plain,$muted,($x+15),($y+$th+43))}
    $im.Dispose()
    $idx++
  }
  $gr.FillRectangle($ink,0,($h-49),$w,49)
  $gr.DrawString('GODOT 4.5.2     /     VULKAN  FORWARD+      ·      1920 x 810      ·      R9',$eng,$gold,28,($h-35))
  $sourceNote=if($cw -eq 1920 -and $ch -eq 810){'实机取景     /     全幅等比缩放'}else{'实机取景     /     局部等比裁切'}
  $gr.DrawString($sourceNote,$plain,$light,($w-328),($h-39))
  $dest=Join-Path $Root "$Number·$Label.png"
  $plate.Save($dest,[Drawing.Imaging.ImageFormat]::Png)
  $gr.Dispose()
  $plate.Dispose()
  Write-Host $dest $w $h
}
Write-Plate '01' '引剑三鸣' '「退亦有方」第三剑出手得盾，接着按住 R。持剑手逐次靠近胸腹，剑指沿剑脊抹回。下方标记握剑点相对脚底中线的水平像素。' 3 800 762 690 @(
  '内收1|一鸣   ·   冷锋|向右 15 px     竹叶回旋',
  '内收2|二鸣   ·   凝墨|向右 9 px     墨丝向内聚拢',
  '内收3|三鸣   ·   抱剑|向右 3 px     星芒与墨环坍缩'
)
Write-Plate '02' '三刃离剑' '松开蓄力键。每道剑气各自离剑，以下时间由招式时钟计量，遇命中顿帧随之暂停。' 3 1340 810 688 @(
  '出剑13|墨竹破风|松手后 95 毫秒    /    斜挑|1050',
  '出剑20|飞墨点金|松手后 159 毫秒    /    间隔 64 毫秒|1050',
  '出剑29|写意墨云|松手后 238 毫秒    /    间隔 79 毫秒|1050'
)
Write-Plate '03' '飞白与墨花' '上图从右至左依次为初刃、次刃和末刃。下图为试剑坪切磋中第三道剑气击中沈霜后的实景。' 1 1788 804 1788 @(
  '飞行|三刃交错   /   竹叶、飞墨金点和贴地墨云|三道弧刃先后掠过青砖，第三道的浓墨和飞白拖得最远。',
  '花开|末刃命中   /   泼墨与金芒|剑气击中沈霜时，墨花在剑锋后短暂展开。'
)
Write-Plate '04' '四段连斩' '从左到右看起势、爆发、剑光展开与收招。四段皆为四帧出招、四帧收招，收招可接轻击、卸势或闪避。' 4 988 680 493 @(
  '预备1|一   /   轻斜挑','连斩1|下起','剑光1|冷白细锋','收招1|上提回腕',
  '预备2|二   /   反手斜斩','连斩2|上引','剑光2|斜落飞墨','收招2|回身卸力',
  '预备3|三   /   垫步低刺','连斩3|进步','剑光3|剑尖破尘','收招3|撤肘收锋',
  '预备4|四   /   满月重斩','连斩4|转腰','剑光4|金锋长弧','收招4|定步亮剑'
)
$steps=@()
foreach($i in 1..8){$steps+=("小步$i|缓步  /  0$i")}
$steps+=@('收步1|收步  /  01','收步2|收步  /  02','站定|站定','街口|正面待机')
Write-Plate '05' '缓步与收步' '同一套八帧小步。侧面双脚最远间隔 10 像素，脚尖最多抬起 2 像素，松开方向键后用两帧并步。' 4 590 514 425 $steps
$dash=@()
foreach ($dir in @('前闪','后闪','左闪','右闪')){
  foreach ($i in 1..4){$dash+=("$dir$i|$dir  /  0$i")}
}
Write-Plate '06' '四向疾掠' '按住对应方向并按 Shift。重心下沉，剑收腰侧，掠过地面时保留先前两帧的墨影。' 4 870 553 446 $dash
Write-Plate '07' '架剑与接锋' '首行是 E 起手的三张架剑帧。其后为实际格挡、卸势、太极反弹、气竭与处决。' 3 1058 681 598 @(
  '架剑1|起剑','架剑2|抬锋','架剑3|架定','格挡|格挡','卸势交锋|卸势','卸势余烬|余烬','回锋|太极卸劲','气竭|沈霜气竭','处决4|处决双斩'
)
Write-Plate '08' '退亦有方' '按一次数字 5。出畏之起手，连出两次执讯连连。末剑实际挥出才会授盾，提前卸势或闪避可撤招。' 3 970 748 630 @(
  '退亦有方1|一   /   出畏之|斜挑撤步',
  '退亦有方2|二   /   执讯连连|回身反斩',
  '退亦有方3|三   /   执讯连连|压剑得盾',
  '授盾之前|起手之前|常态只蓄一响',
  '武学授盾|真气护身|三秒内最多抵挡二十四点伤害',
  '第四剑授盾|另一路   /   普攻第四剑|同样可以接三响三刃'
)
$turns=@()
foreach ($face in @('背','正','右','左')){
  $turns+=@("${face}换剑1|${face}面  /  一  ·  展锋","${face}换剑2|${face}面  /  二  ·  回扫","${face}换剑3|${face}面  /  三  ·  斜压")
}
Write-Plate '09' '左右换剑' '四个朝向，各取三道剑气实际出手的姿势。看持剑手如何带着肩背越过中线，最后一剑反向斜压。' 3 940 703 595 $turns
Write-Plate '10' '一响一刃' '无盾按住 3.65 秒仍只蓄一响。有盾时，一响或两响松手即停在对应剑势，三响才有最后一道墨云。' 3 1650 800 672 @(
  '无盾久按|无盾久按|一响封顶','无盾收招|一剑收势|第一剑后收腕','无盾一刃|常态出刃|一刃',
  '提前松开1|有盾一响|一刃','提前松开2|有盾两响|两刃','第四剑三刃|第四剑后蓄满|三刃'
)
Write-Plate '11' '护体与接锋' '试剑坪实战。真气盾抵去沈霜白招的十三点伤害，余盾十一点，蓄力不被打断。三道剑气分次命中。' 3 1300 790 648 @(
  '护体接剑|来锋入盾','三刃出鞘|三剑已发','对阵|近身追击',
  '命中1|第一刃命中','命中2|第二刃命中','命中3|第三刃命中'
)
if(Test-Path -LiteralPath (Join-Path $Root '同场/真气盾承伤.png')){
  $Shots=Join-Path $Root '同场'
  Write-Plate '12' '两路授盾' '正常镜头与战斗界面。上排为数字 5，下排为第四剑。盾量、余时和可蓄刃数在左下，武学冷却在右下。' 2 1920 810 995 @(
    '五键授盾|退亦有方   /   三段完成','实机三鸣|接住 R   /   三响蓄满',
    '木桩普攻4|连斩   /   第四剑出手','第四剑接蓄力|接住左键   /   三响蓄满'
  )
}
if(Test-Path -LiteralPath (Join-Path $Root '界面/设置·天时景致.png')){
  $Shots=Join-Path $Root '界面'
  Write-Plate '13' '纸上山河' 'Esc 呼出设置，沿用剑谱的墨晕、朱砂点与宣纸选中条。改键会同步写入交互提示、战斗栏和剑谱。' 2 1920 810 995 @(
    '设置·天时景致|天时 · 景致','设置·键位掌法|键位 · 掌法',
    '设置·声律观感助战|声律 · 观感 · 助战','剑谱·改键后|剑谱   /   改键示例'
  )
  Write-Plate '14' '渡口四景' '渡口同一机位，选定景致后进入取景。比较瓦面、灯火、河面反光与雨丝。' 2 1920 810 995 @(
    '留景·晴昼|晴昼','留景·暮秋黄昏|暮秋黄昏','留景·烟雨|烟雨','留景·月夜|月夜'
  )
}
foreach ($r in @($ink,$light,$muted,$gold,$red,$title,$plain,$bold,$eng)){$r.Dispose()}
