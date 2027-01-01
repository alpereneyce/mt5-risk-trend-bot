# Shared bounded process probe and safe diagnostics; no account, journal text or command lines exported.
function Get-Mt5ExitHex($Code) {
    if ($null -eq $Code) { return $null }
    return ("0x{0:X8}" -f [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Code),0))
}
function Get-Mt5DataRoots([string]$Root) {
    $roots=@($Root)
    $terminalRoot=Join-Path $env:APPDATA "MetaQuotes\Terminal"
    if (Test-Path -LiteralPath $terminalRoot) {
        foreach ($candidate in @(Get-ChildItem -LiteralPath $terminalRoot -Directory -ErrorAction SilentlyContinue)) {
            $origin=Join-Path $candidate.FullName "origin.txt"
            if (Test-Path -LiteralPath $origin) {
                $value=(Get-Content -LiteralPath $origin -Raw -ErrorAction SilentlyContinue)
                if ($value -and $value.Trim().TrimEnd('\') -eq $Root.TrimEnd('\')) { $roots+=$candidate.FullName }
            }
        }
    }
    return @($roots | Select-Object -Unique)
}
function Get-Mt5SafeEvidence([string]$Root,[datetime]$Since) {
    $categories=[ordered]@{login_or_authorization=$false;connection_error=$false;history_error=$false;initialization_error=$false;tester_started=$false;real_tick_model_seen=$false;generated_tick_fallback_seen=$false;tester_finished=$false}
    $sources=[ordered]@{terminal_logs=0;tester_logs=0;agent_logs=0;mql_logs=0;fresh_log_lines=0;matched_data_roots=0}
    foreach ($data in @(Get-Mt5DataRoots $Root)) {
        $sources.matched_data_roots++
        $dirs=@(@{name="terminal_logs";path=(Join-Path $data "Logs")},@{name="tester_logs";path=(Join-Path $data "Tester\logs")},@{name="mql_logs";path=(Join-Path $data "MQL5\Logs")})
        $tester=Join-Path $data "Tester"
        if (Test-Path -LiteralPath $tester) {
            foreach ($agent in @(Get-ChildItem -LiteralPath $tester -Directory -Filter "Agent-*" -ErrorAction SilentlyContinue)) {
                $dirs+=@{name="agent_logs";path=(Join-Path $agent.FullName "logs")}
            }
        }
        foreach ($d in $dirs) {
            if (!(Test-Path -LiteralPath $d.path)) { continue }
            $files=@(Get-ChildItem -LiteralPath $d.path -Filter "*.log" -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTimeUtc -ge $Since })
            $sources[$d.name]+=$files.Count
            foreach ($file in $files) {
                # Only coarse categories; raw text may contain account IDs, server names, tokens.
                # Logs modified during launch can include older lines, so these are hints not definitive per-run proof.
                $tail=@(Get-Content -LiteralPath $file.FullName -Tail 250 -ErrorAction SilentlyContinue)
                $sources.fresh_log_lines+=$tail.Count
                $j=$tail -join "`n"
                if ($j -match '(?i)authorization failed|login failed|no account|not authorized|invalid account') {$categories.login_or_authorization=$true}
                if ($j -match '(?i)no connection|not connected|connection failed|network unavailable') {$categories.connection_error=$true}
                if ($j -match '(?i)no history|history.*(failed|unavailable)|no tick data|not enough data') {$categories.history_error=$true}
                if ($j -match '(?i)initialization failed|cannot start|failed to start|critical error') {$categories.initialization_error=$true}
                if ($j -match '(?i)testing started|test started|start testing') {$categories.tester_started=$true}
                if ($j -match '(?i)every tick based on real ticks|real ticks based') {$categories.real_tick_model_seen=$true}
                if ($j -match '(?i)real ticks.*(absent|not available|missing)|generated ticks|ticks generated') {$categories.generated_tick_fallback_seen=$true}
                if ($j -match '(?i)testing finished|test finished|test passed') {$categories.tester_finished=$true}
            }
        }
    }
    $events=@()
    try {
        $ev=@(Get-WinEvent -FilterHashtable @{LogName="Application";Id=1000,1001,1002;StartTime=$Since.ToLocalTime()} -ErrorAction Stop)
        foreach ($e in $ev) {
            if ($e.Message -notmatch '(?i)\bterminal64\.exe\b') {continue}
            $xml=[xml]$e.ToXml();$fields=@{}
            foreach ($item in @($xml.Event.EventData.Data)) { if ($item.Name) {$fields[$item.Name]=[string]$item.'#text'} }
            $code=$fields.ExceptionCode;if ($code -notmatch '^(0x)?[0-9a-fA-F]{8}$') {$code=$null}
            $module=$fields.ModuleName;if ($module -notmatch '^[A-Za-z0-9_.-]{1,80}$') {$module=$null}
            $events+=@{id=$e.Id;exception_code=$code;module_name=$module}
        }
    } catch { }
    return @{log_sources=$sources;categories=$categories;application_event_hints=$events}
}
function Invoke-Mt5Launch([string]$Terminal,[string[]]$Arguments,[int]$TimeoutSeconds,[string]$WorkingDirectory) {
    $since=[DateTime]::UtcNow
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $p=$null;$exited=$false;$code=$null;$started=$false;$session=$null;$window=$false;$launchError=$null
    try {
        $p=Start-Process -FilePath $Terminal -ArgumentList $Arguments -WorkingDirectory $WorkingDirectory -PassThru
        $started=$true;$session=$p.SessionId
        $deadline=[DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
        do {
            if ($p.WaitForExit(250)) {$exited=$true;$code=$p.ExitCode;break}
            $p.Refresh()
            if ($p.MainWindowHandle -ne [IntPtr]::Zero) {$window=$true}
        } while ([DateTime]::UtcNow -lt $deadline)
    } catch { $launchError=$_.Exception.GetType().Name }
    finally {
        $watch.Stop()
        # Only the process started here; no global kill on an operator machine.
        if ($p -and !$p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; $null=$p.WaitForExit(5000) }
    }
    $evidence=Get-Mt5SafeEvidence -Root (Split-Path -Parent $Terminal) -Since $since
    return @{started=$started;terminal_exited=$exited;exit_code=$code;exit_hex=(Get-Mt5ExitHex $code);elapsed_seconds=[Math]::Round($watch.Elapsed.TotalSeconds,2);timed_out=($started -and !$exited -and !$launchError);session_id=$session;window_observed=$window;launch_error_type=$launchError;evidence=$evidence}
}
