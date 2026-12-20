param([string]$Take='实录')
# The AVI already contains the real 60 Hz playback and the engine's mix.
# Transcode without trimming, retiming, overlays or replacing any sounds.
$ErrorActionPreference='Stop'
$ff=(Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (!$ff) { $ff=& python -c 'import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())' }
$folder=Join-Path $env:HDWORK $Take
$source=Join-Path $folder 'raw.avi'
$video=Join-Path $env:HDSHOTS '槐渡问剑·退亦有方与四时景致.mp4'
$frames=0
$starts=@{}
foreach ($line in (Get-Content -Encoding UTF8 (Join-Path $folder 'movie.log'))){
  if ($line -match '^SHOT\s+(\d+)\s+(\S+) '){$starts[$Matches[2]]=[int]$Matches[1]}
  if ($line -match '^(\d+) frames at 60 FPS'){$frames=[int]$Matches[1]}
}
if(!$frames){throw 'Missing 60 FPS capture log'}
$chapters=@(
  @('','槐渡镇 · 缓步与收步'),
  @('疾跑与折返','疾跑、折返与急停'),
  @('四段连斩','轻挑、反斩、低刺、满月重斩'),
  @('第四剑接蓄力','第四剑得盾 · 蓄满三刃'),
  @('收招接卸势','收招接卸势或闪避'),
  @('四向闪避','四向疾掠与架剑'),
  @('无盾蓄力','无盾久按 · 一响一刃'),
  @('退亦有方','数字 5 · 退亦有方与引剑三鸣'),
  @('五键至木桩','墨竹、飞墨与墨云'),
  @('真气盾接锋','真气盾接锋 · 三刃命中沈霜'),
  @('与沈霜切磋','无盾起手 · 卸势与闪避'),
  @('太极卸劲','太极卸劲与处决'),
  @('真形观','真形观与剑谱'),
  @('天时景致','设置 · 天时与景致'),
  @('暮秋黄昏','暮秋黄昏'),
  @('烟雨','烟雨'),
  @('月夜','月夜'),
  @('晴昼','晴昼'),
  @('键位掌法','设置 · 键位与掌法'),
  @('声律观感助战','设置 · 声律、观感与助战')
)
$metadata=@(';FFMETADATA1','title=槐渡问剑 · 退亦有方与四时景致')
$starts['']=0
for ($i=0;$i -lt $chapters.Count;$i++){
  $tag=$chapters[$i][0]
  if(!$starts.ContainsKey($tag)){throw "Missing chapter $tag"}
  $begin=$starts[$tag]
  $end=if(($i+1) -eq $chapters.Count){$frames}else{$starts[$chapters[$i+1][0]]}
  if ($end -le $begin) {throw "Non-monotonic chapter $tag"}
  $metadata+=@('[CHAPTER]','TIMEBASE=1/60',"START=$begin","END=$end",('title='+$chapters[$i][1]))
}
$meta=Join-Path $folder '章节.txt'
[IO.File]::WriteAllLines($meta,$metadata,[Text.UTF8Encoding]::new($false))
& $ff -hide_banner -loglevel info -nostats -y -i $source -f ffmetadata -i $meta -map 0:v:0 -map 0:a:0 -map_metadata 1 -map_chapters 1 -c:v libx264 -preset fast -crf 16 -threads 6 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart $video 2> "$folder/转码.log"
if ($LASTEXITCODE) {throw 'Video export failed'}
& $ff -hide_banner -nostats -xerror -i $video -af volumedetect -f null - 2> "$folder/解码.log"
if ($LASTEXITCODE) {throw 'Video decode failed'}
Get-Content "$folder/解码.log" -Encoding UTF8 | Select-String 'Duration|Video:|Audio:|frame=|_volume'
Get-Item -LiteralPath $video | Select-Object Name,Length
