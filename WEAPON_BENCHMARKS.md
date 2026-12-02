# Weapon benchmark harness

## Run

From PowerShell:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\weapon_benchmark.ps1 -DurationSeconds 90 -Tier 1 -SeedCount 3 -Seed 42130 -Parallelism 3
```

The runner launches isolated headless Godot processes in batches. Each process receives:
- One weapon family only, configured at the requested tier.
- The same seed set across weapon families for comparable wave/enemy random streams.
- The same heuristic bot, duration, game version and fixed simulation rate.
- Its own report directory, stdout/stderr logs and test result.
- Runtime profiler enabled.

The benchmark bot does not buy additional weapons or passive items; XP level-ups still use the standard heuristic. This isolates the weapon while retaining the same movement, wave and level-up systems.

## Metrics

Each run writes `summary.json` and `telemetry/bot_latest.json`. The orchestrator creates `comparison.csv` and `comparison.json` with weapon, tier, seed, duration, wave, kills, bosses, damage taken, remaining HP and profiler snapshot.

Compare medians and distributions across seeds. One short run is diagnostic only, not a balance verdict. Compare tier-to-tier separately from weapon-to-weapon. The all-weapons loadout should be benchmarked as a separate stress scenario, not mixed with isolated DPS runs.

## Latest calibration

Two final matched parallel batches were completed after projectile travel distance was linked to effective weapon range: all 10 weapon families at T1 and T5, each 3 seeds × 45 simulated seconds, parallelism 3. See `reports/WEAPON_TIER_SHOP_BALANCE_2026-12-02.md` for median kill counts and interpretation. Tier 5 improved median kills for all 10 families. These are throughput samples, not final balance certification.

Headless timings are CPU/simulation timings. They do not measure browser GPU rendering or real GUI frame pacing.
