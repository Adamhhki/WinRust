param(
    [Parameter(Mandatory = $true)][string]$NewTopbar,
    [string]$InstallDir = 'C:\Program Files\topbar'
)

$ErrorActionPreference = 'Stop'
$src = (Resolve-Path -LiteralPath $NewTopbar).Path
$dest = Join-Path $InstallDir 'topbar.exe'
if (-not (Test-Path -LiteralPath $dest)) { throw "topbar is not installed: $dest" }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    $argList = @(
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', "`"$PSCommandPath`"",
        '-NewTopbar', "`"$src`"",
        '-InstallDir', "`"$InstallDir`""
    )
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
    return
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = "$dest.bak-$stamp"
Copy-Item -LiteralPath $dest -Destination $backup -Force
Get-Process topbar -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 800
Copy-Item -LiteralPath $src -Destination $dest -Force
Start-Process -FilePath $dest -WorkingDirectory $InstallDir
Start-Sleep -Seconds 4

$proc = Get-Process topbar -ErrorAction SilentlyContinue
if ($proc) {
    "OK: topbar running (PID $($proc.Id))"
    "Backup: $backup"
} else {
    Copy-Item -LiteralPath $backup -Destination $dest -Force
    Start-Process -FilePath $dest -WorkingDirectory $InstallDir
    throw "topbar failed to start; restored $backup"
}
