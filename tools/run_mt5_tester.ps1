param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$Expert,
    [ValidateSet("EURUSD","GBPUSD","XAUUSD","BTCUSD","US500","XTIUSD","USOIL","SP500","USTEC","ETHUSD","BTCUSDT","BTCUSDm","WTI","XBRUSD",IgnoreCase=$false)][string]$Symbol="EURUSD",
    [string]$TestFrom="2025.01.01",
    [string]$TestTo="2026.12.30",
    [ValidateRange(30,3600)][int]$TimeoutSeconds=180,
    [string]$OutputDirectory=(Join-Path $PWD "native-tester-output"),
    [switch]$DisposableCi,
    [switch]$UseDemoSecrets
)
$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "mt5_launch_diagnostics.ps1")
. (Join-Path $PSScriptRoot "mt5_readiness.ps1")
$terminal=(Resolve-Path -LiteralPath $Terminal).Path
$expert=(Resolve-Path -LiteralPath $Expert).Path
$root=Split-Path -Parent $terminal
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$out=(Resolve-Path -LiteralPath $OutputDirectory).Path
$window=Get-Mt5TestWindow $TestFrom $TestTo
$status=[ordered]@{
    schema=2;status="blocked_not_started";symbol=$Symbol;period="H4";model=4;from=$window.from;to=$window.to;scope=$window.scope
    credential_fields_supplied=[bool]$UseDemoSecrets;report_exists=$false;report_verified=$false;launch=$null;readiness=$null;readiness_checks=$null;configuration=$null;report_validation=$null
}
$tag="risktrend-"+[Guid]::NewGuid().ToString("N")
$eaDir=Join-Path $root "MQL5\Experts\$tag"
$profiles=Join-Path $root "MQL5\Profiles\Tester"
$set="$tag.set"
$config=Join-Path ([IO.Path]::GetTempPath()) "$tag.ini"
$report=Join-Path $root "$tag.htm"
try {
    if ($DisposableCi -and ($env:GITHUB_ACTIONS -ne "true" -or !$env:RUNNER_TEMP -or !$root.StartsWith($env:RUNNER_TEMP+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase))) {throw "CI mode requires a fresh disposable runner."}
    if (Get-Process terminal64 -ErrorAction SilentlyContinue) {throw "Close terminals in the dedicated test environment."}
    if (!(Test-Path -LiteralPath (Join-Path $root "MQL5\Include\Trade\Trade.mqh"))) {throw "Portable standard library not initialized."}
    $common=Get-Mt5BrokerCommon ([bool]$UseDemoSecrets)
    $diagnosticPath=Join-Path $out "startup-diagnostics.json"
    if (Test-Path -LiteralPath $diagnosticPath) {
        $diagnostic=Get-Content -LiteralPath $diagnosticPath -Raw | ConvertFrom-Json
        $fresh=$false
        try {
            $age=([DateTimeOffset]::UtcNow-([DateTimeOffset]$diagnostic.generated_utc)).TotalMinutes
            $fresh=($age -ge -0.1 -and $age -le 15 -and $diagnostic.schema -eq 5 -and $diagnostic.symbol -ceq $Symbol -and $diagnostic.from -ceq $window.from -and $diagnostic.to -ceq $window.to -and $diagnostic.terminal_identity -eq (Get-Mt5TerminalIdentity $terminal) -and $diagnostic.demo_secret_fields_supplied -eq [bool]$UseDemoSecrets)
        } catch { }
        if ($fresh) {$status.readiness=$diagnostic.readiness}
    }
    $r=$status.readiness
    $checks=Get-Mt5ReadinessChecks $r $Symbol $window
    $status.readiness_checks=$checks
    $blocker=Get-Mt5ReadinessBlocker $r $checks
    if ($blocker) {
        $status.status=$blocker
        throw "Strategy Tester not launched: $blocker. See sanitized readiness evidence."
    }
    New-Item -ItemType Directory -Force -Path $eaDir,$profiles | Out-Null
    Copy-Item -LiteralPath $expert -Destination (Join-Path $eaDir "RiskTrend.ex5")
    "InpEnableEntries=true||false||0||true||N" | Set-Content -LiteralPath (Join-Path $profiles $set) -Encoding Unicode
    @"
$common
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
FromDate=$($window.from)
ToDate=$($window.to)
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
    $status.configuration=@{unicode_bom=$true;working_directory="terminal_installation";expert_present=(Test-Path -LiteralPath (Join-Path $eaDir "RiskTrend.ex5"));inputs_present=(Test-Path -LiteralPath (Join-Path $profiles $set));config_sha256=$(if (!$UseDemoSecrets) {(Get-FileHash -LiteralPath $config -Algorithm SHA256).Hash} else {$null});expert_sha256=(Get-FileHash -LiteralPath $expert -Algorithm SHA256).Hash;normal_chart_trading_disabled=$true;local_agents_only=$true;entries_enabled_only_in_tester=$true}
    $status.status="blocked_no_verified_report"
    $status.launch=Invoke-Mt5Launch -Terminal $terminal -Arguments @("/portable","/config:`"$config`"") -TimeoutSeconds $TimeoutSeconds -WorkingDirectory $root -ExpectedExpertTag $tag
    $status.report_exists=Test-Path -LiteralPath $report
    if ($status.report_exists -and $status.launch.terminal_exited -and $status.launch.exit_code -eq 0) {
        # The unique report never goes to the public artifact. No raw account data is returned.
        Copy-Item -LiteralPath $report -Destination (Join-Path $out "report.htm") -Force
        $verification=& python (Join-Path $PSScriptRoot "verify_mt5_report.py") $report --symbol $Symbol --from-date $window.from --to-date $window.to
        if ($LASTEXITCODE -ne 0) {throw "Report verifier failed."}
        $v=$verification | ConvertFrom-Json
        $status.report_validation=$v
        $journal=$status.launch.evidence.categories
        $modelEvidence=($v.report_explicit_real_tick_model -or ($journal.unique_test_tag_seen -and $journal.tester_started -and $journal.real_tick_model_seen -and $journal.tester_finished))
        $status.report_validation | Add-Member -NotePropertyName model_confirmed -NotePropertyValue $modelEvidence
        # Report must be fresh, match requested data and inputs, and have independent model evidence.
        # Any detected generated-tick fallback prevents automatic acceptance.
        if ($v.matched_report -and $modelEvidence -and !$journal.generated_tick_fallback_seen -and !$journal.log_evidence_incomplete -and !($checks.Values -contains $false)) {
            $status.report_verified=$true;$status.status="verified_report_manual_performance_review_required"
        } elseif ($v.matched_report -and $modelEvidence -and !$journal.log_evidence_incomplete -and $journal.generated_tick_fallback_seen) {
            $status.status="report_created_real_tick_fallback_detected"
        } else {$status.status="report_created_unverified"}
    }
} finally {
    Remove-Item -LiteralPath $config -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $profiles $set) -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $eaDir -Recurse -Force -ErrorAction SilentlyContinue
    $status | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $out "status.json") -Encoding utf8
    $status | ConvertTo-Json -Depth 12
}
if (!$status.report_verified) {throw "Strategy Tester not verified: $($status.status). See sanitized startup-diagnostics.json and status.json."}
