$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$repoRoot = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $repoRoot 'logs\ui_log_check'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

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
    $cmdArgs = @(
      'test',
      'integration_test/meaning_transition_test.dart',
      '-d',
      'windows'
    )
    if ($null -ne $cfg.Flag) {
      $cmdArgs += "--dart-define=$($cfg.Flag)=true"
    }

    & flutter @cmdArgs 2>&1 | ForEach-Object { "$_" } | Set-Content -Path $logPath -Encoding UTF8
    $exitCode = $LASTEXITCODE

    $logCount = @(
      Select-String -Path $logPath -SimpleMatch 'SetInheritedOpacity' -ErrorAction SilentlyContinue
    ).Count

    $status = if ($exitCode -eq 0) { 'lulus' } else { "gagal ($exitCode)"; $hasFailure = $true }
    $rows += [pscustomobject]@{
      Konfigurasi = $cfg.Label
      JumlahLog   = $logCount
      HasilUji    = $status
    }

    if ($null -eq $rendererLine) {
      $match = Select-String -Path $logPath -Pattern 'Using the Impeller|rendering backend|Impeller|Skia|OpenGLES|Vulkan|Software' -ErrorAction SilentlyContinue | Select-Object -First 1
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
