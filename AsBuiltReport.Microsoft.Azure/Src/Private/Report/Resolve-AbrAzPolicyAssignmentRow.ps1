function Resolve-AbrAzPolicyAssignmentRow {
    <#
    .SYNOPSIS
        Builds the report row for an Azure Policy assignment.
    .DESCRIPTION
        Returns an ordered set of translated values for a policy assignment: name, description, location,
        scope, excluded scopes, definition type (policy or initiative) and enforcement mode. Used for
        assignments on subscriptions and resource groups, and on management groups.

        Reads $LocalizedData (the GetAbrAzPolicyAssignment block) and $AzLocationLookup from the caller.
    .PARAMETER Assignment
        The policy assignment returned by Get-AzPolicyAssignment.
    .PARAMETER PolicyDefinition
        The policy definitions, to tell whether the assignment is a policy.
    .PARAMETER InitiativeDefinition
        The initiative definitions, to tell whether the assignment is an initiative.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE
        $Row = Resolve-AbrAzPolicyAssignmentRow -Assignment $AzPolicyAssignment -PolicyDefinition $AzPolicyDefinitions -InitiativeDefinition $AzInitiativeDefinitions
    .LINK

    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [object] $Assignment,

        [Parameter()]
        [AllowNull()]
        [object[]] $PolicyDefinition,

        [Parameter()]
        [AllowNull()]
        [object[]] $InitiativeDefinition
    )

    $AzPolicyDef = $PolicyDefinition | Where-Object { $_.Id -eq $Assignment.PolicyDefinitionId }
    $AzInitiativeDef = $InitiativeDefinition | Where-Object { $_.Id -eq $Assignment.PolicyDefinitionId }
    $ExcludedScopes = @($Assignment.NotScope | Where-Object { $_ })
    $InObj = [Ordered]@{
        $LocalizedData.Name = $Assignment.DisplayName
        $LocalizedData.Description = $(if ($Assignment.Description) {
            $Assignment.Description
        } else {
            '--'
        })
        $LocalizedData.Location = $(if ($Assignment.Location) {
            $AzLocationLookup."$($Assignment.Location)"
        } else {
            '--'
        })
        $LocalizedData.Scope = Resolve-AbrAzPolicyScopeName -Scope $Assignment.Scope
        $LocalizedData.ExcludedScopes = $(if ($ExcludedScopes) {
            ($ExcludedScopes | ForEach-Object { Resolve-AbrAzPolicyScopeName -Scope $_ }) -join ', '
        } else {
            '--'
        })
        $LocalizedData.DefinitionType = $(if ($AzPolicyDef) {
            $LocalizedData.Policy
        } elseif ($AzInitiativeDef) {
            $LocalizedData.Initiative
        } else {
            $LocalizedData.Unknown
        })
        $LocalizedData.PolicyEnforcement = $(if ($Assignment.EnforcementMode -eq 'Default') {
            $LocalizedData.Enforce
        } else {
            $LocalizedData.DoNotEnforce
        })
    }
    return [PSCustomObject]$InObj
}
