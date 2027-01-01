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
function Read-Mt5NewLogText($File,[long]$Offset) {
    # Read only bytes appended since this launch. Bound memory and never emit raw text.
    $stream=$null
    try {
        $stream=[IO.File]::Open($File.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
        if ($Offset -ge $stream.Length) {return ""}
        $prefix=New-Object byte[] 2;$null=$stream.Read($prefix,0,2)
        $encoding=[Text.Encoding]::UTF8
        if ($prefix[0] -eq 255 -and $prefix[1] -eq 254) {$encoding=[Text.Encoding]::Unicode}
        elseif ($prefix[0] -eq 254 -and $prefix[1] -eq 255) {$encoding=[Text.Encoding]::BigEndianUnicode}
        $stream.Position=$Offset
        # MT5 journals normally have BOM. Strip NULs for older bare UTF-16 logs.
        $reader=[IO.StreamReader]::new($stream,$encoding,$true,4096,$true)
        try {
            $buffer=New-Object char[] 262144
            $count=$reader.ReadBlock($buffer,0,$buffer.Length)
            return ([string]::new($buffer,0,$count)).Replace([string][char]0,"")
        } finally {$reader.Dispose()}
    } catch {return ""} finally {if ($stream) {$stream.Dispose()}}
}
function Get-Mt5SafeEvidence([string]$Root,[datetime]$Since,$Baseline,[string]$ExpectedExpertTag="") {
    $categories=[ordered]@{login_or_authorization=$false;connection_error=$false;history_error=$false;initialization_error=$false;tester_started=$false;real_tick_model_seen=$false;generated_tick_fallback_seen=$false;tester_finished=$false;unique_test_tag_seen=$false;log_evidence_incomplete=$false}
    $sources=[ordered]@{terminal_logs=0;tester_logs=0;agent_logs=0;mql_logs=0;fresh_log_lines=0;matched_data_roots=@(Get-Mt5DataRoots $Root).Count}
    foreach ($item in @(Get-Mt5LogFiles $Root)) {
        $file=$item.file
        $offset=0
        if ($Baseline.ContainsKey($file.FullName)) {$offset=[long]$Baseline[$file.FullName]}
        # A truncated/replaced log cannot be treated as reliable appended evidence.
        if ($file.LastWriteTimeUtc -lt $Since.AddSeconds(-2)) {continue}
        if ($file.Length -lt $offset -or $file.Length-$offset -gt 262144) {$categories.log_evidence_incomplete=$true;continue}
        if ($file.Length -eq $offset) {continue}
        $j=Read-Mt5NewLogText $file $offset
        if (!$j) {$categories.log_evidence_incomplete=$true;continue}
        $sources[$item.category]++
        $sources.fresh_log_lines+=@($j -split "\r?\n").Count
        if ($j -match '(?i)authorization failed|login failed|no account|not authorized|invalid account|no trading account|account not specified') {$categories.login_or_authorization=$true}
        if ($j -match '(?i)no connection|not connected|connection failed|network unavailable') {$categories.connection_error=$true}
        if ($j -match '(?i)no history|history.*(failed|unavailable)|no tick data|not enough data') {$categories.history_error=$true}
        if ($j -match '(?i)initialization failed|cannot start|failed to start|critical error') {$categories.initialization_error=$true}
        if ($j -match '(?i)real ticks.*(absent|not available|missing|discarded)|every tick generation used|generated ticks|ticks generated') {$categories.generated_tick_fallback_seen=$true}
        # Require the unique EA folder tag in this appended journal for model/start evidence.
        if ($ExpectedExpertTag -and $item.category -in @("tester_logs","agent_logs") -and $j -match [regex]::Escape($ExpectedExpertTag)) {
            $categories.unique_test_tag_seen=$true
            if ($j -match '(?i)testing started|test started|start testing|testing of Experts.*started') {$categories.tester_started=$true}
            if ($j -match '(?i)every tick based on real ticks|generating based on real ticks') {$categories.real_tick_model_seen=$true}
            if ($j -match '(?i)testing finished|test finished|test passed') {$categories.tester_finished=$true}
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
