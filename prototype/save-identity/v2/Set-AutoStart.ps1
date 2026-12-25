# Install a local copy for this account. No elevation or game-folder writes.
[CmdletBinding(DefaultParameterSetName='Enable')]
param(
    [Parameter(Mandatory, Position=0, ParameterSetName='Enable')][string]$GameRoot,
    [Parameter(Mandatory, ParameterSetName='Disable')][switch]$Disable
)
$ErrorActionPreference = 'Stop'
$target = Join-Path $env:LOCALAPPDATA 'GTA-ACE-Medical\V2-startup'
$entry = Join-Path $target 'autostart.py'
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'GTA ACE Medical V2.lnk'
$shell = New-Object -ComObject WScript.Shell
if (Test-Path -LiteralPath $link) {
    $prior = $shell.CreateShortcut($link)
    if (!$prior.Arguments.Contains('"' + $entry + '"')) { throw "Unrelated shortcut at $link" }
    if (!$Disable) { throw 'V2 already installed. Disable it first to update.' }
    Remove-Item -LiteralPath $link
}
if ($Disable) {
    Write-Output 'Startup disabled. The helper will stop. The installed files and token database are preserved.'
    return
}
$root = (Resolve-Path -LiteralPath $GameRoot).Path.TrimEnd('\')
if (!(Test-Path -LiteralPath "$root\bin\larp.exe" -PathType Leaf)) { throw 'Expected the LMB folder containing bin\larp.exe.' }
if ($target.StartsWith("$root\", [StringComparison]::OrdinalIgnoreCase)) { throw 'Install outside LMB.' }
$python = (Get-Command python.exe -CommandType Application | Select-Object -First 1).Source
$pythonw = Join-Path (Split-Path -Parent $python) 'pythonw.exe'
if (!(Test-Path -LiteralPath $pythonw)) { throw 'Install Python with pythonw and Tk.' }
& $python -B -E -c 'import sys, psutil, tkinter; assert sys.version_info >= (3,12)'
if ($LASTEXITCODE) { throw 'Python 3.12+, Tk and psutil are required.' }
$null = New-Item -ItemType Directory -Path $target -Force
foreach ($name in 'autostart.py','observe.py','records.py','recovery_ui.py') {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination (Join-Path $target $name)
}
$shortcut = $shell.CreateShortcut($link)
$shortcut.TargetPath = $pythonw
$shortcut.WorkingDirectory = $target
$shortcut.Arguments = '-B -E "' + $entry + '" "' + $root + '" "' + $link + '"'
$shortcut.Description = 'Field Care V2 - watch this LMB installation for offline save identity tests'
$shortcut.Save()
try {
    $helper = Start-Process -FilePath $pythonw -ArgumentList $shortcut.Arguments -WorkingDirectory $target -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 2
    if ($helper.HasExited) { throw 'Helper exited. Check startup.log and any previous instance.' }
    Write-Output "V2 automatic startup enabled for this account, helper PID $($helper.Id)."
} catch {
    Remove-Item -LiteralPath $link
    throw
}
