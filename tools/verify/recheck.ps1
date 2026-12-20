param(
  [ValidateSet('clockwork','visible','settings','window','journey','shots','performance','profile')]
  [string]$Case='clockwork',
  [switch]$Release
)
# One fresh, isolated run. A release run always uses the ZIP extraction.
$ErrorActionPreference='Stop'
$project=(Resolve-Path -LiteralPath "$PSScriptRoot/../..").Path
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$target=if($Release){'解压'}else{'工程'}
$folder=Join-Path $project "制作记录/R9/复跑/$stamp-$target-$Case"
$images=Join-Path $folder 'images'
$script=if($Case -eq 'profile'){'performance'}else{$Case}
$driver=(Resolve-Path -LiteralPath "$PSScriptRoot/$script.gd").Path
$exe=if($Release){
  (Resolve-Path -LiteralPath "$project/制作记录/R9/发行复测/槐渡问剑_R9/槐渡问剑.exe").Path
}else{
  (Resolve-Path -LiteralPath "$project/engine/Godot_v4.5.2-stable_win64_console.exe").Path
}
$base=if($Release){Split-Path $exe}else{$project}
New-Item -ItemType Directory -Path $images -Force | Out-Null
$priorWork=$env:HDWORK
$priorImages=$env:HDSHOTS
try {
  $env:HDWORK=$folder
  $env:HDSHOTS=$images
  $options=if($Case -eq 'clockwork'){@('--headless')}else{@('--position','-5200,-4000')}
  $options=@($options)
  if(!$Release){$options+=@('--path',$project)}
  $mode=@()
  switch ($Case) {
    'shots' {
      $options+=@('--audio-driver','Dummy','--disable-render-loop','--fixed-fps','120')
      $mode=@('offscreen','walk','sword','duel','angles','range')
    }
    'settings' {
      $options+=@('--audio-driver','Dummy','--disable-render-loop','--fixed-fps','60')
      $mode=@('offscreen')
    }
    'window' {$options+=@('--audio-driver','Dummy')}
    'performance' {$mode=@('soak','book')}
    'profile' {$mode=@('soak','book','profile')}
    {$_ -in @('visible','journey')} {$options+=@('--audio-driver','Dummy','--fixed-fps','60')}
  }
  $options+=@('--script',$driver)
  $runs=if($Case -eq 'window') {2}else{1}
  for ($index=0;$index -lt $runs;$index++) {
    if($index -gt 0){ $mode=@('restart'); $log=Join-Path $folder 'restart.log' }
    else { $log=Join-Path $folder "$script.log" }
    $argv=@('--log-file',$log)+$options
    if($mode.Count){$argv+=@('--')+$mode}
    $line=($argv | ForEach-Object {'"'+$_+'"'}) -join ' '
    $process=Start-Process -FilePath $exe -WindowStyle Hidden -WorkingDirectory $base -ArgumentList $line -Wait -PassThru
    $lines=Get-Content -LiteralPath $log -Encoding utf8
    $lines | Select-String '^(CLOCKWORK|VERDICT|CHECKS|END|SETTINGS|WINDOW checks|LIVE all|LIVE practice|LIVE duel|ERROR|SCRIPT ERROR|FAIL)'
    if ($process.ExitCode -or ($lines -match '^(ERROR|SCRIPT ERROR|FAIL)')) {
      throw "Test failed. See $log"
    }
    if(!($lines -match '^(CLOCKWORK tests=|VERDICT PASS|CHECKS |END |SETTINGS checks=|WINDOW checks=|LIVE all )')){
      throw "Test did not finish. See $log"
    }
  }
  Write-Host $folder
} finally {
  $env:HDWORK=$priorWork
  $env:HDSHOTS=$priorImages
}
