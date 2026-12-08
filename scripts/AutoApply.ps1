[CmdletBinding()]
param([switch]$NoLaunch)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
$spicetifyRoot = Join-Path $env:APPDATA 'spicetify'
$log = Join-Path $spicetifyRoot 'managed-auto-apply.log'
. (Join-Path $PSScriptRoot 'SpotifyState.ps1')
try {
    $needsInstall = $false
    $spotifyRoot = Join-Path $env:APPDATA 'Spotify'
    $spotifyExe = Join-Path $spotifyRoot 'Spotify.exe'
    $spotifyVersion = ''
    if (!(Test-Path -LiteralPath $spotifyExe)) { $needsInstall = $true }
    else { $spotifyVersion = (Get-Item -LiteralPath $spotifyExe).VersionInfo.ProductVersion }
    $manifest = Get-Content -LiteralPath (Join-Path $repoRoot 'manifest.json') -Raw | ConvertFrom-Json
    if ($spotifyVersion -ne $manifest.spotifyVersion) { $needsInstall = $true }
    $configPath = Join-Path $spicetifyRoot 'config-xpui.ini'
    $backupVersion = ''
    if (!(Test-Path -LiteralPath $configPath)) { $needsInstall = $true }
    else {
        $config = Get-Content -LiteralPath $configPath -Raw
        foreach ($flag in $manifest.launchFlags) {
            if (!$config.Contains($flag)) { $needsInstall = $true }
        }
        $backup = [regex]::Match($config, '(?ms)^\[Backup\].*?^version\s*=\s*([^\r\n]+)')
        $backupVersion = ($backup.Groups[1].Value.Trim() -split '\.g')[0]
    }
    # A fresh Spotify update can coexist with the previous unpacked UI.
    $hasOriginalArchive = Test-Path -LiteralPath (Join-Path $spotifyRoot 'Apps\xpui.spa')
    foreach ($folder in @('Extensions', 'CustomApps', 'Themes')) {
        $sourceRoot = Join-Path $repoRoot $folder
        foreach ($file in Get-ChildItem -LiteralPath $sourceRoot -File -Recurse) {
            $relative = $file.FullName.Substring($sourceRoot.Length + 1)
            $installed = Join-Path (Join-Path $spicetifyRoot $folder) $relative
            if (!(Test-Path -LiteralPath $installed) -or
                (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne
                (Get-FileHash -LiteralPath $installed -Algorithm SHA256).Hash) {
                $needsInstall = $true
                break
            }
        }
        if ($needsInstall) { break }
    }
    $indexPath = Join-Path $env:APPDATA 'Spotify\Apps\xpui\index.html'
    $hasInjection = $false
    if (!(Test-Path -LiteralPath $indexPath)) { $needsInstall = $true }
    else {
        $index = Get-Content -LiteralPath $indexPath -Raw
        $hasInjection = $index.Contains('extensions/adblock.js') -and $index.Contains('extensions/01-spicetify-compat.js')
        if (!$index.Contains('extensions/adblock.js') -or !$index.Contains('extensions/01-spicetify-compat.js')) {
            $needsInstall = $true
        }
    }
    if (Test-SpotifyReapplyRequired -InstalledVersion $spotifyVersion -BackupVersion $backupVersion -HasOriginalArchive $hasOriginalArchive -HasInjection $hasInjection) {
        $needsInstall = $true
    }
    # Spotify rewrites its Run key on each launch; keep it on the managed launcher.
    & (Join-Path $PSScriptRoot 'SetLauncher.ps1')
    & (Join-Path $PSScriptRoot 'BlockUpdates.ps1')
    if ($needsInstall) {
        $wasRunning = [bool](Get-Process Spotify -ErrorAction SilentlyContinue)
        & (Join-Path $PSScriptRoot 'Install.ps1') -NoLaunch:($NoLaunch -or !$wasRunning)
        "$(Get-Date -Format s) Pack restored from local repository." | Add-Content -LiteralPath $log
    } else {
        "$(Get-Date -Format s) Installed pack matches local repository." | Add-Content -LiteralPath $log
    }
} catch {
    "$(Get-Date -Format s) $($_.Exception.Message)" | Add-Content -LiteralPath $log
    throw
}
