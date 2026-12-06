param(
    [string[]]$Checks = @('check_story_flow', 'check_narrative', 'check_save_ui', 'check_save', 'check_release_rfix', 'check_music', 'check_marks_kit', 'check_fun_upgrade'),
    [switch]$All,
    [int]$TimeoutSeconds = 7200,
    [ValidateRange(1, 8)][int]$Jobs = 3
)
$ErrorActionPreference = 'Stop'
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
        $running += [PSCustomObject]@{ Check=$check; Process=$process; Out=$stdout; Err=$stderr; Started=[DateTime]::UtcNow }
      }
      foreach ($job in @($running)) {
        $process = $job.Process
        $timedOut = ([DateTime]::UtcNow - $job.Started).TotalSeconds -gt $TimeoutSeconds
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
        $results += [PSCustomObject]@{ Check = $check; Status = $status; ExitCode = $process.ExitCode; Diagnostics = [bool]($text -match '(?m)^ERROR:|^WARNING:'); Leaks = $leaks; Seconds = [Math]::Round(([DateTime]::UtcNow - $job.Started).TotalSeconds, 2); Log = $stdout }
        Write-Output "$check $status"
        $results | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $runRoot 'results.json') -Encoding UTF8
        $running = @($running | Where-Object { $_ -ne $job })
        $process.Dispose()
      }
      if ($running.Count) { Start-Sleep -Milliseconds 100 }
    }
} finally {
    $env:APPDATA = $originalAppData
    $results | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $runRoot 'results.json') -Encoding UTF8
}
Write-Output "Logs: $runRoot"
Write-Output ('Summary: {0} passed, {1} failed, {2} timed out, {3} with leak diagnostics' -f @($results | Where-Object Status -eq 'PASS').Count, @($results | Where-Object Status -eq 'FAIL').Count, @($results | Where-Object Status -eq 'TIMEOUT').Count, @($results | Where-Object Leaks).Count)
if (@($results | Where-Object Status -ne 'PASS').Count) { exit 1 }
