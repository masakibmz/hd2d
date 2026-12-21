# Windows PowerShell. Keep even a minimized renderer inside an invisible parent.
param([Parameter(Mandatory)][string]$Work, [switch]$Smoke)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
$engine=Join-Path $root 'engine/Godot_v4.5.2-stable_win64.exe'
$env:HDWORK=[IO.Path]::GetFullPath($Work)
$env:APPDATA=Join-Path $env:HDWORK 'appdata'
$env:HDSHOTS=Join-Path $env:HDWORK 'stills'
$env:R13_SMOKE=if ($Smoke) {'1'} else {$null}
New-Item -ItemType Directory -Force -Path $env:APPDATA,$env:HDSHOTS | Out-Null
$log=Join-Path $env:HDWORK 'capture.log'
$mixer=Join-Path $env:HDWORK 'mix.avi'
if(Test-Path -LiteralPath $mixer){throw 'Select a fresh capture directory.'}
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
        '--log-file',"`"$log`"", '--quit-after','8000','--write-movie',"`"$mixer`"",
        '--script','tools/verify/r13_capture.gd')
    $child=Start-Process -FilePath $engine -WorkingDirectory $root -ArgumentList $opts -WindowStyle Hidden -PassThru
    while(!$child.WaitForExit(250)){[System.Windows.Forms.Application]::DoEvents()}
    if($child.ExitCode -ne 0){throw "Renderer failed. See $log"}
} finally {
    $parent.Dispose()
}
$lines=Get-Content -Encoding utf8 -LiteralPath $log
if(!($lines -match 'R13 MIX .* failures=0') -or ($lines -match 'ERROR:')){throw "Incomplete capture. See $log"}
$lines | Select-String 'R13 MIX'
