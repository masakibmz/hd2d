# Execute from the repository root in PowerShell 7. Godot's parent stays invisible.
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
if($root -ne $PWD.Path){throw 'Run at project root'}
$old=@{}
foreach($key in 'NODE_PATH','HDWORK','HDSHOTS','APPDATA','HD_BENCH','HD_LITE'){
    $old[$key]=[Environment]::GetEnvironmentVariable($key)
}
try {
$env:HDWORK=Join-Path $PWD ('build/r16-'+[guid]::NewGuid().ToString('N'))
$env:HDSHOTS=Join-Path $env:HDWORK shots
$env:APPDATA=Join-Path $env:HDWORK appdata
New-Item -ItemType Directory -Path $env:APPDATA,$env:HDSHOTS -Force | Out-Null
New-Item -ItemType File -Path "$env:HDWORK/.gdignore" | Out-Null
$env:HD_BENCH=$null
$env:HD_LITE=$null
$engine=(Resolve-Path 'engine/Godot_v4.5.2-stable_win64.exe').Path
Write-Output $env:HDWORK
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
$opts=@('--wid', "$parentId", '--single-window', '--position','-5200,-4000','--resolution','320x136','--disable-vsync','--audio-driver','Dummy','--fixed-fps','60','--log-file',"`"$env:HDWORK/frame.log`"")
$opts+=@('--path','.','--disable-render-loop','--quit-after','4000','--script','tools/verify/r16_sample.gd','--')
foreach($tier in 'lite','quality'){
$opts[([array]::IndexOf($opts,'--log-file')+1)]="`"$env:HDWORK/$tier.log`""
$take=$opts+@("--$tier")
$child=Start-Process -FilePath $engine -ArgumentList $take -WindowStyle Hidden -PassThru
while(!$child.WaitForExit(250)){[System.Windows.Forms.Application]::DoEvents()}
if($child.ExitCode -ne 0){throw 'Capture failed'}
$log=Get-Content -Encoding UTF8 -LiteralPath "$env:HDWORK/$tier.log"
$frames=if($tier -eq 'lite'){8}else{4}
if(($log -match 'ERROR:') -or !($log -match "PHOTOS frames=$frames .*failures=0")){throw "Check $tier.log"}
}
}finally{$parent.Dispose()}
if(Test-Path -LiteralPath 'build/r15/node_modules'){
    $env:NODE_PATH=(Resolve-Path 'build/r15/node_modules').Path+';'+$env:NODE_PATH
}
node tools/verify/r16_preview.mjs $env:HDWORK $env:HDSHOTS
if($LASTEXITCODE){throw 'Page generation failed'}
node tools/verify/r16_preview_check.cjs
if($LASTEXITCODE){throw 'Page verification failed'}
} finally {
    foreach($key in $old.Keys){[Environment]::SetEnvironmentVariable($key,$old[$key])}
}
