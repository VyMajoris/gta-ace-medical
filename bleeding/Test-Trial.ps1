[CmdletBinding()]
param([string]$Luau='luau')
$ErrorActionPreference='Stop'
& $Luau (Join-Path $PSScriptRoot 'test.luau')
if ($LASTEXITCODE) { throw 'Ledger test failed' }
$mock=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'mock.luau') -Encoding UTF8 -Raw
foreach ($write in $false,$true) {
    $file=& (Join-Path $PSScriptRoot 'Build-Trial.ps1') -OnePoint:$write
    $assembled=Get-Content -LiteralPath $file -Raw -Encoding UTF8
    $program=$mock.Replace('-- INSERT TRIAL',$assembled).Replace('--[[MODE]] false',$write.ToString().ToLowerInvariant())
    $runner=Join-Path (Split-Path -Parent $file) 'mock-test.luau'
    try {
        [IO.File]::WriteAllText($runner,$program,[Text.UTF8Encoding]::new($false))
        & $Luau $runner
        if ($LASTEXITCODE) {throw 'Adapter test failed'}
    } finally {
        Remove-Item -LiteralPath $runner,$file
        $dir=Split-Path -Parent $file
        if ((Split-Path -Leaf $dir) -match '^ace17-[a-f0-9]{32}$') { [IO.Directory]::Delete($dir,$false) }
    }
}

$mock=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'recovery-mock.luau') -Encoding UTF8 -Raw
$probe=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'recovery.luau') -Encoding UTF8 -Raw
$runner=Join-Path ([IO.Path]::GetTempPath()) ('ace17-recovery-' + [guid]::NewGuid().ToString('N') + '.luau')
try {
    [IO.File]::WriteAllText($runner,$mock.Replace('-- INSERT RECOVERY',$probe),[Text.UTF8Encoding]::new($false))
    & $Luau $runner
    if ($LASTEXITCODE) {throw 'Recovery probe test failed'}
} finally {
    if (Test-Path -LiteralPath $runner) {Remove-Item -LiteralPath $runner}
}
