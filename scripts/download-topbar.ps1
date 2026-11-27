param(
    [string]$Branch = 'mods',
    [string]$Workflow = 'build-topbar.yml',
    [string]$OutDir = (Join-Path (Split-Path $PSScriptRoot) 'artifacts\topbar'),
    [switch]$RunTest
)

$ErrorActionPreference = 'Stop'
$ghCmd = Get-Command gh -ErrorAction SilentlyContinue
if (-not $ghCmd) {
    $candidate = Join-Path $env:USERPROFILE '.local\gh\bin\gh.exe'
    if (Test-Path -LiteralPath $candidate) { $ghCmd = Get-Item -LiteralPath $candidate }
}
if (-not $ghCmd) { throw 'gh not found. Run gh auth login first.' }
$gh = $ghCmd.Source

& $gh auth status *> $null
if ($LASTEXITCODE -ne 0) { throw 'gh is not logged in. Run: gh auth login' }

$json = & $gh run list --workflow $Workflow --branch $Branch --status success --limit 1 --json databaseId,headBranch,createdAt,url
if ($LASTEXITCODE -ne 0) { throw 'gh run list failed' }
$runs = $json | ConvertFrom-Json
if (-not $runs) { throw "No successful $Workflow run on branch $Branch yet" }
$run = @($runs)[0]

"Run=$($run.databaseId) Branch=$($run.headBranch) Created=$($run.createdAt)"
if (Test-Path -LiteralPath $OutDir) { Remove-Item -LiteralPath $OutDir -Recurse -Force }
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
& $gh run download $run.databaseId -n topbar -D $OutDir
if ($LASTEXITCODE -ne 0) { throw 'gh run download failed' }

$exe = Join-Path $OutDir 'topbar.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "topbar.exe missing from artifact: $OutDir" }
"Downloaded: $exe"
if ($RunTest) { & (Join-Path $PSScriptRoot 'test-topbar.ps1') -NewTopbar $exe }
