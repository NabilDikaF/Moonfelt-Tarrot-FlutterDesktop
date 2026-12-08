$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoRoot = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $repoRoot 'logs\perf_profile'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

$exePath = Join-Path $repoRoot 'build\windows\x64\runner\Profile\moonfelt.exe'
$logPath = Join-Path $logDir 'profile.log'
$outPath = "$logPath.out"
$errPath = "$logPath.err"

Push-Location $repoRoot
try {
  $buildLines = & flutter build windows --profile -t integration_test/perf_profile_test.dart --dart-define=PERF_EXIT=true 2>&1 | ForEach-Object { "$_" }
  $buildExit = $LASTEXITCODE
  if ($buildExit -ne 0 -or -not (Test-Path $exePath)) {
    $buildLines | Set-Content -Path $logPath -Encoding UTF8
    Write-Output "Build profile gagal ($buildExit). Lihat: $logPath"
    exit 1
  }

  if (Test-Path $outPath) { Remove-Item $outPath -Force }
  if (Test-Path $errPath) { Remove-Item $errPath -Force }

  $proc = Start-Process -FilePath $exePath `
    -WorkingDirectory (Split-Path -Parent $exePath) `
    -PassThru `
    -RedirectStandardOutput $outPath `
    -RedirectStandardError $errPath
  $null = $proc.Handle
  $finished = $proc.WaitForExit(90000)
  if (-not $finished) {
    $proc.Kill()
    $null = $proc.WaitForExit(5000)
  }

  $combined = @()
  $combined += '=== BUILD (--profile) ==='
  $combined += $buildLines
  $combined += '=== EXE STDERR ==='
  if (Test-Path $errPath) {
    $combined += Get-Content -Path $errPath -Encoding UTF8 -ErrorAction SilentlyContinue
    Remove-Item $errPath -Force -ErrorAction SilentlyContinue
  }
  $combined += '=== EXE STDOUT ==='
  if (Test-Path $outPath) {
    $combined += Get-Content -Path $outPath -Encoding UTF8 -ErrorAction SilentlyContinue
    Remove-Item $outPath -Force -ErrorAction SilentlyContinue
  }
  $combined | Set-Content -Path $logPath -Encoding UTF8

  $passed = Select-String -Path $logPath -SimpleMatch 'PERF_TEST_PASSED' -Quiet -ErrorAction SilentlyContinue
  $opacityLogs = @(Select-String -Path $logPath -SimpleMatch 'SetInheritedOpacity' -ErrorAction SilentlyContinue).Count
  $phaseLines = Select-String -Path $logPath -Pattern '^PERF_PHASE\|' -ErrorAction SilentlyContinue | ForEach-Object { $_.Line.Trim() }

  Write-Output 'fase | frames | build p50/p95/max (ms) | raster p50/p95/max (ms) | total p50/p95/max (ms) | >16.67ms'
  Write-Output '--- | ---: | --- | --- | --- | ---:'
  foreach ($line in $phaseLines) {
    $parts = $line -split '\|'
    $map = @{}
    foreach ($p in $parts[2..($parts.Length - 1)]) {
      $kv = $p -split '='
      $map[$kv[0]] = $kv[1]
    }
    Write-Output "$($parts[1]) | $($map['frames']) | $($map['build_p50'])/$($map['build_p95'])/$($map['build_max']) | $($map['raster_p50'])/$($map['raster_p95'])/$($map['raster_max']) | $($map['total_p50'])/$($map['total_p95'])/$($map['total_max']) | $($map['over16ms'])"
  }
  Write-Output "SetInheritedOpacity logs: $opacityLogs"
  Write-Output "Log disimpan di: $logPath"

  if (-not $finished -or $proc.ExitCode -ne 0 -or -not $passed) {
    Write-Output "Profile run gagal (finished=$finished exit=$($proc.ExitCode))"
    exit 1
  }
  exit 0
}
finally {
  Pop-Location
}
