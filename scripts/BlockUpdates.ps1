[CmdletBinding()]
param()
# Spotify rewrites its Run key to a plain Spotify.exe launch, which skips the
# managed update flags. It also deletes a locked Update folder at startup, so
# occupy that path with a read-only, locked file: Spotify can no longer create
# the folder where it stages new clients. No Spotify binary is modified.
# Undo: icacls <path> /remove:d <user>, clear its read-only attribute, delete it.
$ErrorActionPreference = 'Stop'
$updatePath = Join-Path $env:LOCALAPPDATA 'Spotify\Update'
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
$rights = [Security.AccessControl.FileSystemRights]'Write, Delete, ChangePermissions, TakeOwnership'

function Test-Locked {
    $item = Get-Item -LiteralPath $updatePath -Force -ErrorAction SilentlyContinue
    if (!$item -or $item.PSIsContainer -or !$item.IsReadOnly) { return $false }
    $deny = (Get-Acl -LiteralPath $updatePath).Access | Where-Object {
        $_.AccessControlType -eq 'Deny' -and
        $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]) -eq $sid -and
        ($_.FileSystemRights -band $rights) -eq $rights
    }
    return [bool]$deny
}

if (Test-Locked) { return }

New-Item -ItemType Directory -Path (Split-Path $updatePath -Parent) -Force | Out-Null
if (Test-Path -LiteralPath $updatePath) {
    # A folder here may hold a client staged before the lock existed.
    Remove-Item -LiteralPath $updatePath -Recurse -Force
}
[IO.File]::WriteAllText($updatePath, "Spotify updates are blocked by spotify-mods.`r`n")
# Set the attribute before the deny rule removes WriteAttributes.
(Get-Item -LiteralPath $updatePath -Force).IsReadOnly = $true
$acl = Get-Acl -LiteralPath $updatePath
$acl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new($sid, $rights, 'Deny'))
Set-Acl -LiteralPath $updatePath -AclObject $acl
if (!(Test-Locked)) { throw 'Could not lock the Spotify update path.' }
Write-Host 'Spotify updates blocked.'
