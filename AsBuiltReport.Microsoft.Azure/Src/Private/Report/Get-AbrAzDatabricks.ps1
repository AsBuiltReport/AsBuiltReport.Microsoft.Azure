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

                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks

                        $AzDatabricksInfo = @()
                        foreach ($AzDatabricks in $AzDatabricksWorkspaces) {
                            $IdParts = $AzDatabricks.Id.split('/')
                            $SubscriptionId = $IdParts[2]
                            $ResourceGroupName = $IdParts[4]
                            $ManagedResourceGroup = if ($AzDatabricks.ManagedResourceGroupId) { $AzDatabricks.ManagedResourceGroupId.split('/')[-1] } else { $null }
                            $VNetInjected = -not [string]::IsNullOrEmpty($AzDatabricks.CustomVirtualNetworkIdValue)
                            $PrivateEndpointCount = if ($AzDatabricks.PrivateEndpointConnection) { @($AzDatabricks.PrivateEndpointConnection).Count } else { 0 }

                            # Booleans on the workspace model are nullable, so null is shown as not configured rather than No
                            $InObj = [Ordered]@{
                                $LocalizedData.Name                = $AzDatabricks.Name
                                $LocalizedData.ResourceGroup       = $ResourceGroupName
                                $LocalizedData.Location            = $AzLocationLookup."$($AzDatabricks.Location)"
                                $LocalizedData.Subscription        = "$($AzSubscriptionLookup.$SubscriptionId)"
                                $LocalizedData.SubscriptionID      = $SubscriptionId
                                $LocalizedData.Sku                 = if ($AzDatabricks.SkuName) { $AzDatabricks.SkuName } else { $LocalizedData.None }
                                $LocalizedData.ProvisioningState   = $AzDatabricks.ProvisioningState
                                $LocalizedData.PublicNetworkAccess = if ($AzDatabricks.PublicNetworkAccess) { $AzDatabricks.PublicNetworkAccess } else { $LocalizedData.None }
                                $LocalizedData.WorkspaceUrl        = if ($AzDatabricks.Url) { $AzDatabricks.Url } else { $LocalizedData.None }
                                $LocalizedData.WorkspaceId         = if ($AzDatabricks.WorkspaceId) { $AzDatabricks.WorkspaceId } else { $LocalizedData.None }
                                $LocalizedData.ManagedResourceGroup = if ($ManagedResourceGroup) { $ManagedResourceGroup } else { $LocalizedData.None }
                                $LocalizedData.NoPublicIp          = if ($null -eq $AzDatabricks.EnableNoPublicIP) { $LocalizedData.NotConfigured } elseif ($AzDatabricks.EnableNoPublicIP) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.VNetInjection       = if ($VNetInjected) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.VirtualNetwork      = if ($VNetInjected) { $AzDatabricks.CustomVirtualNetworkIdValue.split('/')[-1] } else { $LocalizedData.None }
                                $LocalizedData.PublicSubnet        = if ($AzDatabricks.CustomPublicSubnetNameValue) { $AzDatabricks.CustomPublicSubnetNameValue } else { $LocalizedData.None }
                                $LocalizedData.PrivateSubnet       = if ($AzDatabricks.CustomPrivateSubnetNameValue) { $AzDatabricks.CustomPrivateSubnetNameValue } else { $LocalizedData.None }
                                $LocalizedData.RequiredNsgRule     = if ($AzDatabricks.RequiredNsgRule) { $AzDatabricks.RequiredNsgRule } else { $LocalizedData.None }
                                $LocalizedData.PrivateEndpoints    = $PrivateEndpointCount
                                $LocalizedData.DefaultStorageFirewall = if ($AzDatabricks.DefaultStorageFirewall) { $AzDatabricks.DefaultStorageFirewall } else { $LocalizedData.None }
                                $LocalizedData.InfrastructureEncryption = if ($null -eq $AzDatabricks.RequireInfrastructureEncryption) { $LocalizedData.NotConfigured } elseif ($AzDatabricks.RequireInfrastructureEncryption) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.CustomerManagedKeyDbfs = if ($null -eq $AzDatabricks.PrepareEncryption) { $LocalizedData.NotConfigured } elseif ($AzDatabricks.PrepareEncryption) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.ManagedDiskKeySource = if ($AzDatabricks.ManagedDiskKeySource) { $AzDatabricks.ManagedDiskKeySource } else { $LocalizedData.None }
                                $LocalizedData.ManagedServicesKeySource = if ($AzDatabricks.ManagedServiceKeySource) { $AzDatabricks.ManagedServiceKeySource } else { $LocalizedData.None }
                                $LocalizedData.ComplianceSecurityProfile = if ($AzDatabricks.ComplianceSecurityProfileValue) { $AzDatabricks.ComplianceSecurityProfileValue } else { $LocalizedData.None }
                                $LocalizedData.EnhancedSecurityMonitoring = if ($AzDatabricks.EnhancedSecurityMonitoringValue) { $AzDatabricks.EnhancedSecurityMonitoringValue } else { $LocalizedData.None }
                                $LocalizedData.AutomaticClusterUpdate = if ($AzDatabricks.AutomaticClusterUpdateValue) { $AzDatabricks.AutomaticClusterUpdateValue } else { $LocalizedData.None }
                                $LocalizedData.UnityCatalog        = if ($null -eq $AzDatabricks.IsUcEnabled) { $LocalizedData.NotConfigured } elseif ($AzDatabricks.IsUcEnabled) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.ComputeMode         = if ($AzDatabricks.ComputeMode) { $AzDatabricks.ComputeMode } else { $LocalizedData.None }
                            }

                            $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzDatabricks.Id -LockMap $LockMap -None $LocalizedData.None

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
                                                        $LocalizedData.PeeringState          = if ($Peering.PeeringState) { $Peering.PeeringState } else { $LocalizedData.None }
                                                        $LocalizedData.AllowForwardedTraffic = if ($null -eq $Peering.AllowForwardedTraffic) { $LocalizedData.NotConfigured } elseif ($Peering.AllowForwardedTraffic) { $LocalizedData.Yes } else { $LocalizedData.No }
                                                        $LocalizedData.AllowGatewayTransit   = if ($null -eq $Peering.AllowGatewayTransit) { $LocalizedData.NotConfigured } elseif ($Peering.AllowGatewayTransit) { $LocalizedData.Yes } else { $LocalizedData.No }
                                                        $LocalizedData.UseRemoteGateway      = if ($null -eq $Peering.UseRemoteGateway) { $LocalizedData.NotConfigured } elseif ($Peering.UseRemoteGateway) { $LocalizedData.Yes } else { $LocalizedData.No }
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
                                                    $GroupIds = $Connection.GroupId -join ', '
                                                    $ConnectionObj = [Ordered]@{
                                                        $LocalizedData.Name              = $Connection.Name
                                                        $LocalizedData.ConnectionStatus  = if ($Connection.PrivateLinkServiceConnectionStateStatus) { $Connection.PrivateLinkServiceConnectionStateStatus } else { $LocalizedData.None }
                                                        $LocalizedData.GroupId           = if ($GroupIds) { $GroupIds } else { $LocalizedData.None }
                                                        $LocalizedData.ProvisioningState = if ($Connection.ProvisioningState) { $Connection.ProvisioningState } else { $LocalizedData.None }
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
