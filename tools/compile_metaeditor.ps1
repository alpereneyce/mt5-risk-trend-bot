param(
    [Parameter(Mandatory=$true)][string]$Editor,
    [Parameter(Mandatory=$true)][string]$Mql5Directory,
    [string]$OutputDirectory = (Join-Path $PWD "native-compile-output"),
    [ValidateSet("RiskTrend","TesterReadiness")][string]$Program="RiskTrend"
)
$ErrorActionPreference = "Stop"
$Editor = (Resolve-Path $Editor).Path
$Mql5Directory = (Resolve-Path $Mql5Directory).Path
if (!(Test-Path (Join-Path $Mql5Directory "Include\Trade\Trade.mqh"))) {
    throw "Choose the terminal's MQL5 data directory containing Include\Trade\Trade.mqh."
}
$src = if ($Program -eq "RiskTrend") { Join-Path $PSScriptRoot "..\MQL5\Experts\RiskTrend" } else { Join-Path $PSScriptRoot "..\MQL5\Scripts\RiskTrend" }
$stage = Join-Path ([System.IO.Path]::GetTempPath()) ("risktrend-compile-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stage | Out-Null
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$OutputDirectory = (Resolve-Path $OutputDirectory).Path
foreach ($name in @("$Program.ex5", "compile.log")) {
    $old = Join-Path $OutputDirectory $name
    if (Test-Path $old) { Remove-Item -LiteralPath $old -Force }
}
try {
    Copy-Item (Join-Path $src "*.mq5") $stage
    if ($Program -eq "RiskTrend") { Copy-Item (Join-Path $src "*.mqh") $stage }
    $file = Join-Path $stage "$Program.mq5"
    $binary = Join-Path $stage "$Program.ex5"
    $log = Join-Path $stage "compile.log"
    $argList = @("/compile:`"$file`"", "/include:`"$Mql5Directory`"", "/log:`"$log`"")
    $proc = Start-Process -FilePath $Editor -ArgumentList $argList -PassThru
    if (!$proc.WaitForExit(180000)) {
        Stop-Process -Id $proc.Id -Force
        throw "MetaEditor did not return within 180 seconds."
    }
    # Some versions write a source-named .log rather than the explicit path.
    if (!(Test-Path $log)) {
        $defaultLog = Join-Path $stage "$Program.log"
        if (Test-Path $defaultLog) { $log = $defaultLog }
    }
    if (!(Test-Path $log)) { throw "No fresh MetaEditor compile log produced." }
    Copy-Item $log (Join-Path $OutputDirectory "compile.log") -Force
    $result = Get-Content $log -Raw
    Write-Output $result
    if (!(Test-Path $binary) -or (Get-Item $binary).Length -le 0) { throw "No fresh EX5 produced." }
    if ($result -notmatch '(?i)\b0\s+errors?\s*,\s*0\s+warnings?\b') {
        throw "Compilation log did not report 0 errors and 0 warnings."
    }
    Get-Item $Editor | Select-Object -ExpandProperty VersionInfo | Select-Object FileVersion,ProductVersion
    Copy-Item $binary (Join-Path $OutputDirectory "$Program.ex5") -Force
    Write-Output "PASS: genuine MetaEditor compilation, fresh executable, 0 errors and 0 warnings."
    # A successful compile alone does not verify Strategy Tester or live/demo execution.
} finally {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
