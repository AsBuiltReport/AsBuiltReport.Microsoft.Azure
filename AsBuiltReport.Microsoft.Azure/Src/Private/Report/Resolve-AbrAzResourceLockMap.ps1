function Resolve-AbrAzResourceLockMap {
    <#
    .SYNOPSIS
        Groups resource locks by the resource they are applied to.
    .DESCRIPTION
        Returns a hashtable keyed by the lower-cased resource ID of the locked resource, where each value
        is the array of locks applied directly to that resource.

        The output of Get-AzResourceLock has no property holding the locked resource. Both LockId and
        ResourceId hold the lock's own path, for example
        /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.KeyVault/vaults/{name}/providers/Microsoft.Authorization/locks/{lock},
        so the locked resource is that path without the trailing /providers/Microsoft.Authorization/locks/{lock}.

        Locks on a resource group or subscription are keyed by that scope. They are not copied to the
        resources inside it, so the map only holds locks applied directly to a resource.
    .PARAMETER Lock
        The locks returned by Get-AzResourceLock. Null or empty is allowed and returns an empty map.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE
        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks
        $LockMap[$AzKeyVault.ResourceId.ToLower()]
    .LINK

    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [object[]] $Lock
    )

    $LockMap = @{}
    foreach ($AzLock in $Lock) {
        $LockPath = if ($AzLock.LockId) { $AzLock.LockId } else { $AzLock.ResourceId }
        if ([string]::IsNullOrEmpty($LockPath)) { continue }

        $Key = ($LockPath -replace '/providers/Microsoft\.Authorization/locks/[^/]+$', '').ToLower()
        if (-not $LockMap.ContainsKey($Key)) { $LockMap[$Key] = @() }
        $LockMap[$Key] += $AzLock
    }

    return $LockMap
}
