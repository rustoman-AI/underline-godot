# Slow balance job: 120-seed loss bands, run before a release. Not part of tools/check.ps1 or -All.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools/check_slow.ps1
# Runs check_book_of_laws --seeds=120 (careful, watch, chapel, market, fun off) and check_fun_balance --seeds=120
# (careful, expander, follower, fun on) side by side, each with its own user folder. About 15 minutes on this machine.
# Bands live in the checks (LOSS_BANDS_120, BANDS_120); docs/SLOW_CHECKS.md says where they came from.
# Logs and results.json go to build/checks/slow-<stamp>/. Exit code 1 if either check fails or times out.
param([int]$TimeoutSeconds = 2400)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot
$engine = $env:GODOT
if (-not $engine) { $engine = Join-Path $projectRoot '.tools/godot/Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $engine)) { throw 'Set GODOT to the Godot console executable.' }
$directEngine = $engine -replace '_console\.exe$', '.exe'
if ($directEngine -ne $engine -and (Test-Path -LiteralPath $directEngine)) { $engine = $directEngine }
$runs = @(
    @{ Check = 'check_book_of_laws'; Args = '--seeds=120' },
    @{ Check = 'check_fun_balance'; Args = '--seeds=120' }
)
$runRoot = Join-Path $projectRoot ('build/checks/slow-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $PID)
New-Item -ItemType Directory -Force $runRoot | Out-Null
$originalAppData = $env:APPDATA
$jobs = @()
try {
    foreach ($run in $runs) {
        $check = $run.Check
        # Godot resolves user:// under APPDATA on Windows. Keep each run away from player data.
        $env:APPDATA = Join-Path $runRoot "$check-userdata"
        New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
        $stdout = Join-Path $runRoot "$check.out.log"
        $stderr = Join-Path $runRoot "$check.err.log"
        $arguments = '--headless --path "{0}" -s "res://sim/{1}.gd" -- {2}' -f $projectRoot, $check, $run.Args
        $process = Start-Process -FilePath $engine -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        $null = $process.Handle
        $jobs += [PSCustomObject]@{ Check = $check; Process = $process; Out = $stdout; Err = $stderr; Started = [DateTime]::UtcNow }
    }
} finally {
    $env:APPDATA = $originalAppData
}
$results = @()
foreach ($job in $jobs) {
    $left = [Math]::Max(1, $TimeoutSeconds - ([DateTime]::UtcNow - $job.Started).TotalSeconds)
    $timedOut = -not $job.Process.WaitForExit([int]($left * 1000))
    if ($timedOut) { try { $job.Process.Kill() } catch { } ; $job.Process.WaitForExit() }
    $text = [IO.File]::ReadAllText($job.Out) + [IO.File]::ReadAllText($job.Err)
    $bad = $timedOut -or $job.Process.ExitCode -ne 0 -or $text -cmatch '(?m)^FAIL\b|\bFAILED\b|SCRIPT ERROR|Parse Error'
    $status = if ($timedOut) { 'TIMEOUT' } elseif ($bad) { 'FAIL' } else { 'PASS' }
    $results += [PSCustomObject]@{ Check = $job.Check; Status = $status; ExitCode = $job.Process.ExitCode; Seconds = [Math]::Round(([DateTime]::UtcNow - $job.Started).TotalSeconds, 1); Log = $job.Out }
    Write-Output "$($job.Check) $status"
    # The loss lines, so the numbers are on screen without opening the log.
    [IO.File]::ReadAllLines($job.Out) | Where-Object { $_ -match '^(careful|watch|chapel|market|expander|follower|band |  run error)' -or $_ -match '^careful \d+/' } | ForEach-Object { Write-Output "  $_" }
}
@($results) | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $runRoot 'results.json') -Encoding UTF8
Write-Output "Logs: $runRoot"
if (@($results | Where-Object Status -ne 'PASS').Count) { exit 1 }
