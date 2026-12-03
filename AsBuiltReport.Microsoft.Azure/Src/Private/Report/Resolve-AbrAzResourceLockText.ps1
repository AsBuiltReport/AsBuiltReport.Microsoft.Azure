function Resolve-AbrAzResourceLockText {
    <#
    .SYNOPSIS
        Returns the text for the Locks column of a resource.
    .DESCRIPTION
        Looks up the locks that apply to a resource in a map built by Resolve-AbrAzResourceLockMap.
        Locks applied directly to the resource are listed first as "name (level)". Locks inherited from
        the resource's resource group and from its subscription follow, marked with where they come from,
        for example "no-delete (CanNotDelete, inherited from resource group)".

        Returns the None text when no lock applies.
    .PARAMETER ResourceId
        The resource ID of the resource, for example /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.KeyVault/vaults/{name}.
    .PARAMETER LockMap
        The map returned by Resolve-AbrAzResourceLockMap.
    .PARAMETER None
        The text returned when no lock applies. Pass the section's own translated None string.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE
        $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzKeyVault.ResourceId -LockMap $LockMap -None $LocalizedData.None
    .LINK

    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $ResourceId,

        [Parameter(Mandatory)]
        [AllowNull()]
        [hashtable] $LockMap,

        [Parameter(Mandatory)]
        [string] $None
    )

    $Text = $reportTranslate.ResolveAbrAzResourceLockText
    $Lines = @()

    if ($LockMap -and $ResourceId) {
        $Key = $ResourceId.ToLower()
        $Scopes = @(@{ Id = $Key; Source = $null })
        if ($Key -match '^(/subscriptions/[^/]+)/resourcegroups/[^/]+') {
            $Scopes += @{ Id = $Matches[0]; Source = $Text.InheritedResourceGroup }
            $Scopes += @{ Id = $Matches[1]; Source = $Text.InheritedSubscription }
        } elseif ($Key -match '^/subscriptions/[^/]+') {
            $Scopes += @{ Id = $Matches[0]; Source = $Text.InheritedSubscription }
        }

        foreach ($Scope in $Scopes) {
            # The resource's own scope is listed first. A resource that is itself a group or subscription is not its own parent.
            if ($Scope.Source -and $Scope.Id -eq $Key) { continue }
            foreach ($AzLock in $LockMap[$Scope.Id]) {
                $Level = $AzLock.Properties.Level
                $Lines += if ($Scope.Source) { "$($AzLock.Name) ($Level, $($Scope.Source))" } else { "$($AzLock.Name) ($Level)" }
            }
        }
    }

    if ($Lines.Count -gt 0) { return ($Lines -join [Environment]::NewLine) }
    return $None
}