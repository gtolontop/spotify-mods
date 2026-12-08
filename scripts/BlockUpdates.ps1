[CmdletBinding()]
param()
# Spotify rewrites its Run key to a plain Spotify.exe launch, which skips the
# managed update flags. Deny writes to its update cache so no unflagged launch
# can stage a new client. Remove with: icacls <path> /remove:d <user>
$ErrorActionPreference = 'Stop'
$updateRoot = Join-Path $env:LOCALAPPDATA 'Spotify\Update'
$sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
$rights = [Security.AccessControl.FileSystemRights]'Write, Delete, DeleteSubdirectoriesAndFiles'

if (Test-Path -LiteralPath $updateRoot) {
    $acl = Get-Acl -LiteralPath $updateRoot
    $locked = $acl.Access | Where-Object {
        $_.AccessControlType -eq 'Deny' -and $_.IdentityReference.Translate([Security.Principal.SecurityIdentifier]) -eq $sid -and
        ($_.FileSystemRights -band $rights) -eq $rights
    }
    if ($locked) { return }
    # Drop any client staged before the lock existed.
    Get-ChildItem -LiteralPath $updateRoot -Force | Remove-Item -Recurse -Force
} else {
    New-Item -ItemType Directory -Path $updateRoot -Force | Out-Null
}

$acl = Get-Acl -LiteralPath $updateRoot
$rule = [Security.AccessControl.FileSystemAccessRule]::new(
    $sid, $rights, 'ContainerInherit, ObjectInherit', 'None', 'Deny')
$acl.AddAccessRule($rule)
Set-Acl -LiteralPath $updateRoot -AclObject $acl
Write-Host 'Spotify updates blocked.'
