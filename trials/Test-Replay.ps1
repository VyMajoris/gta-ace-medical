[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Kit,
    [string]$Luau = 'luau'
)
# Run only with your local trusted VISE kit. Nothing goes into the game directory.
$ErrorActionPreference = 'Stop'
function Read-TrialSource([string]$Name) {
    Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot $Name)
}
$modules = Get-ChildItem -LiteralPath $Kit -Filter 'ui_kit*.luau' -File | ForEach-Object {
    if ($_.BaseName -match '^ui_kit\w*$') {
        'factories.' + $_.BaseName + '=function()'
        Get-Content -Raw -LiteralPath $_.FullName -Encoding UTF8
        'end'
    }
}
$template = (Read-TrialSource 'offline.luau').Replace('-- INSERT KIT',($modules -join "`n"))
$base = Read-TrialSource '..\ace_body_map_trial.luau'
$driver = Read-TrialSource 'replay.luau'
$cases = [ordered]@{
    manual = Read-TrialSource 'checks.luau'
    replay = @'
for _=1,1600 do frame(50) end
assert(currentResult=="PASS" and not UI.is_open(screen) and not job)
assert(s.stock[1]==4 and s.stock[8]==1 and s.stock[5]==2)
print("passed automated replay")
'@
}
foreach ($case in $cases.Keys) {
    $panel = $base
    if ($case -eq 'replay') {
        $panel = $base.Replace('-- Optional trial driver goes here.', $driver)
    }
    $program = $template.Replace('-- INSERT PANEL',$panel).Replace('-- INSERT SCENARIO',$cases[$case])
    $file = Join-Path ([IO.Path]::GetTempPath()) ('ace20-' + [guid]::NewGuid().ToString('N') + '.luau')
    try {
        [IO.File]::WriteAllText($file,$program,[Text.UTF8Encoding]::new($false))
        & $Luau $file
        if ($LASTEXITCODE) { throw "Failed $case" }
    } finally {
        if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
    }
}
