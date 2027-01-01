$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "..\tools\mt5_readiness.ps1")
. (Join-Path $PSScriptRoot "..\tools\mt5_launch_diagnostics.ps1")
function AssertBlocker($r,[string]$Expected) {
    $actual=Get-Mt5ReadinessBlocker $r (Get-Mt5ReadinessChecks $r)
    if ([string]$actual -ne $Expected) {throw "Incorrect readiness classification: expected $Expected, got $actual"}
}
AssertBlocker $null "blocked_readiness_script_not_executed"
$r=@{account_present=0;demo_account=0;connected=0;live_trading_allowed=0;eurusd_chart=1;symbol_selected=1;history_samples_attempted=0;d1_warmup_bars=-1;h4_start_sample_bars=-1;h4_end_sample_bars=-1;start_minute_ticks=-1;end_minute_ticks=-1}
AssertBlocker $r "blocked_no_demo_account"
$r.account_present=1;AssertBlocker $r "blocked_unsafe_account_or_live_permission"
$r.demo_account=1;AssertBlocker $r "blocked_broker_disconnected"
$r.connected=1;$r.symbol_selected=0;AssertBlocker $r "blocked_eurusd_unavailable"
$r.symbol_selected=1;AssertBlocker $r "blocked_history_samples"
$r.history_samples_attempted=1;$r.d1_warmup_bars=202;$r.h4_start_sample_bars=1;$r.h4_end_sample_bars=1;AssertBlocker $r "blocked_real_tick_samples"
$r.start_minute_ticks=1;$r.end_minute_ticks=1;AssertBlocker $r ""
$r.live_trading_allowed=1;AssertBlocker $r "blocked_unsafe_account_or_live_permission"
if ((Get-Mt5ExitHex -1000012353) -ne "0xC46505BF") {throw "Exit conversion wrong"}
# Prove that the fresh-log reader never returns previously written lines.
$tmp=Join-Path ([IO.Path]::GetTempPath()) ("rt-native-fixture-"+[Guid]::NewGuid()+".log")
try {
    "old account text" | Set-Content -LiteralPath $tmp -Encoding Unicode
    $offset=(Get-Item -LiteralPath $tmp).Length
    "new testing message" | Add-Content -LiteralPath $tmp -Encoding Unicode
    $actual=Read-Mt5NewLogText (Get-Item -LiteralPath $tmp) $offset
    if ($actual -notmatch "new testing message" -or $actual -match "old account text") {throw "Log offset failed"}
} finally {Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue}
Write-Output "PASS: readiness classification, exit code and new-log isolation."
