# Run under PowerShell on Windows. The invisible parent is never shown.
# Do not use screen capture. The child renderer writes its own SubViewport.
param([string]$Work=$env:HDWORK, [string]$FFmpeg='ffmpeg',[switch]$Film,[switch]$Study,[switch]$R14,[switch]$R15,[switch]$Settle,[string]$Output=$env:HDSHOTS)
$ErrorActionPreference='Stop'
if($R15 -or $R14 -or $Settle){$Study=$true}
if ($Study -and (!$Output -or $Film)) { throw 'Set HDSHOTS and HDWORK for the effects study.' }
if (!$Work) { throw 'Set HDWORK to a new capture directory.' }
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine=Join-Path $root 'engine/Godot_v4.5.2-stable_win64.exe'
$env:HDWORK=[IO.Path]::GetFullPath($Work)
$env:APPDATA=Join-Path $env:HDWORK 'appdata'
$env:HDSHOTS=if ($Output){[IO.Path]::GetFullPath($Output)}else{Join-Path $root '实机照片/R12_御剑'}
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:HDSHOTS | Out-Null
$picture=Join-Path $env:HDWORK 'r12.mjpg'
$mixer=Join-Path $env:HDWORK 'mixer.avi'
$log=Join-Path $env:HDWORK $(if($Film){'movie.log'}else{'photos.log'})
$final=Join-Path $env:HDSHOTS '槐渡问剑·御剑听潮.mp4'
if($Film -and ((Test-Path -LiteralPath $picture) -or (Test-Path -LiteralPath $mixer))){ throw 'Select a fresh capture directory.' }
Add-Type -AssemblyName System.Windows.Forms
$parent=[System.Windows.Forms.Form]::new()
$parent.ShowInTaskbar=$false
$parent.StartPosition='Manual'
$parent.Location=[System.Drawing.Point]::new(-5200,-4000)
$parent.ClientSize=[System.Drawing.Size]::new(320,136)
$parent.WindowState='Minimized'
try {
    $parentId=$parent.Handle.ToInt64()
    if(!$parentId -or $parent.Visible){throw 'No hidden parent.'}
    $opts=@('--path','.', '--wid', "$parentId", '--single-window', '--position','-5200,-4000',
        '--resolution','320x136', '--disable-render-loop', '--disable-vsync', '--fixed-fps','60',
        '--log-file',"`"$log`"", '--quit-after',$(if($Study){'45000'}else{'3000'}))
    if($Study){
        if($R15){$opts+=@('--audio-driver','Dummy','--script','tools/verify/r15_photos.gd','--','--r15-practice')}
        elseif($Settle){$opts+=@('--audio-driver','Dummy','--script','tools/verify/r14_settle.gd','--','--r14-practice')}
        elseif($R14){$opts+=@('--audio-driver','Dummy','--script','tools/verify/r14_photos.gd','--','--r14-practice')}
        else{$opts+=@('--audio-driver','Dummy','--script','tools/verify/sky_study.gd','--','--r12-practice')}
        if($env:HD_LITE){ $opts+='--lite' }
        if($env:HD_VERBOSE){ $opts=@('--verbose')+$opts }
    }
    elseif($Film){ $opts+=@('--write-movie',"`"$mixer`"",'--script','tools/verify/r12_film.gd') }
    else{ $opts+=@('--audio-driver','Dummy','--script','tools/verify/r12_photos.gd') }
    $child=Start-Process -FilePath $engine -WorkingDirectory $root -ArgumentList $opts -WindowStyle Hidden -PassThru
    while(!$child.WaitForExit(250)){[System.Windows.Forms.Application]::DoEvents()}
    if($child.ExitCode -ne 0){throw "MovieWriter failed. See $log"}
} finally {
    $parent.Dispose()
}
$lines=Get-Content -Encoding utf8 -LiteralPath $log
if($Study){
    $lines | Select-String -Pattern 'BENCH|STUDY|ERROR|SCRIPT'
    if(!($lines -match 'SKY STUDY .*failures=0') -or ($lines -match 'ERROR:')){throw "Study failed. See $log"}
    return
}
if(!$Film){
    $lines | Select-String -Pattern "FRAME|R12 STILLS|ERROR|SCRIPT"
    if(!($lines -match 'R12 STILLS .*failures=0') -or ($lines -match 'ERROR:')){throw "Still checks failed. See $log"}
    return
}
$check=$lines | Select-String -Pattern 'R12 FILM (\d+) frames \d+ checks 0 failures'
if(!$check -or ($lines -match 'ERROR:')){throw "Incomplete take. See $log"}
$count=[int]$check.Matches[0].Groups[1].Value
$lines | Select-String -Pattern 'EXPOSURE|CUT |RETURN |TELLS |R12 FILM'
$codec=@('-pix_fmt','yuv420p','-c:v','libx264','-crf','16','-preset','medium')
$available=& $FFmpeg -v error -encoders
if(!($available -match '\blibx264\b')){$codec=@('-pix_fmt','nv12','-c:v','h264_qsv','-global_quality','18','-preset','slow')}
# Remove the warm-up. The offscreen readback trails the mix by one frame.
# 48 kHz / 60 Hz = 800 stereo samples per rendered frame.
$count-=13
$end=($count+12)*800
$video='trim=start_frame=13,setpts=PTS-STARTPTS'
$sound="atrim=start_sample=9600:end_sample=$end,asetpts=PTS-STARTPTS,afade=t=in:st=0:d=0.15"
& $FFmpeg -v error -n -f mjpeg -framerate 60 -i $picture -i $mixer -map 0:v:0 -map 1:a:0 -vf $video -af $sound -r 60 -fps_mode cfr -frames:v $count @codec -c:a aac -b:a 192k -movflags +faststart $final
if($LASTEXITCODE -ne 0){throw 'Transcode failed.'}
Get-Item -LiteralPath $final | Select-Object FullName,Length
