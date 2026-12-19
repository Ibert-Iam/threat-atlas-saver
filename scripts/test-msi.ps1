# Run only on a disposable Windows test machine/CI runner, elevated: installs per-machine.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
$release = Get-Content (Join-Path $PWD 'version.json') -Raw | ConvertFrom-Json
$msi = (Resolve-Path (Join-Path 'dist' ('ThreatAtlas-' + $release.version + '-x64.msi'))).Path
$saver = Join-Path ([Environment]::SystemDirectory) 'ThreatAtlas.scr'
$wow64 = Join-Path $env:WINDIR 'SysWOW64\ThreatAtlas.scr'
$docs = Join-Path $env:ProgramFiles 'Threat Atlas'
$menu = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'Threat Atlas SOC'
$userKey = 'HKCU:\Software\Ibert Consulting\ThreatAtlas'
if ((Test-Path $saver) -or (Test-Path $docs)) { throw 'Test requires a clean machine without Threat Atlas installed.' }
$before = Get-ItemProperty 'HKCU:\Control Panel\Desktop'
function Start-Msi([string] $operation) {
    (Start-Process msiexec.exe -ArgumentList "$operation `"$msi`" /qn /norestart" -Wait -PassThru).ExitCode
}
function Invoke-Msi([string] $operation) {
    $code = Start-Msi $operation
    if ($code -notin 0,3010) { throw "MSI failed: $code" }
}
# An older per-user install must block rather than leave a second copy behind.
New-Item $userKey -Force | Out-Null
New-ItemProperty $userKey -Name InstallPath -Value 'C:\fixture\' -Force | Out-Null
try {
    if ((Start-Msi '/i') -ne 1603) { throw 'Installer did not refuse an existing per-user install' }
    if (Test-Path $saver) { throw 'Refused install still wrote the SCR' }
} finally { Remove-Item $userKey -Recurse -Force }
try {
    Invoke-Msi '/i'
    if (!(Test-Path $saver)) { throw 'Missing SCR in System32' }
    if (Test-Path $wow64) { throw 'SCR must not be copied to SysWOW64' }
    if (Test-Path (Join-Path $env:LOCALAPPDATA 'ThreatAtlas\ThreatAtlas.scr')) { throw 'SCR installed per-user' }
    if (!(Test-Path (Join-Path $docs 'INSTALL.txt'))) { throw 'Missing installation guide' }
    foreach ($name in 'Set up Threat Atlas','Preview Threat Atlas','Installation instructions') {
        if (!(Test-Path (Join-Path $menu "$name.lnk"))) { throw "Missing shortcut: $name" }
    }
    $after = Get-ItemProperty 'HKCU:\Control Panel\Desktop'
    foreach ($property in 'SCRNSAVE.EXE','ScreenSaveTimeOut','ScreenSaverIsSecure','ScreenSaveActive') {
        if ($before.$property -ne $after.$property) { throw "Installer changed $property" }
    }
} finally {
    Invoke-Msi '/x'
}
if (Test-Path $saver) { throw 'Uninstall left SCR behind' }
if (Test-Path $docs) { throw 'Uninstall left documentation behind' }
if (Test-Path $menu) { throw 'Uninstall left Start Menu folder behind' }
Write-Host 'MSI per-machine install, per-user refusal, shortcuts, preferences preservation and uninstall passed.'

# Upgrade from the last release, then uninstall: what most users do. The clean install above cannot show a file that
# stays behind because the old and the new package both counted it.
$old = Join-Path ([IO.Path]::GetTempPath()) 'ThreatAtlas-0.8.1-x64.msi'
Invoke-WebRequest 'https://github.com/Ibert-Iam/threat-atlas/releases/download/v0.8.1/ThreatAtlas-0.8.1-x64.msi' -OutFile $old -UseBasicParsing
if ((Get-FileHash $old -Algorithm SHA256).Hash -ne 'a363d48753514f217123289e87c4bf98ac4f458434b7cf3245a71f73fc48f974') { throw 'The 0.8.1 installer is not the released file' }
$shared = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\SharedDLLs'
function Show-State([string] $step) {
    $count = (Get-ItemProperty $shared -ErrorAction SilentlyContinue).$saver
    $hash = if (Test-Path $saver) { (Get-FileHash $saver -Algorithm SHA256).Hash.Substring(0, 8) } else { 'none' }
    Write-Host "${step}: SCR $hash, shared count $(if ($null -eq $count) { 'none' } else { $count })"
}
function Invoke-Logged([string] $operation, [string] $package, [string] $log) {
    $code = (Start-Process msiexec.exe -ArgumentList "$operation `"$package`" /qn /norestart /l*v `"$log`"" -Wait -PassThru).ExitCode
    if ($code -notin 0,3010) { throw "MSI failed: $code" }
}
$log = Join-Path ([IO.Path]::GetTempPath()) 'threat-atlas-uninstall.log'
Show-State 'Before the upgrade test'
Invoke-Logged '/i' $old "$log.old"
Show-State 'After installing 0.8.1'
$oldHash = (Get-FileHash $saver -Algorithm SHA256).Hash
Invoke-Logged '/i' $msi "$log.upgrade"
Show-State 'After the upgrade'
if ((Get-FileHash $saver -Algorithm SHA256).Hash -eq $oldHash) { throw 'The upgrade kept the old SCR' }
Invoke-Logged '/x' $msi $log
Show-State 'After the uninstall'
if (Test-Path $saver) {
    Select-String $log -Pattern 'SaverComponent','ThreatAtlas\.scr','SharedDLL' | ForEach-Object { Write-Host $_.Line }
    throw 'Uninstall after an upgrade left SCR behind'
}
if (Test-Path $docs) { throw 'Uninstall after an upgrade left documentation behind' }
Write-Host 'Upgrade from 0.8.1 and uninstall passed.'
