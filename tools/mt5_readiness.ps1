# Pure readiness gates and optional demo-only credentials (never print credential values).
function Get-Mt5TerminalIdentity([string]$Terminal) {
    $hash=[Security.Cryptography.SHA256]::Create()
    try {
        $text=$Terminal.ToLowerInvariant()+"|"+(Get-FileHash -LiteralPath $Terminal -Algorithm SHA256).Hash
        return [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($text))).Replace("-","")
    } finally {$hash.Dispose()}
}
function Get-Mt5BrokerCommon([bool]$UseDemoSecrets) {
    if (!$UseDemoSecrets) { return "" }
    if ($env:GITHUB_ACTIONS -ne "true" -or $env:GITHUB_EVENT_NAME -ne "workflow_dispatch" -or $env:GITHUB_REF -ne "refs/heads/main") {
        throw "Demo credentials may only be supplied to a manually dispatched main-branch Actions run."
    }
    $login=$env:MT5_DEMO_LOGIN;$server=$env:MT5_DEMO_SERVER;$password=$env:MT5_DEMO_INVESTOR_PASSWORD
    if ($login -notmatch '^[1-9][0-9]{0,17}$' -or $server -notmatch '^[A-Za-z0-9.-]+(:[0-9]{1,5})?$' -or
        [string]::IsNullOrWhiteSpace($password) -or $password -match '[\r\n\x00]' -or $password.Trim() -ne $password) {
        throw "Missing or invalid demo-only Actions secrets (values are not printed)."
    }
    # Only an operator-provided read-only investor password for an isolated DEMO account.
    # No cert secrets, no live order permission, no saved password.
    return @"
[Common]
Login=$login
Server=$server
Password=$password
KeepPrivate=0
"@
}
function Get-Mt5ReadinessChecks($Readiness,[string]$ExpectedSymbol="EURUSD",$Window=(Get-Mt5TestWindow "2025.01.01" "2026.12.30")) {
    $r=$Readiness
    $checks=[ordered]@{terminal_script_executed=($null -ne $r);demo_account=$false;connected=$false;live_trading_disabled=$false;symbol_available=$false;window_matches=$false;d1_warmup=$false;h4_samples=$false;real_tick_samples=$false}
    if ($r) {
        $checks.demo_account=($r.account_present -eq 1 -and $r.demo_account -eq 1)
        $checks.connected=($r.connected -eq 1)
        $checks.live_trading_disabled=($r.live_trading_allowed -eq 0)
        $checks.symbol_available=($r.anchor_chart -eq 1 -and $r.allowed_chart -eq 1 -and $r.sample_symbol -ceq $ExpectedSymbol -and $r.symbol_selected -eq 1)
        $start=$Window.from_unix;$end=$Window.to_unix
        $checks.window_matches=($r.window_from -eq $start -and $r.window_to -eq $end)
        $checks.d1_warmup=($r.history_samples_attempted -eq 1 -and $r.d1_warmup_bars -ge 202)
        $checks.h4_samples=($r.history_samples_attempted -eq 1 -and $r.h4_start_sample_bars -gt 0 -and $r.h4_end_sample_bars -gt 0)
        $checks.real_tick_samples=($r.history_samples_attempted -eq 1 -and $r.start_minute_ticks -gt 0 -and $r.end_minute_ticks -gt 0 -and
            $r.start_sample_method -in @(1,2) -and $r.end_sample_method -in @(1,2) -and
            $r.start_minute_time -ge $start -and $r.start_minute_time -lt ($start+604800) -and $r.end_minute_time -ge ($end-604800) -and $r.end_minute_time -lt $end)
    }
    return $checks
}
function Get-Mt5ReadinessBlocker($Readiness,$Checks) {
    if (!$Checks.terminal_script_executed) {return "blocked_readiness_script_not_executed"}
    if (!$Checks.live_trading_disabled -or ($Readiness.account_present -eq 1 -and !$Checks.demo_account)) {return "blocked_unsafe_account_or_live_permission"}
    if ($Readiness.account_present -ne 1) {return "blocked_no_demo_account"}
    if (!$Checks.connected) {return "blocked_broker_disconnected"}
    if (!$Checks.symbol_available) {return "blocked_symbol_unavailable"}
    if (!$Checks.window_matches) {return "blocked_readiness_window_mismatch"}
    if (!$Checks.d1_warmup -or !$Checks.h4_samples) {return "blocked_history_samples"}
    if (!$Checks.real_tick_samples) {return "blocked_real_tick_samples"}
    return $null
}


# A separately labelled diagnostic interval may narrow the original research dates.
# Keep the original default and full-history warmup, and never accept injected INI text.
function Get-Mt5TestWindow([string]$From,[string]$To) {
    $culture=[Globalization.CultureInfo]::InvariantCulture
    try {
        $start=[datetime]::ParseExact($From,"yyyy.MM.dd",$culture)
        $end=[datetime]::ParseExact($To,"yyyy.MM.dd",$culture)
    } catch { throw "Date inputs must be valid yyyy.MM.dd dates." }
    if ($start -lt [datetime]"2025-01-01" -or $end -gt [datetime]"2026-12-30" -or ($end-$start).TotalDays -lt 90) {
        throw "Use an interval of at least 90 days within 2025.01.01–2026.12.30."
    }
    return @{from_unix=([DateTimeOffset]([DateTime]::SpecifyKind($start,[DateTimeKind]::Utc))).ToUnixTimeSeconds();to_unix=([DateTimeOffset]([DateTime]::SpecifyKind($end,[DateTimeKind]::Utc))).ToUnixTimeSeconds();from=$start.ToString("yyyy.MM.dd",$culture);to=$end.ToString("yyyy.MM.dd",$culture);scope=$(if ($From -eq "2025.01.01" -and $To -eq "2026.12.30") {"full_period"} else {"diagnostic_subset"})}
}
