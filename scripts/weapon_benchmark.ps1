# Runs isolated single-weapon bot benchmarks in parallel batches.
[CmdletBinding()]
param(
    [int]$DurationSeconds = 90,
    [ValidateRange(1,5)][int]$Tier = 1,
    [ValidateRange(1,8)][int]$Parallelism = 3,
    [ValidateRange(1,20)][int]$SeedCount = 3,
    [int]$Seed = 42130
)
$ErrorActionPreference = "Stop"
$project = "S:\Work\brotato-like-game"
$worker = Join-Path $project "scripts\weapon_benchmark_worker.ps1"
$weapons = @("sidearm","shotgun","railgun","orbital","flamethrower","tesla_coil","grenade_launcher","artillery","boomerang","scrap_blade")
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$root = Join-Path $project ("reports\weapon_benchmarks\" + $stamp)
New-Item -ItemType Directory -Path $root -Force | Out-Null
$jobs = @()
$index = 0
foreach ($weapon in $weapons) {
    for ($seedIndex = 0; $seedIndex -lt $SeedCount; $seedIndex++) {
        $runSeed = $Seed + $seedIndex
        $runDir = Join-Path $root ("{0}-T{1}-S{2}" -f $weapon,$Tier,$runSeed)
        New-Item -ItemType Directory -Path $runDir -Force | Out-Null
        $arguments = @("-NoProfile","-ExecutionPolicy","Bypass","-File",$worker,"-WeaponId",$weapon,"-Tier",[string]$Tier,"-Seed",[string]$runSeed,"-DurationSeconds",[string]$DurationSeconds,"-RunDirectory",$runDir)
        $process = Start-Process -FilePath "powershell.exe" -ArgumentList $arguments -WindowStyle Hidden -PassThru
        $jobs += [pscustomobject]@{ process=$process; weapon=$weapon; seed=$runSeed; directory=$runDir }
        if ($jobs.Count -ge $Parallelism) {
            foreach ($job in $jobs) {
                $job.process.WaitForExit(($DurationSeconds + 240) * 1000)
                if (-not $job.process.HasExited) { try { $job.process.Kill() } catch {} }
            }
            $jobs = @()
        }
        $index++
    }
}
foreach ($job in $jobs) {
    $job.process.WaitForExit(($DurationSeconds + 240) * 1000)
    if (-not $job.process.HasExited) { try { $job.process.Kill() } catch {} }
}
$summaryRows = @()
Get-ChildItem -LiteralPath $root -Filter "summary.json" -Recurse | ForEach-Object {
    try { $summaryRows += (Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json) } catch {}
}
$summaryRows | Select-Object weapon_id,tier,seed,duration_seconds,state,exit_code,wave,kills,bosses_killed,damage_taken,player_hp | Export-Csv -LiteralPath (Join-Path $root "comparison.csv") -NoTypeInformation -Encoding UTF8
$summaryRows | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $root "comparison.json") -Encoding UTF8
Write-Output ("Benchmark directory: " + $root)
Write-Output ("Completed runs: " + $summaryRows.Count + " / " + ($weapons.Count * $SeedCount))
