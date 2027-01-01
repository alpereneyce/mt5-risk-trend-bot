param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$Probe,
    [ValidateSet("EURUSD","GBPUSD","XAUUSD","BTCUSD","US500","XTIUSD","USOIL","SP500","USTEC",IgnoreCase=$false)][string]$Symbol="EURUSD",
    [string]$OutputDirectory=(Join-Path $PWD "native-tester-output"),
    [switch]$DisposableCi,
    [switch]$UseDemoSecrets
)
$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "mt5_launch_diagnostics.ps1")
. (Join-Path $PSScriptRoot "mt5_readiness.ps1")
$terminal=(Resolve-Path -LiteralPath $Terminal).Path
$root=Split-Path -Parent $terminal
$probe=(Resolve-Path -LiteralPath $Probe).Path
if (Get-Process terminal64 -ErrorAction SilentlyContinue) { throw "Close terminals in the dedicated test environment." }
if ($DisposableCi -and ($env:GITHUB_ACTIONS -ne "true" -or !$env:RUNNER_TEMP -or !$root.StartsWith($env:RUNNER_TEMP+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase))) {throw "Plain startup probe only in a fresh Actions installation."}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$out=(Resolve-Path -LiteralPath $OutputDirectory).Path
$result=[ordered]@{schema=4;symbol=$Symbol;generated_utc=$null;terminal_identity=(Get-Mt5TerminalIdentity $terminal);demo_secret_fields_supplied=[bool]$UseDemoSecrets;runner_user_interactive=[Environment]::UserInteractive;runner_session_id=(Get-Process -Id $PID).SessionId;terminal_signature=(Get-AuthenticodeSignature -FilePath $terminal).Status.ToString();portable_library=(Test-Path (Join-Path $root "MQL5\Include\Trade\Trade.mqh"));plain_start=$null;minimal_config_start=$null;readiness_launch=$null;readiness=$null}
$tag="RiskTrendProbe-"+[Guid]::NewGuid().ToString("N")
$scriptDirectory=Join-Path $root "MQL5\Scripts\$tag"
$readinessPath=Join-Path $root "MQL5\Files\RiskTrend\tester-readiness.json"
$minimal=Join-Path $out "$tag-minimal.ini"
$config=Join-Path ([IO.Path]::GetTempPath()) "$tag-readiness.ini"
$base=@"
[Experts]
Enabled=0
AllowLiveTrading=0
AllowDllImport=0
"@
try {
    $common=Get-Mt5BrokerCommon ([bool]$UseDemoSecrets)
    if ($DisposableCi -and !$UseDemoSecrets) {
        # No credentials, no live charts, fresh signed installer only.
        $result.plain_start=Invoke-Mt5Launch -Terminal $terminal -Arguments @("/portable") -TimeoutSeconds 12 -WorkingDirectory $root
        $base | Set-Content -LiteralPath $minimal -Encoding Unicode
        $result.minimal_config_start=Invoke-Mt5Launch -Terminal $terminal -Arguments @("/portable","/config:`"$minimal`"") -TimeoutSeconds 12 -WorkingDirectory $root
    }
    New-Item -ItemType Directory -Force -Path $scriptDirectory | Out-Null
    Copy-Item -LiteralPath $probe -Destination (Join-Path $scriptDirectory "TesterReadiness.ex5")
    # Remove stale own output, never use it as evidence of this invocation.
    Remove-Item -LiteralPath $readinessPath -Force -ErrorAction SilentlyContinue
    @"
$common
$base
[StartUp]
Script=$tag\TesterReadiness
Symbol=$Symbol
Period=H4
ShutdownTerminal=1
"@ | Set-Content -LiteralPath $config -Encoding Unicode
    $result.readiness_launch=Invoke-Mt5Launch -Terminal $terminal -Arguments @("/portable","/config:`"$config`"") -TimeoutSeconds 330 -WorkingDirectory $root
    if (Test-Path -LiteralPath $readinessPath) {
        $r=Get-Content -LiteralPath $readinessPath -Raw | ConvertFrom-Json
        # Copy only fixed numeric fields, no paths/account names/extra fields.
        $fields=@("schema","connected","account_present","demo_account","live_trading_allowed","allowed_chart","symbol_selected","d1_cache_synchronized","h4_cache_synchronized","d1_cached_bars","h4_cached_bars","history_samples_attempted","d1_warmup_bars","d1_error","h4_start_sample_bars","h4_start_error","h4_end_sample_bars","h4_end_error","start_minute_ticks","start_ticks_error","end_minute_ticks","end_ticks_error","history_rounds","d1_prime_bars","h4_prime_bars","d1_first_date","h4_first_date","server_first_date")
        $safe=[ordered]@{}
        foreach ($field in $fields) { if ($null -eq $r.$field -or $r.$field -isnot [ValueType]) {throw "Invalid readiness schema."};$safe[$field]=[long]$r.$field }
        if ($safe.schema -ne 4 -or $r.chart_symbol -cnotin @("","EURUSD","GBPUSD","XAUUSD","BTCUSD","US500","XTIUSD","USOIL","SP500","USTEC")) {throw "Invalid readiness schema."}
        $safe.chart_symbol=[string]$r.chart_symbol
        $result.readiness=$safe
    }
} finally {
    $result.generated_utc=[DateTime]::UtcNow.ToString("o")
    Remove-Item -LiteralPath $config,$minimal -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $scriptDirectory -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $readinessPath -Force -ErrorAction SilentlyContinue
    $result | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath (Join-Path $out "startup-diagnostics.json") -Encoding utf8
}
$result | ConvertTo-Json -Depth 12
