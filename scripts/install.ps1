$ErrorActionPreference = 'Stop'

$Arguments = @($args | ForEach-Object { $_ -join ',' })
if ($Arguments.Count -eq 1 -and $Arguments[0] -eq '--help') {
    Write-Output 'Usage: scripts/install.ps1 [--variant dprint,raplace] [--force]'
    Write-Output 'Run from inside the Git repository that should receive the hook.'
    Write-Output 'Repeat --variant or give a comma-separated list. The default is dprint.'
    exit 0
}

$GitExecPath = & git --exec-path
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$GitShell = Join-Path $GitExecPath '../../../bin/sh.exe'
if (!(Test-Path -LiteralPath $GitShell -PathType Leaf)) {
    throw 'Git for Windows is required to install the pre-commit hooks. Make sure its git.exe is on PATH.'
}

& $GitShell (Join-Path $PSScriptRoot 'install.sh') @Arguments
exit $LASTEXITCODE
