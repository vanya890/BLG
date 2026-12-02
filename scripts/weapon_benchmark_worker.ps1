param(
    [Parameter(Mandatory=$true)][string]$WeaponId,
    [Parameter(Mandatory=$true)][int]$Tier,
    [Parameter(Mandatory=$true)][int]$Seed,
    [Parameter(Mandatory=$true)][int]$DurationSeconds,
    [Parameter(Mandatory=$true)][string]$RunDirectory
)
$ErrorActionPreference = "Stop"
$project = "S:\Work\brotato-like-game"
$godot = "S:\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
$telemetry = Join-Path $RunDirectory "telemetry"
New-Item -ItemType Directory -Path $telemetry -Force | Out-Null
$env:BOT_REPORT_DIR = $telemetry
$env:BOT_ENABLED = "1"
$env:BOT_RANDOM = "0"
$env:BENCH_WEAPON_ID = $WeaponId
$env:BENCH_WEAPON_TIER = [string]$Tier
$env:PROFILER_ENABLED = "1"
$env:TEST_ENABLED = "1"
$env:TEST_START = "first_wave"
$env:TEST_END = "duration"
$env:TEST_TARGET = [string]$DurationSeconds
$env:TEST_SEED = [string]$Seed
$env:TEST_RESULT_PATH = Join-Path $RunDirectory "test_result.json"
$stdout = Join-Path $RunDirectory "stdout.log"
$stderr = Join-Path $RunDirectory "stderr.log"
$argsList = @("--headless", "--fixed-fps", "60", "--path", $project, "--", "--bot")
$proc = Start-Process -FilePath $godot -ArgumentList $argsList -WorkingDirectory $project -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
$finished = $proc.WaitForExit(($DurationSeconds + 180) * 1000)
if (-not $finished) {
    try { $proc.Kill() } catch {}
    $proc.WaitForExit()
    $state = "TIMED_OUT"
    $exitCode = -1
} else {
    $proc.Refresh()
    $exitCode = [int]$proc.ExitCode
    $state = if ($exitCode -eq 0) { "EXITED" } else { "FAILED" }
}
$botReportPath = Join-Path $telemetry "bot_latest.json"
$botReport = $null
if (Test-Path -LiteralPath $botReportPath) {
    try { $botReport = Get-Content -LiteralPath $botReportPath -Raw | ConvertFrom-Json } catch {}
}
$testResult = $null
if (Test-Path -LiteralPath $env:TEST_RESULT_PATH) {
    try { $testResult = Get-Content -LiteralPath $env:TEST_RESULT_PATH -Raw | ConvertFrom-Json } catch {}
}
if ($finished) {
    $state = if ($exitCode -eq 0 -and $null -ne $testResult -and $testResult.status -eq "PASSED") { "PASSED" } else { "FAILED" }
}
$summary = [pscustomobject]@{
    weapon_id = $WeaponId
    tier = $Tier
    seed = $Seed
    duration_seconds = $DurationSeconds
    state = $state
    exit_code = $exitCode
    wave = if ($null -ne $testResult) { $testResult.wave } elseif ($null -ne $botReport) { $botReport.wave } else { $null }
    kills = if ($null -ne $testResult) { $testResult.kills } elseif ($null -ne $botReport) { $botReport.kills } else { $null }
    bosses_killed = if ($null -ne $testResult) { $testResult.bosses_killed } elseif ($null -ne $botReport) { $botReport.bosses_killed } else { $null }
    damage_taken = if ($null -ne $botReport) { $botReport.damage_taken } else { $null }
    player_hp = if ($null -ne $testResult) { $testResult.hp } elseif ($null -ne $botReport) { $botReport.hp } else { $null }
    profiler = if ($null -ne $botReport) { $botReport.performance.runtime_profiler } else { $null }
    test_result = $testResult
}
$summary | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $RunDirectory "summary.json") -Encoding UTF8
