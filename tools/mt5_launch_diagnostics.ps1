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
function Get-Mt5LogFiles([string]$Root) {
    $found=@()
    foreach ($data in @(Get-Mt5DataRoots $Root)) {
        $dirs=@(@{name="terminal_logs";path=(Join-Path $data "Logs")},@{name="tester_logs";path=(Join-Path $data "Tester\logs")},@{name="mql_logs";path=(Join-Path $data "MQL5\Logs")})
        $tester=Join-Path $data "Tester"
        if (Test-Path -LiteralPath $tester) {
            foreach ($agent in @(Get-ChildItem -LiteralPath $tester -Directory -Filter "Agent-*" -ErrorAction SilentlyContinue)) {
                $dirs+=@{name="agent_logs";path=(Join-Path $agent.FullName "logs")}
            }
        }
        foreach ($d in $dirs) {
            if (!(Test-Path -LiteralPath $d.path)) { continue }
            foreach ($file in @(Get-ChildItem -LiteralPath $d.path -Filter "*.log" -File -ErrorAction SilentlyContinue)) {
                $found+=@{category=$d.name;file=$file}
            }
        }
    }
    return $found
}
# Allow-list the historical allow-listed symbol, date and integer fields of documented tester notices.
# Never include the journal timestamp, broker/account/host names, or any raw line.
function Get-Mt5FallbackEvent([string]$Line) {
    $date='[0-9]{4}\.[0-9]{2}\.[0-9]{2}'
    $time='[0-9]{2}:[0-9]{2}(?::[0-9]{2})?'
    $prefix='(?i)\b(?<symbol>EURUSD|GBPUSD|XAUUSD|BTCUSD|US500|XTIUSD|USOIL|SP500|USTEC|ETHUSD|BTCUSDT|BTCUSDm|WTI|XBRUSD)\s*:\s*'
    $interval=[regex]::Match($Line,$prefix+"(?<from>$date) $time\s*-\s*(?<to>$date) $time\s+real ticks (?<kind>absent|discarded) for (?<count>[0-9]{1,9}) minutes? (?:of|out of) (?<total>[0-9]{1,9}) total minute bars")
    if ($interval.Success) {
        $count=[long]$interval.Groups["count"].Value;$total=[long]$interval.Groups["total"].Value
        if ($total -le 0 -or $count -gt $total) {return $null}
        return [ordered]@{scope="interval_minutes";symbol=$interval.Groups["symbol"].Value.ToUpperInvariant();kind=$interval.Groups["kind"].Value.ToLowerInvariant();from=$interval.Groups["from"].Value;to=$interval.Groups["to"].Value;minutes=$count;total_minutes=$total;whole_days=$null}
    }
    $days=[regex]::Match($Line,$prefix+"(?<from>$date) $time\s*-\s*(?<to>$date) $time\s+real ticks (?<kind>absent|discarded) for (?<days>[0-9]{1,5}) whole days?")
    if ($days.Success) {
        return [ordered]@{scope="interval_days";symbol=$days.Groups["symbol"].Value.ToUpperInvariant();kind=$days.Groups["kind"].Value.ToLowerInvariant();from=$days.Groups["from"].Value;to=$days.Groups["to"].Value;minutes=$null;total_minutes=$null;whole_days=[int]$days.Groups["days"].Value}
    }
    $day=[regex]::Match($Line,$prefix+"(?<day>$date) $time\s*-\s*real ticks (?<kind>absent|discarded) for (?<count>[0-9]{1,4}) minutes? (?:of|out of) (?<total>[0-9]{1,4}) total minute bars within a day")
    if ($day.Success) {
        $count=[int]$day.Groups["count"].Value;$total=[int]$day.Groups["total"].Value
        if ($total -le 0 -or $total -gt 1440 -or $count -gt $total) {return $null}
        return [ordered]@{scope="day_minutes";symbol=$day.Groups["symbol"].Value.ToUpperInvariant();kind=$day.Groups["kind"].Value.ToLowerInvariant();from=$day.Groups["day"].Value;to=$day.Groups["day"].Value;minutes=$count;total_minutes=$total;whole_days=$null}
    }
    $whole=[regex]::Match($Line,$prefix+"(?<day>$date) $time\s*-\s*(?<kind>no real ticks|all (?:the )?real ticks discarded) within a day")
    if ($whole.Success) {
        $kind=if ($whole.Groups["kind"].Value -match '^no') {"absent"} else {"discarded"}
        return [ordered]@{scope="whole_day";symbol=$whole.Groups["symbol"].Value.ToUpperInvariant();kind=$kind;from=$whole.Groups["day"].Value;to=$whole.Groups["day"].Value;minutes=$null;total_minutes=$null;whole_days=1}
    }
    return $null
}
function Read-Mt5LogScan($File,[long]$Offset,[string]$ExpectedExpertTag="") {
    # Stream every appended line, not just the first 256 KiB. No raw line leaves this function.
    # An oversized, replaced, still-growing or unreadable journal fails closed.
    $scan=[ordered]@{complete=$false;lines=0;bytes=0;login_or_authorization=$false;connection_error=$false;history_error=$false;initialization_error=$false;tester_started=$false;real_tick_model_seen=$false;generated_tick_fallback_seen=$false;tester_finished=$false;unique_test_tag_seen=$false;fallback_notice_count=0;fallback_unclassified_count=0;fallback_events=@()}
    $stream=$null;$reader=$null
    try {
        $stream=[IO.File]::Open($File.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
        $length=$stream.Length
        $scan.bytes=$length-$Offset
        if ($Offset -lt 0 -or $Offset -gt $length -or $scan.bytes -gt 67108864) {return $scan}
        if ($Offset -eq $length) {$scan.complete=$true;return $scan}
        $prefix=New-Object byte[] 2;$null=$stream.Read($prefix,0,2)
        $encoding=[Text.Encoding]::UTF8
        if (($prefix[0] -eq 255 -and $prefix[1] -eq 254) -or ($prefix[0] -ne 0 -and $prefix[1] -eq 0)) {$encoding=[Text.Encoding]::Unicode}
        elseif (($prefix[0] -eq 254 -and $prefix[1] -eq 255) -or ($prefix[0] -eq 0 -and $prefix[1] -ne 0)) {$encoding=[Text.Encoding]::BigEndianUnicode}
        $stream.Position=$Offset
        $reader=[IO.StreamReader]::new($stream,$encoding,$true,65536,$true)
        $tagRegex=$(if ($ExpectedExpertTag) {[regex]::Escape($ExpectedExpertTag)} else {""})
        while ($null -ne ($line=$reader.ReadLine())) {
            $scan.lines++
            if ($line.Length -gt 1048576) {return $scan}
            if ($line -match '(?i)authorization failed|login failed|no account|not authorized|invalid account|no trading account|account not specified') {$scan.login_or_authorization=$true}
            if ($line -match '(?i)no connection|not connected|connection failed|network unavailable') {$scan.connection_error=$true}
            if ($line -match '(?i)no history|history.*(failed|unavailable)|no tick data|not enough data') {$scan.history_error=$true}
            if ($line -match '(?i)initialization failed|cannot start|failed to start|critical error') {$scan.initialization_error=$true}
            # MT5's generic "ticks generated" summary is not evidence of fallback.
            # Explicit absence/discard/generation notices are conservatively treated as fallback.
            if ($line -match '(?i)real ticks.*(absent|not available|missing|discarded)|no real ticks within a day|every tick generation (?:was )?used|generated ticks (?:were )?used (?:instead|for)') {
                $scan.generated_tick_fallback_seen=$true;$scan.fallback_notice_count++
                $event=Get-Mt5FallbackEvent $line
                if ($event -and $scan.fallback_events.Count -lt 8000) {$scan.fallback_events+=,$event}
                else {$scan.fallback_unclassified_count++}
            }
            if ($tagRegex -and $line -match $tagRegex) {$scan.unique_test_tag_seen=$true}
            if ($line -match '(?i)testing started|test started|start testing|testing of Experts.*started') {$scan.tester_started=$true}
            if ($line -match '(?i)every tick based on real ticks|generating based on real ticks') {$scan.real_tick_model_seen=$true}
            if ($line -match '(?i)\btest(?:ing)?\b.*\b(?:finished|passed)\b') {$scan.tester_finished=$true}
        }
        if ($stream.Length -eq $length) {$scan.complete=$true}
    } catch { } finally {if ($reader) {$reader.Dispose()};if ($stream) {$stream.Dispose()}}
    return $scan
}
function Get-Mt5SafeEvidence([string]$Root,[datetime]$Since,$Baseline,[string]$ExpectedExpertTag="") {
    $categories=[ordered]@{login_or_authorization=$false;connection_error=$false;history_error=$false;initialization_error=$false;tester_started=$false;real_tick_model_seen=$false;generated_tick_fallback_seen=$false;tester_finished=$false;unique_test_tag_seen=$false;log_evidence_incomplete=$false}
    $sources=[ordered]@{terminal_logs=0;tester_logs=0;agent_logs=0;mql_logs=0;fresh_log_lines=0;fresh_log_bytes=0;incomplete_log_files=0;fallback_notice_count=0;fallback_unclassified_count=0;matched_data_roots=@(Get-Mt5DataRoots $Root).Count}
    $fallbackByKey=@{}
    foreach ($item in @(Get-Mt5LogFiles $Root)) {
        $file=$item.file
        $offset=0
        if ($Baseline.ContainsKey($file.FullName)) {$offset=[long]$Baseline[$file.FullName]}
        if ($file.LastWriteTimeUtc -lt $Since.AddSeconds(-2)) {continue}
        if ($file.Length -eq $offset) {continue}
        $scan=Read-Mt5LogScan $file $offset $ExpectedExpertTag
        if (!$scan.complete) {$categories.log_evidence_incomplete=$true;$sources.incomplete_log_files++}
        $sources[$item.category]++
        $sources.fresh_log_lines+=$scan.lines
        $sources.fresh_log_bytes+=[Math]::Max(0,$scan.bytes)
        $sources.fallback_notice_count+=$scan.fallback_notice_count
        $sources.fallback_unclassified_count+=$scan.fallback_unclassified_count
        foreach ($event in $scan.fallback_events) {
            $key=($event.Values -join "|")
            if (!$fallbackByKey.ContainsKey($key) -and $fallbackByKey.Count -lt 8000) {$fallbackByKey[$key]=$event}
            elseif (!$fallbackByKey.ContainsKey($key)) {$sources.fallback_unclassified_count++}
        }
        foreach ($name in @("login_or_authorization","connection_error","history_error","initialization_error","generated_tick_fallback_seen")) {
            if ($scan[$name]) {$categories[$name]=$true}
        }
        # Model/start/finish evidence is considered only in a fresh tester/agent journal
        # containing this run's unique expert tag, never an unrelated terminal log.
        if ($scan.complete -and $scan.unique_test_tag_seen -and $item.category -in @("tester_logs","agent_logs")) {
            $categories.unique_test_tag_seen=$true
            foreach ($name in @("tester_started","real_tick_model_seen","tester_finished")) {
                if ($scan[$name]) {$categories[$name]=$true}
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
    return @{log_sources=$sources;categories=$categories;fallback_events=@($fallbackByKey.Values | Sort-Object from,to,scope,kind);application_event_hints=$events}
}
function Invoke-Mt5Launch([string]$Terminal,[string[]]$Arguments,[int]$TimeoutSeconds,[string]$WorkingDirectory,[string]$ExpectedExpertTag="") {
    $baseline=@{}
    foreach ($item in @(Get-Mt5LogFiles (Split-Path -Parent $Terminal))) {$baseline[$item.file.FullName]=$item.file.Length}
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
    $evidence=Get-Mt5SafeEvidence -Root (Split-Path -Parent $Terminal) -Since $since -Baseline $baseline -ExpectedExpertTag $ExpectedExpertTag
    return @{started=$started;terminal_exited=$exited;exit_code=$code;exit_hex=(Get-Mt5ExitHex $code);elapsed_seconds=[Math]::Round($watch.Elapsed.TotalSeconds,2);timed_out=($started -and !$exited -and !$launchError);session_id=$session;window_observed=$window;launch_error_type=$launchError;evidence=$evidence}
}
