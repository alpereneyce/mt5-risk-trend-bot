[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$DataDirectory,
    [string]$OutputPath=(Join-Path $env:LOCALAPPDATA "RiskTrend\health.json"),
    [string]$HistoryPath=""
)
$ErrorActionPreference="Stop"
# Existing Windows operator's session only. No credentials, terminal restart, or automatic trading.
$term=(Resolve-Path -LiteralPath $Terminal).Path
$data=(Resolve-Path -LiteralPath $DataDirectory).Path
$monitor=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "monitor_mt5.ps1")).Path
$fullOutput=[System.IO.Path]::GetFullPath($OutputPath)
$fullHistory=if ($HistoryPath) {[IO.Path]::GetFullPath($HistoryPath)} else {""}
if ($fullHistory -and $fullHistory -eq $fullOutput) {throw "HistoryPath must differ from OutputPath."}
foreach ($p in @($term,$data,$monitor,$fullOutput,$fullHistory)) {
    if ($p.Contains('"') -or $p.Contains('`')) { throw "Unsupported character in path." }
}
$name="RiskTrend-Demo-Health"
$description="RiskTrend read-only monitor v0.8; no trade or terminal restart."
if (!$PSCmdlet.ShouldProcess($name,"Register or update 5-minute read-only monitor")) { return }
$existing=Get-ScheduledTask -TaskName $name -TaskPath "\" -ErrorAction SilentlyContinue
if ($existing -and $existing.Description -notlike "RiskTrend read-only monitor*") { throw "A different task already has that name; refusing to overwrite." }
$ps=(Get-Command powershell.exe -ErrorAction Stop).Source
$args="-NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File `"$monitor`" -Terminal `"$term`" -DataDirectory `"$data`" -OutputPath `"$fullOutput`""
if ($fullHistory) {$args+=" -HistoryPath `"$fullHistory`""}
$action=New-ScheduledTaskAction -Execute $ps -Argument $args
$trigger=New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5)
$principal=New-ScheduledTaskPrincipal -UserId ([System.Security.Principal.WindowsIdentity]::GetCurrent().Name) -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 2)
Register-ScheduledTask -TaskName $name -TaskPath "\" -Description $description -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null
Write-Output "Configured read-only monitor for this signed-in Windows user. MT5 and demo login must already be running."
