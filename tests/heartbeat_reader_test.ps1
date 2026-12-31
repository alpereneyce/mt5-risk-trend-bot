$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "..\tools\heartbeat_reader.ps1")
$tmp=Join-Path ([System.IO.Path]::GetTempPath()) ("rt-heartbeat-"+[Guid]::NewGuid().ToString("N")+".csv")
$now=[DateTime]::UtcNow
$unix=([DateTimeOffset]$now).ToUnixTimeSeconds()
function AssertStatus([string]$Expected) {
    $result=Read-RiskTrendHeartbeat -Heartbeat $tmp -Now $now -HeartbeatMaxSeconds 120
    if ($result.status -ne $Expected) { throw "Expected $Expected but got $($result.status)" }
}
function Row([long]$Stamp,[string]$Fields) {
    @("schema,utc_unix,connected,entries_enabled,state_ok,guard","1,$Stamp,$Fields") | Set-Content -LiteralPath $tmp -Encoding ascii
}
try {
    AssertStatus "heartbeat_missing"
    Row $unix "1,0,1,MONITOR ONLY"; AssertStatus "demo_monitor_only"
    Row $unix "1,1,1,SCAN"; AssertStatus "demo_scan_reported"
    Row $unix "0,0,0,FAULT / STATE UNAVAILABLE"; AssertStatus "broker_disconnected_reported"
    Row $unix "1,1,0,FAULT / STATE UNAVAILABLE"; AssertStatus "risk_state_unavailable_reported"
    Row $unix "1,1,1,PEAK LOCK"; AssertStatus "risk_guard_active_reported"
    Row ($unix-300) "1,0,1,MONITOR ONLY"; AssertStatus "heartbeat_stale"
    Row ($unix+300) "1,0,1,MONITOR ONLY"; AssertStatus "heartbeat_invalid"
    Row $unix "x,0,1,MONITOR ONLY"; AssertStatus "heartbeat_invalid"
    Write-Output "PASS: 9 heartbeat reader states using synthetic fixture, no terminal or broker."
} finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
