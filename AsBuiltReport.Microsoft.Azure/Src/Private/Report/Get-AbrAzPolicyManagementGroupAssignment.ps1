function Get-AbrAzPolicyManagementGroupAssignment {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve the policy assignments made on management groups
    .DESCRIPTION
        Reports the policy assignments made directly on each management group, once, in the Management
        Group section. Every subscription below a management group inherits its assignments, so listing
        them under each subscription repeats the same rows many times in a large tenant.

        Records each management group it reports in $PolicyState, so Get-AbrAzPolicyAssignment leaves
        only those out of a subscription. A management group that cannot be read is not recorded, and
        its assignments stay with each subscription.
    .PARAMETER ManagementGroup
        The management groups to report, each with a Name (ID) and DisplayName.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [object[]] $ManagementGroup
    )

    begin {
        $LocalizedData = $reportTranslate.GetAbrAzPolicyManagementGroupAssignment
    }

    process {
        try {
            if ($InfoLevel.Policy.Assignments -gt 0 -and $ManagementGroup.Count -gt 0) {
                Write-PScriboMessage $LocalizedData.Collecting
                $AzPolicyDefinitions = Get-AzPolicyDefinition
                $AzInitiativeDefinitions = Get-AzPolicySetDefinition

                $GroupInfo = @()
                foreach ($AzManagementGroup in $ManagementGroup) {
                    $GroupScope = "/providers/Microsoft.Management/managementGroups/$($AzManagementGroup.Name)"
                    $GroupName = if ($AzManagementGroup.DisplayName) { $AzManagementGroup.DisplayName } else { $AzManagementGroup.Name }
                    try {
                        # A scope also returns what it inherits from the groups above it, so only assignments made on this group are kept
                        $AzGroupAssignments = @(Get-AzPolicyAssignment -Scope $GroupScope -ErrorAction Stop | Where-Object { $_ -and $_.Scope -eq $GroupScope } | Sort-Object DisplayName)
                    } catch {
                        Write-PScriboMessage -IsWarning ($LocalizedData.ManagementGroupError -f $GroupName, $_.Exception.GetType().Name)
                        continue
                    }
                    if ($null -ne $PolicyState) {
                        $PolicyState.ReportedManagementGroups[$GroupScope.ToLower()] = $GroupName
                    }
                    if ($AzGroupAssignments.Count -gt 0) {
                        $AssignmentRows = @()
                        foreach ($AzGroupAssignment in $AzGroupAssignments) {
                            $AssignmentRows += Resolve-AbrAzPolicyAssignmentRow -Assignment $AzGroupAssignment -PolicyDefinition $AzPolicyDefinitions -InitiativeDefinition $AzInitiativeDefinitions
                        }
                        $GroupInfo += [PSCustomObject]@{ Name = $GroupName; Rows = $AssignmentRows }
                    }
                }

                if ($GroupInfo.Count -gt 0) {
                    Section -Style NOTOCHeading3 -ExcludeFromTOC $LocalizedData.Heading {
                        Paragraph $LocalizedData.ParagraphManagementGroup
                        foreach ($Group in $GroupInfo) {
                            Section -Style NOTOCHeading4 -ExcludeFromTOC $Group.Name {
                                if ($InfoLevel.Policy.Assignments -ge 2) {
                                    foreach ($AssignmentRow in $Group.Rows) {
                                        $AssignmentName = $AssignmentRow.($LocalizedData.Name)
                                        Section -Style NOTOCHeading5 -ExcludeFromTOC $AssignmentName {
                                            $TableParams = @{
                                                Name         = "$($LocalizedData.TableHeading) - $($Group.Name) - $AssignmentName"
                                                List         = $true
                                                ColumnWidths = 40, 60
                                            }
                                            if ($Report.ShowTableCaptions) {
                                                $TableParams['Caption'] = "- $($TableParams.Name)"
                                            }
                                            $AssignmentRow | Table @TableParams
                                        }
                                    }
                                } else {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.TableHeadings) - $($Group.Name)"
                                        List         = $false
                                        Columns      = $LocalizedData.Name, $LocalizedData.DefinitionType, $LocalizedData.PolicyEnforcement
                                        Headers      = $LocalizedData.Name, $LocalizedData.Type, $LocalizedData.PolicyEnforcement
                                        ColumnWidths = 55, 20, 25
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $Group.Rows | Table @TableParams
                                }
                            }
                        }
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning $($_.Exception.Message)
        }
    }

    end {}
}
