param([switch]$Profile)

$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoRoot = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $repoRoot 'logs\ui_log_check'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

$buildFlag = if ($Profile) { '--profile' } else { '--debug' }
$runnerSubdir = if ($Profile) { 'Profile' } else { 'Debug' }
$exePath = Join-Path $repoRoot "build\windows\x64\runner\$runnerSubdir\arcana_table.exe"

$configs = @(
  @{ Label = 'tanpa flag'; Flag = $null; LogFile = 'default.log' },
  @{ Label = 'NO_FADE_CARD'; Flag = 'NO_FADE_CARD'; LogFile = 'NO_FADE_CARD.log' },
  @{ Label = 'NO_FADE_SPLIT'; Flag = 'NO_FADE_SPLIT'; LogFile = 'NO_FADE_SPLIT.log' },
  @{ Label = 'NO_FADE_MINI'; Flag = 'NO_FADE_MINI'; LogFile = 'NO_FADE_MINI.log' },
  @{ Label = 'NO_FADE_ALL'; Flag = 'NO_FADE_ALL'; LogFile = 'NO_FADE_ALL.log' }
)

$rows = @()
$hasFailure = $false
$rendererLine = $null

Push-Location $repoRoot
try {
  foreach ($cfg in $configs) {
    $logPath = Join-Path $logDir $cfg.LogFile
    $outPath = "$logPath.out"
    $errPath = "$logPath.err"

    $buildArgs = @(
      'build',
      'windows',
      $buildFlag,
      '-t',
      'integration_test/meaning_transition_test.dart',
      '--dart-define=UI_LOG_EXIT=true'
    )
    if ($null -ne $cfg.Flag) {
      $buildArgs += "--dart-define=$($cfg.Flag)=true"
    }

    $buildLines = & flutter @buildArgs 2>&1 | ForEach-Object { "$_" }
    $buildExit = $LASTEXITCODE

    if ($buildExit -ne 0 -or -not (Test-Path $exePath)) {
      $buildLines | Set-Content -Path $logPath -Encoding UTF8
      $hasFailure = $true
      $rows += [pscustomobject]@{
        Konfigurasi = $cfg.Label
        JumlahLog   = 0
        HasilUji    = "gagal (build $buildExit)"
      }
      continue
    }

    if (Test-Path $outPath) { Remove-Item $outPath -Force }
    if (Test-Path $errPath) { Remove-Item $errPath -Force }

    $proc = Start-Process -FilePath $exePath `
      -WorkingDirectory (Split-Path -Parent $exePath) `
      -PassThru `
      -RedirectStandardOutput $outPath `
      -RedirectStandardError $errPath
    $null = $proc.Handle
    $finished = $proc.WaitForExit(60000)
    if (-not $finished) {
      $proc.Kill()
      $null = $proc.WaitForExit(5000)
    }

    $combined = @()
    $combined += "=== BUILD ($buildFlag) ==="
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

    $logCount = @(
      Select-String -Path $logPath -SimpleMatch 'SetInheritedOpacity' -ErrorAction SilentlyContinue
    ).Count

    $passedMarker = Select-String -Path $logPath -SimpleMatch 'UI_LOG_TEST_PASSED' -Quiet -ErrorAction SilentlyContinue
    if (-not $finished) {
      $status = 'gagal (timeout)'
      $hasFailure = $true
    } elseif ($proc.ExitCode -eq 0 -and $passedMarker) {
      $status = 'lulus'
    } else {
      $status = "gagal ($($proc.ExitCode))"
      $hasFailure = $true
    }

    $rows += [pscustomobject]@{
      Konfigurasi = $cfg.Label
      JumlahLog   = $logCount
      HasilUji    = $status
    }

    if ($null -eq $rendererLine) {
      $match = Select-String -Path $logPath -Pattern 'Using the Impeller|rendering backend|OpenGLES|Vulkan|Skia|Software' -ErrorAction SilentlyContinue | Select-Object -First 1
      if ($null -ne $match) {
        $rendererLine = $match.Line.Trim()
      }
    }
  }
}
finally {
  Pop-Location
}

Write-Output 'konfigurasi | jumlah log | hasil uji'
Write-Output '--- | ---: | ---'
foreach ($r in $rows) {
  Write-Output "$($r.Konfigurasi) | $($r.JumlahLog) | $($r.HasilUji)"
}
Write-Output "Log disimpan di: $logDir"
if ($null -ne $rendererLine) {
  Write-Output "Renderer terdeteksi: $rendererLine"
}

if ($hasFailure) {
  exit 1
}
exit 0
