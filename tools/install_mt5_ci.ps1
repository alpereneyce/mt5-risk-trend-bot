# Official signed installer; disposable Windows Actions runner only.
if ($env:GITHUB_ACTIONS -ne "true" -or !$env:RUNNER_TEMP) { throw "Only use in a disposable Actions runner." }
$ErrorActionPreference = "Stop"
$installer = Join-Path $env:RUNNER_TEMP "mt5setup.exe"
$directory = Join-Path $env:RUNNER_TEMP "MetaTrader5"
Invoke-WebRequest -Uri "https://download.terminal.free/cdn/web/metaquotes.ltd/mt5/mt5setup.exe" -OutFile $installer
$sig = Get-AuthenticodeSignature $installer
if ($sig.Status -ne "Valid" -or $sig.SignerCertificate.Subject -notmatch "MetaQuotes") {
  throw "Official installer signature verification failed: $($sig.Status)"
}
$p = Start-Process -FilePath $installer -ArgumentList @("/auto", "/path:`"$directory`"") -PassThru
if (!$p.WaitForExit(360000)) { Stop-Process -Id $p.Id -Force; throw "Installer timeout." }
$editor = Join-Path $directory "metaeditor64.exe"
if (!(Test-Path $editor)) { throw "MetaEditor did not install in expected path." }
# The installer may return before the first launch initializes the standard library.
# Start a fresh terminal in the runner ONLY to initialize the local data directory.
# No account credentials, EA, orders or broker backtest are supplied.
$terminalExe = Join-Path $directory "terminal64.exe"
if (!(Test-Path $terminalExe)) { throw "Terminal executable missing." }
$terminalRoot = Join-Path $env:APPDATA "MetaQuotes\Terminal"
function Get-Mql5Library {
  $candidates = @((Join-Path $directory "MQL5"))
  if (Test-Path $terminalRoot) {
    $candidates += @(Get-ChildItem $terminalRoot -Directory | ForEach-Object { Join-Path $_.FullName "MQL5" })
  }
  $candidates | Where-Object { Test-Path (Join-Path $_ "Include\Trade\Trade.mqh") } | Select-Object -First 1
}
$mql = Get-Mql5Library
if (!$mql) {
  $init = Start-Process -FilePath $terminalExe -ArgumentList "/portable" -PassThru
  try {
    $deadline = (Get-Date).AddSeconds(90)
    do {
      Start-Sleep -Seconds 3
      $mql = Get-Mql5Library
    } until ($mql -or (Get-Date) -ge $deadline)
  } finally {
    if (!$init.HasExited) { Stop-Process -Id $init.Id -Force }
  }
}
if (!$mql) { throw "MT5 standard library not initialized after first launch." }
Write-Output "MQL5 standard library ready: $mql"
"MT5_TERMINAL=$terminalExe" >> $env:GITHUB_ENV
"MT5_EDITOR=$editor" >> $env:GITHUB_ENV
"MT5_MQL5=$mql" >> $env:GITHUB_ENV
