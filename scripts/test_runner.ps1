[CmdletBinding()]
param(
    [ValidateSet("startup", "bot-survival", "wave-progression", "boss-spawn", "kill-count", "death", "custom")]
    [string]$Scenario = "bot-survival",
    [ValidateSet("bot", "headless")]
    [string]$Mode = "bot",
    [ValidateSet("ready", "first_wave", "first_kill")]
    [string]$StartCondition = "first_wave",
    [ValidateSet("duration", "wave", "kills", "death", "shop", "boss_spawn", "first_kill", "startup")]
    [string]$EndCondition = "duration",
    [double]$TargetValue = 0,
    [int]$TimeoutSeconds = 240,
    [int]$Seed = 0,
    [switch]$ListScenarios,
    [string]$StatusRunId,
    [int]$TailLines = 30,
    [switch]$Worker,
    [string]$RunDir,
    [string]$LockPath
)

$ErrorActionPreference = "Stop"
$project = "S:\Work\brotato-like-game"
$godot = "S:\Programs\Godot\Godot_v4.7.2-stable_win64.exe"

function Write-RunStatus([string]$State, [hashtable]$Extra = @{}) {
    $data = @{
        run_id = (Split-Path -Leaf $RunDir)
        scenario = $Scenario
        mode = $Mode
        start_condition = $StartCondition
        end_condition = $EndCondition
        target_value = $TargetValue
        state = $State
        updated_at = (Get-Date).ToString("o")
    }
    foreach ($key in $Extra.Keys) { $data[$key] = $Extra[$key] }
    $tmp = Join-Path $RunDir "status.json.tmp"
    $dst = Join-Path $RunDir "status.json"
    $data | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $tmp -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $dst -Force
}

if (-not $Worker -and $ListScenarios) {
    @(
        [pscustomobject]@{ name = "startup"; description = "Initialize the main scene without starting gameplay" },
        [pscustomobject]@{ name = "bot-survival"; description = "Run the bot for a configured amount of game time" },
        [pscustomobject]@{ name = "wave-progression"; description = "Reach a target wave number" },
        [pscustomobject]@{ name = "boss-spawn"; description = "Stop when a boss spawns" },
        [pscustomobject]@{ name = "kill-count"; description = "Reach a target kill count" },
        [pscustomobject]@{ name = "death"; description = "Wait for player defeat until watchdog timeout" },
        [pscustomobject]@{ name = "custom"; description = "Configure a custom start and end condition" }
    ) | Format-Table -AutoSize
    exit 0
}

if (-not $Worker -and -not [string]::IsNullOrWhiteSpace($StatusRunId)) {
    if ($StatusRunId -notmatch "^[0-9]{8}-[0-9]{6}-[a-f0-9]{8}$") { throw "Invalid RunId." }
    $runDir = Join-Path $project ("reports\\runs\\" + $StatusRunId)
    $statusFile = Join-Path $runDir "status.json"
    if (-not (Test-Path -LiteralPath $statusFile)) { throw "Run status not found: $statusFile" }
    Get-Content -LiteralPath $statusFile -Raw
    foreach ($logName in @("stdout.log", "stderr.log")) {
        $logPath = Join-Path $runDir $logName
        if (Test-Path -LiteralPath $logPath) {
            Write-Output ("--- " + $logName + " (last " + $TailLines + " lines) ---")
            Get-Content -LiteralPath $logPath -Tail ([Math]::Max(1, $TailLines))
        }
    }
    exit 0
}

if (-not $Worker) {
    switch ($Scenario) {
        "startup" { $Mode = "headless"; $StartCondition = "ready"; $EndCondition = "startup"; $TargetValue = 1 }
        "bot-survival" { $Mode = "bot"; $StartCondition = "first_wave"; $EndCondition = "duration"; if ($TargetValue -le 0) { $TargetValue = 180 } }
        "wave-progression" { $Mode = "bot"; $StartCondition = "first_wave"; $EndCondition = "wave"; if ($TargetValue -le 0) { $TargetValue = 3 } }
        "boss-spawn" { $Mode = "bot"; $StartCondition = "first_wave"; $EndCondition = "boss_spawn"; $TargetValue = 1 }
        "kill-count" { $Mode = "bot"; $StartCondition = "first_wave"; $EndCondition = "kills"; if ($TargetValue -le 0) { $TargetValue = 10 } }
        "death" { $Mode = "bot"; $StartCondition = "first_wave"; $EndCondition = "death"; $TargetValue = 1 }
    }
}

function Remove-RunLock {
    if ($LockPath -and (Test-Path -LiteralPath $LockPath)) {
        Remove-Item -LiteralPath $LockPath -Force -ErrorAction SilentlyContinue
    }
}

if ($Worker) {
    try {
        $stdout = Join-Path $RunDir "stdout.log"
        $stderr = Join-Path $RunDir "stderr.log"
        $telemetry = Join-Path $RunDir "telemetry"
        $testResult = Join-Path $RunDir "test_result.json"
        New-Item -ItemType Directory -Path $telemetry -Force | Out-Null

        $env:BOT_REPORT_DIR = $telemetry
        $env:BOT_ENABLED = if ($Mode -eq "bot") { "1" } else { "0" }
        $env:TEST_ENABLED = "1"
        $env:TEST_START = $StartCondition
        $env:TEST_END = $EndCondition
        $env:TEST_TARGET = [string]$TargetValue
        $env:TEST_RESULT_PATH = $testResult
        $env:TEST_SEED = [string]$Seed

        $argsList = @("--headless", "--fixed-fps", "60", "--path", $project)
        if ($Mode -eq "bot") { $argsList += @("--", "--bot") }

        Write-RunStatus "RUNNING" @{
            worker_pid = $PID
            started_at = (Get-Date).ToString("o")
            timeout_seconds = $TimeoutSeconds
            stdout_log = $stdout
            stderr_log = $stderr
            telemetry_dir = $telemetry
            test_result = $testResult
            seed = $Seed
            command = ($argsList -join " ")
        }

        $proc = Start-Process -FilePath $godot -ArgumentList $argsList -WorkingDirectory $project -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        $finished = $proc.WaitForExit($TimeoutSeconds * 1000)
        if (-not $finished) {
            try { $proc.Kill() } catch {}
            $proc.WaitForExit()
            Write-RunStatus "TIMED_OUT" @{
                process_id = $proc.Id
                timeout_seconds = $TimeoutSeconds
                finished_at = (Get-Date).ToString("o")
                error = "External watchdog expired before the configured end trigger."
            }
        } else {
            $proc.Refresh()
            $code = [int]$proc.ExitCode
            $result = $null
            if (Test-Path -LiteralPath $testResult) {
                try { $result = Get-Content -LiteralPath $testResult -Raw | ConvertFrom-Json } catch {}
            }
            $passed = ($code -eq 0 -and $null -ne $result -and $result.status -eq "PASSED")
            $state = if ($passed) { "PASSED" } else { "FAILED" }
            Write-RunStatus $state @{
                process_id = $proc.Id
                exit_code = $code
                finished_at = (Get-Date).ToString("o")
                result = $result
                error = if ($passed) { $null } elseif ($null -eq $result) { "Game exited without a valid test_result.json." } else { "Game process returned exit code $code." }
            }
        }
    } catch {
        Write-RunStatus "WORKER_ERROR" @{ error = $_.Exception.Message; finished_at = (Get-Date).ToString("o") }
        exit 1
    } finally {
        Remove-RunLock
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $godot)) { throw "Godot executable not found: $godot" }
if ($TargetValue -le 0) { throw "TargetValue must be greater than zero." }
if ($TimeoutSeconds -lt 5) { throw "TimeoutSeconds must be at least 5 seconds." }
if ($EndCondition -eq "startup" -and ($Mode -ne "headless" -or $StartCondition -ne "ready")) {
    throw "The startup trigger requires Mode=headless and StartCondition=ready."
}
if ($Mode -eq "headless" -and $EndCondition -ne "startup") {
    throw "Mode=headless supports only the startup trigger; use Mode=bot for gameplay scenarios."
}
if ($EndCondition -eq "wave" -and $TargetValue -lt 2) {
    throw "EndCondition=wave requires TargetValue >= 2 (the current wave number)."
}

$runsRoot = Join-Path $project "reports\runs"
New-Item -ItemType Directory -Path $runsRoot -Force | Out-Null
$LockPath = Join-Path $runsRoot ".active-run.lock"
try {
    $lock = [System.IO.File]::Open($LockPath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
    $lock.Dispose()
} catch {
    throw "Another automated test is active (or a stale lock exists): $LockPath. Check reports/runs and remove the lock only if its worker is no longer running."
}

$runId = (Get-Date -Format "yyyyMMdd-HHmmss") + "-" + ([guid]::NewGuid().ToString("N").Substring(0,8))
$RunDir = Join-Path $runsRoot $runId
New-Item -ItemType Directory -Path $RunDir -Force | Out-Null
Write-RunStatus "QUEUED" @{
    requested_at = (Get-Date).ToString("o")
    timeout_seconds = $TimeoutSeconds
    seed = $Seed
}

$workerArgs = @(
    "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $PSCommandPath,
    "-Worker", "-RunDir", $RunDir, "-LockPath", $LockPath,
    "-Scenario", $Scenario, "-Mode", $Mode,
    "-StartCondition", $StartCondition, "-EndCondition", $EndCondition,
    "-TargetValue", [string]$TargetValue, "-TimeoutSeconds", [string]$TimeoutSeconds,
    "-Seed", [string]$Seed
)
try {
    $workerProcess = Start-Process -FilePath "powershell.exe" -ArgumentList $workerArgs -WindowStyle Hidden -PassThru
} catch {
    Remove-RunLock
    throw
}

[pscustomobject]@{
    run_id = $runId
    scenario = $Scenario
    mode = $Mode
    start_condition = $StartCondition
    end_condition = $EndCondition
    target_value = $TargetValue
    state = "QUEUED"
    worker_pid = $workerProcess.Id
    run_dir = $RunDir
    status_file = (Join-Path $RunDir "status.json")
    test_result = (Join-Path $RunDir "test_result.json")
    stdout_log = (Join-Path $RunDir "stdout.log")
    stderr_log = (Join-Path $RunDir "stderr.log")
    telemetry_dir = (Join-Path $RunDir "telemetry")
} | ConvertTo-Json -Depth 5
