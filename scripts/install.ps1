$ErrorActionPreference = 'Stop'

$Arguments = $args
if ($Arguments.Count -eq 1 -and $Arguments[0] -eq '--help') {
    Write-Output 'Usage: scripts/install.ps1 [--help] [--variant=dprint | --variant dprint]'
    Write-Output 'Run from inside the Git repository that should receive the hook.'
    Write-Output 'Install the dprint pre-commit hook and its helper. The default variant is dprint.'
    exit 0
}

$GitExecPath = & git --exec-path
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$GitShell = Join-Path $GitExecPath '../../../bin/sh.exe'
if (!(Test-Path -LiteralPath $GitShell -PathType Leaf)) {
    throw 'Git for Windows is required to install the dprint hook. Make sure its git.exe is on PATH.'
}

& $GitShell (Join-Path $PSScriptRoot 'install.sh') @Arguments
exit $LASTEXITCODE
