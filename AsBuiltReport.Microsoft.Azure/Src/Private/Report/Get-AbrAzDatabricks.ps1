function Get-AbrAzDatabricks {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve Azure Databricks workspace information
    .DESCRIPTION
        Documents the configuration of Azure Databricks workspaces, including networking,
        encryption and security settings. Principal names and identifiers (creator, updater,
        managed identity principals) are deliberately not reported.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The Azure service is named "Azure Databricks" (plural-form name), not a collection.')]
    param ()

    begin {
        $LocalizedData = $reportTranslate.GetAbrAzDatabricks
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Databricks)
    }

    process {
        try {
            if ($InfoLevel.Databricks -ge 1) {
                # -WarningAction suppresses the Az.Databricks 2.0.0 breaking-change notice (PrivateEndpointConnection, Authorization and
                # ComplianceSecurityProfileComplianceStandard change from object to List). PrivateEndpointConnection is only counted and
                # enumerated below, which works for either type; the other two properties are not used.
                $AzDatabricksWorkspaces = Get-AzDatabricksWorkspace -WarningAction SilentlyContinue -ErrorAction SilentlyContinue | Sort-Object Name
                if ($AzDatabricksWorkspaces) {
                    Write-PScriboMessage $LocalizedData.Collecting
                    Section -Style Heading4 $LocalizedData.Heading {
                        if ($Options.ShowSectionInfo) {
                            Paragraph $LocalizedData.SectionInfo
                            BlankLine
                        }

                        $LockMap = @{}
                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        foreach ($Lock in $AllLocks) {
                            $Key = $Lock.ResourceId.ToLower()
                            if (-not $LockMap.ContainsKey($Key)) { $LockMap[$Key] = @() }
                            $LockMap[$Key] += $Lock
                        }

                        # Booleans on the workspace model are nullable, so null means not configured
                        $ToYesNo = {
                            param($Value)
                            if ($null -eq $Value) { $LocalizedData.NotConfigured }
                            elseif ($Value) { $LocalizedData.Yes }
                            else { $LocalizedData.No }
                        }
                        $OrNone = {
                            param($Value)
                            if ([string]::IsNullOrEmpty($Value)) { $LocalizedData.None } else { $Value }
                        }

                        $AzDatabricksInfo = @()
                        foreach ($AzDatabricks in $AzDatabricksWorkspaces) {
                            $IdParts = $AzDatabricks.Id.split('/')
                            $SubscriptionId = $IdParts[2]
                            $ResourceGroupName = $IdParts[4]
                            $ManagedResourceGroup = if ($AzDatabricks.ManagedResourceGroupId) { $AzDatabricks.ManagedResourceGroupId.split('/')[-1] } else { $null }
                            $VNetInjected = -not [string]::IsNullOrEmpty($AzDatabricks.CustomVirtualNetworkIdValue)
                            $PrivateEndpointCount = if ($AzDatabricks.PrivateEndpointConnection) { @($AzDatabricks.PrivateEndpointConnection).Count } else { 0 }

                            $InObj = [Ordered]@{
                                $LocalizedData.Name                = $AzDatabricks.Name
                                $LocalizedData.ResourceGroup       = $ResourceGroupName
                                $LocalizedData.Location            = $AzLocationLookup."$($AzDatabricks.Location)"
                                $LocalizedData.Subscription        = "$($AzSubscriptionLookup.$SubscriptionId)"
                                $LocalizedData.SubscriptionID      = $SubscriptionId
                                $LocalizedData.Sku                 = & $OrNone $AzDatabricks.SkuName
                                $LocalizedData.ProvisioningState   = $AzDatabricks.ProvisioningState
                                $LocalizedData.PublicNetworkAccess = & $OrNone $AzDatabricks.PublicNetworkAccess
                                $LocalizedData.WorkspaceUrl        = & $OrNone $AzDatabricks.Url
                                $LocalizedData.WorkspaceId         = & $OrNone $AzDatabricks.WorkspaceId
                                $LocalizedData.ManagedResourceGroup = & $OrNone $ManagedResourceGroup
                                $LocalizedData.NoPublicIp          = & $ToYesNo $AzDatabricks.EnableNoPublicIP
                                $LocalizedData.VNetInjection       = & $ToYesNo $VNetInjected
                                $LocalizedData.VirtualNetwork      = if ($VNetInjected) { $AzDatabricks.CustomVirtualNetworkIdValue.split('/')[-1] } else { $LocalizedData.None }
                                $LocalizedData.PublicSubnet        = & $OrNone $AzDatabricks.CustomPublicSubnetNameValue
                                $LocalizedData.PrivateSubnet       = & $OrNone $AzDatabricks.CustomPrivateSubnetNameValue
                                $LocalizedData.RequiredNsgRule     = & $OrNone $AzDatabricks.RequiredNsgRule
                                $LocalizedData.PrivateEndpoints    = $PrivateEndpointCount
                                $LocalizedData.DefaultStorageFirewall = & $OrNone $AzDatabricks.DefaultStorageFirewall
                                $LocalizedData.InfrastructureEncryption = & $ToYesNo $AzDatabricks.RequireInfrastructureEncryption
                                $LocalizedData.CustomerManagedKeyDbfs = & $ToYesNo $AzDatabricks.PrepareEncryption
                                $LocalizedData.ManagedDiskKeySource = & $OrNone $AzDatabricks.ManagedDiskKeySource
                                $LocalizedData.ManagedServicesKeySource = & $OrNone $AzDatabricks.ManagedServiceKeySource
                                $LocalizedData.ComplianceSecurityProfile = & $OrNone $AzDatabricks.ComplianceSecurityProfileValue
                                $LocalizedData.EnhancedSecurityMonitoring = & $OrNone $AzDatabricks.EnhancedSecurityMonitoringValue
                                $LocalizedData.AutomaticClusterUpdate = & $OrNone $AzDatabricks.AutomaticClusterUpdateValue
                                $LocalizedData.UnityCatalog        = & $ToYesNo $AzDatabricks.IsUcEnabled
                                $LocalizedData.ComputeMode         = & $OrNone $AzDatabricks.ComputeMode
                            }

                            $InObj[$LocalizedData.Locks] = $(
                                $rl = $LockMap[$AzDatabricks.Id.ToLower()]
                                if ($rl) { ($rl | ForEach-Object { "$($_.Name) ($($_.Properties.Level))" }) -join [Environment]::NewLine }
                                else { $LocalizedData.None }
                            )

                            if ($Options.ShowTags) {
                                # The Az.Databricks model exposes Tag, not Tags, and it is not an IDictionary
                                $TagTable = @{}
                                if ($AzDatabricks.Tag -is [System.Collections.IDictionary]) {
                                    foreach ($TagKey in $AzDatabricks.Tag.Keys) { $TagTable[$TagKey] = $AzDatabricks.Tag[$TagKey] }
                                } elseif ($AzDatabricks.Tag) {
                                    $TagObject = $AzDatabricks.Tag.ToJsonString() | ConvertFrom-Json
                                    foreach ($TagProperty in $TagObject.PSObject.Properties) { $TagTable[$TagProperty.Name] = $TagProperty.Value }
                                }
                                $InObj[$LocalizedData.Tags] = if ($TagTable.Count -eq 0) {
                                    $LocalizedData.None
                                } else {
                                    ($TagTable.Keys | Sort-Object | ForEach-Object { "$_`:`t$($TagTable[$_])" }) -join [Environment]::NewLine
                                }
                            }

                            $AzDatabricksInfo += [PSCustomObject]$InObj
                        }

                        if ($Healthcheck.Databricks.ProvisioningState) {
                            $AzDatabricksInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                        }
                        if ($Healthcheck.Databricks.PublicNetworkAccess) {
                            $AzDatabricksInfo | Where-Object { $_.$($LocalizedData.PublicNetworkAccess) -eq 'Enabled' } | Set-Style -Style Warning -Property $LocalizedData.PublicNetworkAccess
                        }
                        if ($Healthcheck.Databricks.NoPublicIp) {
                            $AzDatabricksInfo | Where-Object { $_.$($LocalizedData.NoPublicIp) -eq $LocalizedData.No } | Set-Style -Style Warning -Property $LocalizedData.NoPublicIp
                        }
                        if ($Healthcheck.Databricks.VNetInjection) {
                            $AzDatabricksInfo | Where-Object { $_.$($LocalizedData.VNetInjection) -eq $LocalizedData.No } | Set-Style -Style Warning -Property $LocalizedData.VNetInjection
                        }

                        if ($InfoLevel.Databricks -ge 2) {
                            Paragraph ($LocalizedData.ParagraphDetail -f $AzSubscription.Name)
                            foreach ($AzDatabricksRow in $AzDatabricksInfo) {
                                $WorkspaceName = $AzDatabricksRow.($LocalizedData.Name)
                                $WorkspaceRg = $AzDatabricksRow.($LocalizedData.ResourceGroup)
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $WorkspaceName {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.TableHeading) - $WorkspaceName"
                                        List         = $true
                                        ColumnWidths = 40, 60
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $AzDatabricksRow | Table @TableParams

                                    if ($InfoLevel.Databricks -ge 3) {
                                        # Match the model by resource group AND name: names are only unique within a resource group
                                        $FullWorkspace = $AzDatabricksWorkspaces | Where-Object { $_.Name -eq $WorkspaceName -and $_.Id.split('/')[4] -eq $WorkspaceRg }

                                        # -WarningAction suppresses the Az.Databricks 2.0.0 breaking-change notice (address prefix properties change from String[] to List[String]); those properties are not used here
                                        $AzVNetPeerings = Get-AzDatabricksVNetPeering -WorkspaceName $WorkspaceName -ResourceGroupName $WorkspaceRg -WarningAction SilentlyContinue -ErrorAction SilentlyContinue
                                        if ($AzVNetPeerings) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.VNetPeerings {
                                                $PeeringInfo = @()
                                                foreach ($Peering in $AzVNetPeerings) {
                                                    $PeeringObj = [Ordered]@{
                                                        $LocalizedData.Name                  = $Peering.Name
                                                        $LocalizedData.RemoteVirtualNetwork  = if ($Peering.RemoteVirtualNetworkId) { $Peering.RemoteVirtualNetworkId.split('/')[-1] } else { $LocalizedData.None }
                                                        $LocalizedData.PeeringState          = & $OrNone $Peering.PeeringState
                                                        $LocalizedData.AllowForwardedTraffic = & $ToYesNo $Peering.AllowForwardedTraffic
                                                        $LocalizedData.AllowGatewayTransit   = & $ToYesNo $Peering.AllowGatewayTransit
                                                        $LocalizedData.UseRemoteGateway      = & $ToYesNo $Peering.UseRemoteGateway
                                                    }
                                                    $PeeringInfo += [PSCustomObject]$PeeringObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.VNetPeerings) - $WorkspaceName"
                                                    List         = $false
                                                    ColumnWidths = 25, 25, 15, 12, 12, 11
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $PeeringInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }

                                        if ($FullWorkspace -and $FullWorkspace.PrivateEndpointConnection) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.PrivateEndpointConnections {
                                                $ConnectionInfo = @()
                                                foreach ($Connection in $FullWorkspace.PrivateEndpointConnection) {
                                                    $ConnectionObj = [Ordered]@{
                                                        $LocalizedData.Name              = $Connection.Name
                                                        $LocalizedData.ConnectionStatus  = & $OrNone $Connection.PrivateLinkServiceConnectionStateStatus
                                                        $LocalizedData.GroupId           = & $OrNone ($Connection.GroupId -join ', ')
                                                        $LocalizedData.ProvisioningState = & $OrNone $Connection.ProvisioningState
                                                    }
                                                    $ConnectionInfo += [PSCustomObject]$ConnectionObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.PrivateEndpointConnections) - $WorkspaceName"
                                                    List         = $false
                                                    ColumnWidths = 40, 20, 20, 20
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $ConnectionInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }

                                        if ($FullWorkspace -and $FullWorkspace.AccessConnectorId) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.AccessConnector {
                                                $ConnectorIdParts = $FullWorkspace.AccessConnectorId.split('/')
                                                $ConnectorObj = [Ordered]@{
                                                    $LocalizedData.Name          = $ConnectorIdParts[-1]
                                                    $LocalizedData.ResourceGroup = $ConnectorIdParts[4]
                                                    $LocalizedData.Subscription  = "$($AzSubscriptionLookup.($ConnectorIdParts[2]))"
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.AccessConnector) - $WorkspaceName"
                                                    List         = $false
                                                    ColumnWidths = 40, 35, 25
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                [PSCustomObject]$ConnectorObj | Table @TableParams
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            Paragraph ($LocalizedData.ParagraphSummary -f $AzSubscription.Name)
                            BlankLine
                            $TableParams = @{
                                Name         = "$($LocalizedData.TableHeading) - $($AzSubscription.Name)"
                                List         = $false
                                Columns      = $LocalizedData.Name, $LocalizedData.ResourceGroup, $LocalizedData.Location, $LocalizedData.Sku, $LocalizedData.ProvisioningState, $LocalizedData.PublicNetworkAccess
                                ColumnWidths = 22, 20, 14, 14, 15, 15
                            }
                            if ($Report.ShowTableCaptions) {
                                $TableParams['Caption'] = "- $($TableParams.Name)"
                            }
                            $AzDatabricksInfo | Table @TableParams
                        }
                    }
                }
            }
        } catch {
            # Report the exception type only: messages can quote principal names or IDs
            Write-PScriboMessage -IsWarning "$($LocalizedData.ErrorMessage) $($_.Exception.GetType().Name)"
        }
    }

    end {}
}
