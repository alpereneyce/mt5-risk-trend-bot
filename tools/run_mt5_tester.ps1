param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$Expert,
    [ValidateSet("EURUSD")][string]$Symbol="EURUSD",
    [ValidateRange(30,3600)][int]$TimeoutSeconds=180,
    [string]$OutputDirectory=(Join-Path $PWD "native-tester-output"),
    [switch]$DisposableCi
)
$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "mt5_launch_diagnostics.ps1")
$terminal=(Resolve-Path -LiteralPath $Terminal).Path
$expert=(Resolve-Path -LiteralPath $Expert).Path
$root=Split-Path -Parent $terminal
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$out=(Resolve-Path -LiteralPath $OutputDirectory).Path
$status=[ordered]@{
    schema=2;status="blocked_not_started";symbol=$Symbol;period="H4";model=4;from="2025.01.01";to="2026.12.30"
    credential_fields_supplied=$false;report_exists=$false;report_verified=$false;launch=$null;readiness=$null;readiness_checks=$null;configuration=$null;report_validation=$null
}
$tag="risktrend-"+[Guid]::NewGuid().ToString("N")
$eaDir=Join-Path $root "MQL5\Experts\$tag"
$profiles=Join-Path $root "MQL5\Profiles\Tester"
$set="$tag.set"
$config=Join-Path $out "$tag.ini"
$report=Join-Path $root "$tag.htm"
try {
    if ($DisposableCi -and ($env:GITHUB_ACTIONS -ne "true" -or !$env:RUNNER_TEMP -or !$root.StartsWith($env:RUNNER_TEMP+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase))) {throw "CI mode requires a fresh disposable runner."}
    if (Get-Process terminal64 -ErrorAction SilentlyContinue) {throw "Close terminals in the dedicated test environment."}
    if (!(Test-Path -LiteralPath (Join-Path $root "MQL5\Include\Trade\Trade.mqh"))) {throw "Portable standard library not initialized."}
    $diagnosticPath=Join-Path $out "startup-diagnostics.json"
    if (Test-Path -LiteralPath $diagnosticPath) {
        $diagnostic=Get-Content -LiteralPath $diagnosticPath -Raw | ConvertFrom-Json
        $status.readiness=$diagnostic.readiness
    }
    $r=$status.readiness
    $checks=[ordered]@{terminal_script_executed=($null -ne $r);demo_account=$false;connected=$false;live_trading_disabled=$false;eurusd_available=$false;d1_warmup=$false;h4_samples=$false;real_tick_samples=$false}
    if ($r) {
        $checks.demo_account=($r.account_present -eq 1 -and $r.demo_account -eq 1)
        $checks.connected=($r.connected -eq 1)
        $checks.live_trading_disabled=($r.live_trading_allowed -eq 0)
        $checks.eurusd_available=($r.eurusd_chart -eq 1 -and $r.symbol_selected -eq 1)
        $checks.d1_warmup=($r.d1_warmup_bars -ge 202)
        $checks.h4_samples=($r.h4_start_sample_bars -gt 0 -and $r.h4_end_sample_bars -gt 0)
        $checks.real_tick_samples=($r.start_minute_ticks -gt 0 -and $r.end_minute_ticks -gt 0)
    }
    $status.readiness_checks=$checks
    # A known real account or enabled normal-chart trading is prohibited even in diagnostic mode.
    if ($r -and (($r.account_present -eq 1 -and $r.demo_account -ne 1) -or $r.live_trading_allowed -ne 0)) {
        $status.status="blocked_unsafe_account_or_live_permission";throw "Non-demo account or normal-chart trading permission."
    }
    if (!$DisposableCi -and ($checks.Values -contains $false)) {
        $status.status="blocked_demo_or_history_preflight";throw "Dedicated demo connection and sampled history/ticks must pass preflight."
    }
    New-Item -ItemType Directory -Force -Path $eaDir,$profiles | Out-Null
    Copy-Item -LiteralPath $expert -Destination (Join-Path $eaDir "RiskTrend.ex5")
    "InpEnableEntries=true||false||0||true||N" | Set-Content -LiteralPath (Join-Path $profiles $set) -Encoding Unicode
    @"
[Experts]
Enabled=0
AllowLiveTrading=0
AllowDllImport=0
[Tester]
Expert=$tag\RiskTrend
ExpertParameters=$set
Symbol=$Symbol
Period=H4
Model=4
ExecutionMode=0
Optimization=0
FromDate=2025.01.01
ToDate=2026.12.30
ForwardMode=0
Deposit=10000
Currency=USD
Leverage=1:100
Report=$tag.htm
ReplaceReport=0
ShutdownTerminal=1
UseLocal=1
UseRemote=0
UseCloud=0
Visual=0
"@ | Set-Content -LiteralPath $config -Encoding Unicode
    $status.configuration=@{unicode_bom=$true;working_directory="terminal_installation";expert_present=(Test-Path -LiteralPath (Join-Path $eaDir "RiskTrend.ex5"));inputs_present=(Test-Path -LiteralPath (Join-Path $profiles $set));config_sha256=(Get-FileHash -LiteralPath $config -Algorithm SHA256).Hash;expert_sha256=(Get-FileHash -LiteralPath $expert -Algorithm SHA256).Hash;normal_chart_trading_disabled=$true;local_agents_only=$true;entries_enabled_only_in_tester=$true}
    $status.status="blocked_no_verified_report"
    $status.launch=Invoke-Mt5Launch -Terminal $terminal -Arguments @("/portable","/config:`"$config`"") -TimeoutSeconds $TimeoutSeconds -WorkingDirectory $root
    $status.report_exists=Test-Path -LiteralPath $report
    if ($status.report_exists -and $status.launch.terminal_exited -and $status.launch.exit_code -eq 0) {
        # The unique report never goes to the public artifact. No raw account data is returned.
        Copy-Item -LiteralPath $report -Destination (Join-Path $out "report.htm") -Force
        $verification=& python (Join-Path $PSScriptRoot "verify_mt5_report.py") $report --symbol $Symbol
        if ($LASTEXITCODE -ne 0) {throw "Report verifier failed."}
        $v=$verification | ConvertFrom-Json
        $status.report_validation=$v
        # Log-tail categories can contain pre-existing events; only explicit model field
        # in a uniquely generated report is accepted automatically. Otherwise manual review.
        if ($v.matched_report -and $v.report_explicit_real_tick_model -and !($checks.Values -contains $false)) {
            $status.report_verified=$true;$status.status="verified_report_manual_performance_review_required"
        } else {$status.status="report_created_unverified"}
    }
} finally {
    Remove-Item -LiteralPath (Join-Path $profiles $set) -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $eaDir -Recurse -Force -ErrorAction SilentlyContinue
    $status | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $out "status.json") -Encoding utf8
    $status | ConvertTo-Json -Depth 12
}
if (!$status.report_verified) {throw "Strategy Tester not verified: $($status.status). See sanitized startup-diagnostics.json and status.json."}
