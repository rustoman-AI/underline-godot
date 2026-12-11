param(
    [string[]]$Checks = @('check_story_flow', 'check_narrative', 'check_save_ui', 'check_save', 'check_release_rfix', 'check_music', 'check_marks_kit', 'check_fun_upgrade', 'check_achievements', 'check_neighbor_events', 'check_run_order'),
    [switch]$All,
    # 0 uses the per-check limits below; a number applies that limit to every check.
    [int]$TimeoutSeconds = 0,
    [ValidateRange(1, 8)][int]$Jobs = 3
)
$ErrorActionPreference = 'Stop'
# Per-check time limits in seconds. A check that runs past its limit is killed and reported TIMEOUT, so one
# stuck check cannot hold the whole suite. Limits are about three times the usual run on this machine.
$DefaultTimeout = 600
$CheckTimeouts = @{
    'bot_run' = 1800
    'check_balance' = 900
    'check_book_of_laws' = 900
    'check_feel' = 1200
    'check_fun_balance' = 1500
    'check_living' = 1200
    'check_room_trace' = 600
    'check_save' = 600
}
function Get-CheckTimeout([string]$name) {
    if ($TimeoutSeconds -gt 0) { return $TimeoutSeconds }
    if ($CheckTimeouts.ContainsKey($name)) { return $CheckTimeouts[$name] }
    return $DefaultTimeout
}
$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot
$engine = $env:GODOT
if (-not $engine) { $engine = Join-Path $projectRoot '.tools/godot/Godot_v4.7.2-stable_win64_console.exe' }
if (-not (Test-Path -LiteralPath $engine)) { throw 'Set GODOT to the Godot console executable.' }
# The Windows console launcher can exit before its child closes redirected files.
# Start the engine itself so timeouts and exit codes describe the actual test.
$directEngine = $engine -replace '_console\.exe$', '.exe'
if ($directEngine -ne $engine -and (Test-Path -LiteralPath $directEngine)) { $engine = $directEngine }
if ($All) {
    $Checks = @('bot_run') + @(Get-ChildItem sim/check_*.gd | Sort-Object Name | ForEach-Object BaseName | Where-Object { $_ -ne 'check_living' }) + @('check_living')
}
foreach ($check in $Checks) {
    if ($check -notmatch '^(check_[a-z_]+|bot_run)$' -or -not (Test-Path -LiteralPath "sim/$check.gd")) {
        throw "Unknown check: $check"
    }
}
# results.json is rewritten after every check. Write a temp file and move it into place, retrying while
# another process (a viewer, a watcher script) has the file open, so reading it never stops the suite.
function Save-Results($rows) {
    $target = Join-Path $runRoot 'results.json'
    $temp = "$target.tmp"
    @($rows) | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $temp -Encoding UTF8
    for ($try = 0; $try -lt 20; $try++) {
        try { Move-Item -LiteralPath $temp -Destination $target -Force -ErrorAction Stop; return }
        catch { Start-Sleep -Milliseconds 250 }
    }
    Write-Warning "results.json is locked; latest results are in $temp"
}
$runRoot = Join-Path $projectRoot ('build/checks/' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $PID)
New-Item -ItemType Directory -Force $runRoot | Out-Null
$originalAppData = $env:APPDATA
$results = @()
$running = @()
$next = 0
try {
    while ($next -lt $Checks.Count -or $running.Count) {
      while ($next -lt $Checks.Count -and $running.Count -lt $Jobs) {
        $check = $Checks[$next]
        # Living measures sub-millisecond frame costs. Other engines can preempt
        # its timing sample; keep that rendered benchmark exclusive.
        if (($check -eq 'check_living' -and $running.Count) -or @($running | Where-Object Check -eq 'check_living').Count) { break }
        $next++
        # Godot resolves user:// under APPDATA on Windows. Isolate every process from player data.
        $env:APPDATA = Join-Path $runRoot "$check-userdata"
        New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
        $stdout = Join-Path $runRoot "$check.out.log"
        $stderr = Join-Path $runRoot "$check.err.log"
        $arguments = '--headless --path "{0}" -s "res://sim/{1}.gd"' -f $projectRoot, $check
        if ($check -in @('check_pressure_rings', 'check_living')) {
            $arguments = '--rendering-method gl_compatibility --rendering-driver opengl3 --path "{0}" -s "res://sim/{1}.gd"' -f $projectRoot, $check
        }
        if ($check -eq 'check_living') { $arguments += ' -- --living-test' }
        if ($check -eq 'check_feel') { $arguments += ' -- --feel-test' }
        $process = Start-Process -FilePath $engine -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        # Retain the native handle so Windows PowerShell keeps the exit code after exit.
        $null = $process.Handle
        $running += [PSCustomObject]@{ Check=$check; Process=$process; Out=$stdout; Err=$stderr; Started=[DateTime]::UtcNow; Limit=(Get-CheckTimeout $check) }
      }
      foreach ($job in @($running)) {
        $process = $job.Process
        $timedOut = ([DateTime]::UtcNow - $job.Started).TotalSeconds -gt $job.Limit
        if (-not $process.HasExited -and -not $timedOut) { continue }
        if ($timedOut -and -not $process.HasExited) {
            # This is the engine process itself, not the console launcher.
            # Kill through the retained owned-process handle; taskkill may need
            # credentials in a restricted Windows desktop session.
            try { $process.Kill() } catch { if (-not $process.HasExited) { throw } }
        }
        $process.WaitForExit()
        $check = $job.Check
        $stdout = $job.Out
        $stderr = $job.Err
        $text = [IO.File]::ReadAllText($stdout) + [IO.File]::ReadAllText($stderr)
        $bad = $timedOut -or $process.ExitCode -ne 0 -or $text -cmatch '(?m)^FAIL\b|\bFAILED\b|SCRIPT ERROR|Parse Error'
        $leaks = [bool]($text -match 'RID.*leaked|ObjectDB instances were leaked|resources still in use|Leaked instance:|Tween.*invalid|Tween.*started with no Tweeners|Lambda capture.*freed')
        $bad = $bad -or $leaks
        $status = if ($timedOut) { 'TIMEOUT' } elseif ($bad) { 'FAIL' } else { 'PASS' }
        $results += [PSCustomObject]@{ Check = $check; Status = $status; ExitCode = $process.ExitCode; Diagnostics = [bool]($text -match '(?m)^ERROR:|^WARNING:'); Leaks = $leaks; Seconds = [Math]::Round(([DateTime]::UtcNow - $job.Started).TotalSeconds, 2); Limit = $job.Limit; Log = $stdout }
        if ($timedOut) { Write-Output "$check $status after $($job.Limit) s" } else { Write-Output "$check $status" }
        Save-Results $results
        $running = @($running | Where-Object { $_ -ne $job })
        $process.Dispose()
      }
      if ($running.Count) { Start-Sleep -Milliseconds 100 }
    }
} finally {
    $env:APPDATA = $originalAppData
    Save-Results $results
}
Write-Output "Logs: $runRoot"
Write-Output ('Summary: {0} passed, {1} failed, {2} timed out, {3} with leak diagnostics' -f @($results | Where-Object Status -eq 'PASS').Count, @($results | Where-Object Status -eq 'FAIL').Count, @($results | Where-Object Status -eq 'TIMEOUT').Count, @($results | Where-Object Leaks).Count)
if (@($results | Where-Object Status -ne 'PASS').Count) { exit 1 }
