param([string]$Python='python')
# Use the supplied static fonts and a print weight of the variable Song face.
# Re-encode the five full frames for PDF storage. Originals remain unchanged.
$ErrorActionPreference='Stop'
$project=(Resolve-Path "$PSScriptRoot/../..").Path
$work=Join-Path $project '制作记录/R9/定版'
$source=Join-Path $project '实机照片/R9/定版'
$assets=Join-Path $work '说明底稿'
New-Item -ItemType Directory -Path $assets -Force | Out-Null
$ff=(Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (!$ff) { $ff=& python -c 'import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())' }
foreach($frame in @('界面/留景·暮秋黄昏','图鉴/背换剑1','图鉴/背换剑2','图鉴/背换剑3','界面/设置·天时景致')){
    $name=Split-Path -Leaf $frame
    & $ff -hide_banner -loglevel error -y -i "$source/$frame.png" -frames:v 1 -pix_fmt yuvj444p -q:v 2 -update 1 "$assets/$name.jpg"
    if ($LASTEXITCODE) {throw "Missing PDF source frame $frame"}
}
$prior=$env:PYTHONPATH
try {
    if(Test-Path -LiteralPath "$project/制作记录/R6/work/lib/fontTools"){
        $env:PYTHONPATH="$project/制作记录/R6/work/lib"+[IO.Path]::PathSeparator+$prior
    }
    & $Python "$PSScriptRoot/guide.py"
    if ($LASTEXITCODE) {throw 'Guide verification failed'}
} finally {$env:PYTHONPATH=$prior}
pdftoppm -scale-to 950 -png "$work/游玩说明.pdf" "$assets/预览"
if ($LASTEXITCODE) {throw 'PDF render failed'}
