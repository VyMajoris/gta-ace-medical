# Build a temporary script outside the watched directory. Does not install it.
[CmdletBinding()]
param([switch]$Unload)
$ErrorActionPreference = 'Stop'
$source = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot '..\ace_body_map_trial.luau')
$driver = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'replay.luau')
$marker = '-- Optional trial driver goes here.'
if ($source.Split([string[]]@($marker),[StringSplitOptions]::None).Count -ne 2) { throw 'Expected one replay marker' }
if ($Unload) {
    if (!$driver.Contains('local unloadOnly=false')) { throw 'Missing unload option' }
    $driver = $driver.Replace('local unloadOnly=false','local unloadOnly=true')
}
$dir = Join-Path ([IO.Path]::GetTempPath()) ('ace20-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $dir
$output = Join-Path $dir 'ace_body_map_trial.luau'
[IO.File]::WriteAllText($output, $source.Replace($marker,$driver), [Text.UTF8Encoding]::new($false))
Write-Output $output
