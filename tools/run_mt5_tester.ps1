param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$Expert,
    [string]$Symbol = "EURUSD",
    [ValidateRange(30,1800)][int]$TimeoutSeconds = 150,
    [string]$OutputDirectory = (Join-Path $PWD "native-tester-output")
)
$ErrorActionPreference = "Stop"
# Only run in a disposable PORTABLE terminal installation; never stop an existing terminal.
$terminal = (Resolve-Path -LiteralPath $Terminal).Path
$expert = (Resolve-Path -LiteralPath $Expert).Path
$root = Split-Path -Parent $terminal
if ($Symbol -notmatch '^[A-Za-z0-9._#-]{1,32}$') { throw "Invalid symbol." }
if (Get-Process terminal64 -ErrorAction SilentlyContinue) {
    throw "Close MT5 processes in this dedicated test environment first."
}
if (!(Test-Path (Join-Path $root "MQL5\Include\Trade\Trade.mqh"))) {
    throw "Portable installation is not initialized. Use a dedicated portable installation."
}
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$out = (Resolve-Path -LiteralPath $OutputDirectory).Path
$tag = "risktrend-" + [Guid]::NewGuid().ToString("N")
$eaDir = Join-Path $root "MQL5\Experts\$tag"
$profiles = Join-Path $root "MQL5\Profiles\Tester"
New-Item -ItemType Directory -Force -Path $eaDir,$profiles | Out-Null
Copy-Item -LiteralPath $expert -Destination (Join-Path $eaDir "RiskTrend.ex5")
$set = "$tag.set"
$config = Join-Path $out "$tag.ini"
$report = Join-Path $root "$tag.htm"
# Enable entries exclusively in the tester. No input file for an ordinary chart.
"InpEnableEntries=true" | Set-Content -LiteralPath (Join-Path $profiles $set) -Encoding ascii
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
"@ | Set-Content -LiteralPath $config -Encoding ascii
$status = "blocked_no_verified_report"
$p = $null
$exited = $false
$exitCode = $null
$reportExists = $false
$diagnostics = [ordered]@{login_or_authorization=$false;connection=$false;history=$false;initialization=$false}
try {
    $p = Start-Process -FilePath $terminal -ArgumentList @("/portable","/config:`"$config`"") -PassThru
    $exited = $p.WaitForExit($TimeoutSeconds * 1000)
    if ($exited) { $exitCode=$p.ExitCode }
    $reportExists=Test-Path -LiteralPath $report
    if ($exited -and $reportExists) {
        Copy-Item -LiteralPath $report -Destination (Join-Path $out "report.htm")
        $html = Get-Content -LiteralPath $report -Raw
        # This is deliberately not automatic performance acceptance. A reviewer must inspect
        # history quality, tick mode, broker costs, EA inputs, Journal and the report.
        if ($html -match 'RiskTrend' -and $html -match [regex]::Escape($Symbol) -and $html -match '2025') {
            $status = "report_created_manual_validation_required"
        }
    }
} finally {
    if ($p -and !$p.HasExited) { Stop-Process -Id $p.Id -Force }
    # Only gather journal diagnostics in the explicitly dedicated environment.
    foreach ($folder in @("Logs","Tester\logs")) {
        $source = Join-Path $root $folder
        if (Test-Path $source) {
            $latest = Get-ChildItem -LiteralPath $source -Filter '*.log' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($latest) {
                $util = $folder.Replace('\','-')
                $tail = @(Get-Content -LiteralPath $latest.FullName -Tail 100)
                $tail | Set-Content -LiteralPath (Join-Path $out "$util.txt") -Encoding utf8
                # Export only coarse categories, never raw messages or account/server data.
                $joined = $tail -join "
"
                if ($joined -match '(?i)authorization failed|login failed|no account|not authorized|invalid account') { $diagnostics.login_or_authorization=$true }
                if ($joined -match '(?i)no connection|not connected|connection failed|network unavailable') { $diagnostics.connection=$true }
                if ($joined -match '(?i)no history|history.*(failed|unavailable)|no tick data|not enough data') { $diagnostics.history=$true }
                if ($joined -match '(?i)initialization failed|cannot start|failed to start') { $diagnostics.initialization=$true }
            }
        }
    }
    Remove-Item -LiteralPath (Join-Path $profiles $set) -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $eaDir -Recurse -Force -ErrorAction SilentlyContinue
    @{status=$status;symbol=$Symbol;model=4;period="H4";from="2025.01.01";to="2026.12.30";credentials_supplied=$false;terminal_exited=$exited;exit_code=$exitCode;report_exists=$reportExists;diagnostic_categories=$diagnostics} |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $out "status.json") -Encoding utf8
}
Write-Output "Strategy Tester status: $status"
if ($status -ne "report_created_manual_validation_required") {
    throw "No verified tester report. Broker connection/history or startup may be missing. Inspect private diagnostics."
}
