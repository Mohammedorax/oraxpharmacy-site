$ErrorActionPreference = 'Stop'

# User-level install: no administrator rights required.
$destination = Join-Path $env:LOCALAPPDATA 'Programs\OraxPharmacy'
$source = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "Installing OraxPharmacy to $destination"
New-Item -ItemType Directory -Force -Path $destination | Out-Null

Get-ChildItem -LiteralPath $source -File | Where-Object {
    $_.Name -ne 'data.txt' -and $_.Extension -in @('.exe', '.dll', '.config', '.txt')
} | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $destination -Force
}

# Seed the connection profile once. Copy without overwrite so an existing
# profile also survives if another installer creates it at the same time.
$profilePath = Join-Path $destination 'data.txt'
if (![IO.File]::Exists($profilePath)) {
    try {
        [IO.File]::Copy((Join-Path $source 'data.txt'), $profilePath, $false)
    } catch [IO.IOException] {
        $errorCode = $_.Exception.HResult -band 0xFFFF
        if ($errorCode -notin @(80, 183) -or ![IO.File]::Exists($profilePath)) { throw }
    }
}

$startMenu = Join-Path ([Environment]::GetFolderPath('StartMenu')) 'Programs'
New-Item -ItemType Directory -Force -Path $startMenu | Out-Null
$shortcut = Join-Path $startMenu 'OraxPharmacy.lnk'
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($shortcut)
$link.TargetPath = Join-Path $destination 'OraxPharmacy.exe'
$link.WorkingDirectory = $destination
$link.Description = 'OraxPharmacy - Pharmacy Management'
$link.Save()

Write-Host 'PASS: installed'
Write-Host "Executable: $(Join-Path $destination 'OraxPharmacy.exe')"
Write-Host "Start menu: $shortcut"
Write-Host 'Default language: Arabic. Configure the database connection in data.txt beside the executable.'
