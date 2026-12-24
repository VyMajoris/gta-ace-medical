[CmdletBinding()]
param([switch]$OnePoint)
$ErrorActionPreference = 'Stop'
function Get-TrialSection([string]$Name) {
    Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot $Name)
}
$source = Get-TrialSection 'trial.luau'
$source = $source.Replace('-- INSERT LEDGER',(Get-TrialSection 'ledger.luau'))
if ($OnePoint) {
    $source = $source.Replace('-- INSERT OPT-IN',(Get-TrialSection 'one-point.luau'))
} elseif ($source -match '(?i)set_entity_health|vise_helpers') {
    throw 'Unexpected setter in observe mode'
}
$folder = Join-Path ([IO.Path]::GetTempPath()) ('ace17-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $folder
$output = Join-Path $folder 'ace_bleeding_trial.luau'
[IO.File]::WriteAllText($output,$source,[Text.UTF8Encoding]::new($false))
Write-Output $output
