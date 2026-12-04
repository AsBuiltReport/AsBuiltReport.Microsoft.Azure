function Get-AbrAzContainerRegistry {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve Azure Container Registry information
    .DESCRIPTION
        Documents the configuration of Azure Container Registries, including SKU, network access,
        authentication, encryption and content policies, IP rules, private endpoint connections and
        geo-replications. Principal names and identifiers (creator, last modifier, managed identity
        principals) are deliberately not reported.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '', Justification = 'The Azure service is named "Azure Container Registry" and the function reports the registries of a subscription.')]
    param ()

    begin {
        $LocalizedData = $reportTranslate.GetAbrAzContainerRegistry
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.ContainerRegistry)
    }

    process {
        try {
            if ($InfoLevel.ContainerRegistry -ge 1) {
                $AzContainerRegistries = @(Get-AzContainerRegistry -ErrorAction SilentlyContinue | Sort-Object Name)
                if ($AzContainerRegistries.Count -gt 0) {
                    Write-PScriboMessage $LocalizedData.Collecting
                    Section -Style Heading4 $LocalizedData.Heading {
                        if ($Options.ShowSectionInfo) {
                            Paragraph $LocalizedData.SectionInfo
                            BlankLine
                        }

                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks

                        # Rows stay in the same order as $AzContainerRegistries, so a row's registry is found by position, not by name.
                        # Booleans on the registry model are nullable, so null is shown as not configured rather than No.
                        $AzContainerRegistryInfo = @()
                        foreach ($AzContainerRegistry in $AzContainerRegistries) {
                            $IdParts = $AzContainerRegistry.Id.split('/')
                            $SubscriptionId = $IdParts[2]
                            $ResourceGroupName = $IdParts[4]
                            $IpRules = @($AzContainerRegistry.NetworkRuleSetIPRule | Where-Object { $_ })
                            $PrivateEndpointConnections = @($AzContainerRegistry.PrivateEndpointConnection | Where-Object { $_ })
                            $CustomerManagedKey = -not [string]::IsNullOrEmpty($AzContainerRegistry.KeyVaultPropertyKeyIdentifier)
                            $CreationDate = if ($AzContainerRegistry.CreationDate) { ([datetime]$AzContainerRegistry.CreationDate).ToUniversalTime().ToString('yyyy-MM-dd HH:mm') + ' UTC' } else { $LocalizedData.None }

                            $RetentionPolicy = if ($AzContainerRegistry.RetentionPolicyStatus) { $AzContainerRegistry.RetentionPolicyStatus } else { $LocalizedData.NotConfigured }
                            if ($AzContainerRegistry.RetentionPolicyStatus -eq 'enabled' -and $AzContainerRegistry.RetentionPolicyDay) {
                                $RetentionPolicy = "$RetentionPolicy ($($AzContainerRegistry.RetentionPolicyDay) $($LocalizedData.Days))"
                            }
                            $SoftDeletePolicy = if ($AzContainerRegistry.SoftDeletePolicyStatus) { $AzContainerRegistry.SoftDeletePolicyStatus } else { $LocalizedData.NotConfigured }
                            if ($AzContainerRegistry.SoftDeletePolicyStatus -eq 'enabled' -and $AzContainerRegistry.SoftDeletePolicyRetentionDay) {
                                $SoftDeletePolicy = "$SoftDeletePolicy ($($AzContainerRegistry.SoftDeletePolicyRetentionDay) $($LocalizedData.Days))"
                            }

                            $InObj = [Ordered]@{
                                $LocalizedData.Name                      = $AzContainerRegistry.Name
                                $LocalizedData.ResourceGroup             = $ResourceGroupName
                                $LocalizedData.Location                  = $AzLocationLookup."$($AzContainerRegistry.Location)"
                                $LocalizedData.Subscription              = "$($AzSubscriptionLookup.$SubscriptionId)"
                                $LocalizedData.SubscriptionID            = $SubscriptionId
                                $LocalizedData.Sku                       = if ($AzContainerRegistry.SkuName) { $AzContainerRegistry.SkuName } else { $LocalizedData.None }
                                $LocalizedData.LoginServer               = if ($AzContainerRegistry.LoginServer) { $AzContainerRegistry.LoginServer } else { $LocalizedData.None }
                                $LocalizedData.CreationDate              = $CreationDate
                                $LocalizedData.ProvisioningState         = $AzContainerRegistry.ProvisioningState
                                $LocalizedData.PublicNetworkAccess       = if ($AzContainerRegistry.PublicNetworkAccess) { $AzContainerRegistry.PublicNetworkAccess } else { $LocalizedData.None }
                                $LocalizedData.AdminUser                 = if ($null -eq $AzContainerRegistry.AdminUserEnabled) { $LocalizedData.NotConfigured } elseif ($AzContainerRegistry.AdminUserEnabled) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                $LocalizedData.AnonymousPull             = if ($null -eq $AzContainerRegistry.AnonymousPullEnabled) { $LocalizedData.NotConfigured } elseif ($AzContainerRegistry.AnonymousPullEnabled) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                $LocalizedData.NetworkDefaultAction      = if ($AzContainerRegistry.NetworkRuleSetDefaultAction) { $AzContainerRegistry.NetworkRuleSetDefaultAction } else { $LocalizedData.None }
                                $LocalizedData.NetworkRuleBypass         = if ($AzContainerRegistry.NetworkRuleBypassOption) { $AzContainerRegistry.NetworkRuleBypassOption } else { $LocalizedData.None }
                                $LocalizedData.IpRules                   = $IpRules.Count
                                $LocalizedData.PrivateEndpointConnections = $PrivateEndpointConnections.Count
                                $LocalizedData.ZoneRedundancy            = if ($AzContainerRegistry.ZoneRedundancy) { $AzContainerRegistry.ZoneRedundancy } else { $LocalizedData.None }
                                $LocalizedData.DataEndpoint              = if ($null -eq $AzContainerRegistry.DataEndpointEnabled) { $LocalizedData.NotConfigured } elseif ($AzContainerRegistry.DataEndpointEnabled) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                $LocalizedData.CustomerManagedKey        = if ($CustomerManagedKey) { $LocalizedData.Yes } else { $LocalizedData.No }
                                $LocalizedData.IdentityType              = if ($AzContainerRegistry.IdentityType) { $AzContainerRegistry.IdentityType } else { $LocalizedData.None }
                                $LocalizedData.RetentionPolicy           = $RetentionPolicy
                                $LocalizedData.SoftDeletePolicy          = $SoftDeletePolicy
                                $LocalizedData.QuarantinePolicy          = if ($AzContainerRegistry.QuarantinePolicyStatus) { $AzContainerRegistry.QuarantinePolicyStatus } else { $LocalizedData.NotConfigured }
                                $LocalizedData.TrustPolicy               = if ($AzContainerRegistry.TrustPolicyStatus) { $AzContainerRegistry.TrustPolicyStatus } else { $LocalizedData.NotConfigured }
                                $LocalizedData.ExportPolicy              = if ($AzContainerRegistry.ExportPolicyStatus) { $AzContainerRegistry.ExportPolicyStatus } else { $LocalizedData.NotConfigured }
                                $LocalizedData.EntraAuthAsArm            = if ($AzContainerRegistry.AzureAdAuthenticationAsArmPolicyStatus) { $AzContainerRegistry.AzureAdAuthenticationAsArmPolicyStatus } else { $LocalizedData.NotConfigured }
                            }

                            $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzContainerRegistry.Id -LockMap $LockMap -None $LocalizedData.None

                            if ($Options.ShowTags) {
                                # The Az.ContainerRegistry model exposes Tag, not Tags, and it is not an IDictionary
                                $TagTable = @{}
                                if ($AzContainerRegistry.Tag -is [System.Collections.IDictionary]) {
                                    foreach ($TagKey in $AzContainerRegistry.Tag.Keys) { $TagTable[$TagKey] = $AzContainerRegistry.Tag[$TagKey] }
                                } elseif ($AzContainerRegistry.Tag) {
                                    $TagObject = $AzContainerRegistry.Tag.ToJsonString() | ConvertFrom-Json
                                    foreach ($TagProperty in $TagObject.PSObject.Properties) { $TagTable[$TagProperty.Name] = $TagProperty.Value }
                                }
                                $InObj[$LocalizedData.Tags] = if ($TagTable.Count -eq 0) {
                                    $LocalizedData.None
                                } else {
                                    ($TagTable.Keys | Sort-Object | ForEach-Object { "$_`:`t$($TagTable[$_])" }) -join [Environment]::NewLine
                                }
                            }

                            $AzContainerRegistryInfo += [PSCustomObject]$InObj
                        }

                        if ($Healthcheck.ContainerRegistry.ProvisioningState) {
                            $AzContainerRegistryInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                        }
                        if ($Healthcheck.ContainerRegistry.PublicNetworkAccess) {
                            $AzContainerRegistryInfo | Where-Object { $_.$($LocalizedData.PublicNetworkAccess) -eq 'Enabled' } | Set-Style -Style Warning -Property $LocalizedData.PublicNetworkAccess
                        }
                        if ($Healthcheck.ContainerRegistry.AdminUser) {
                            $AzContainerRegistryInfo | Where-Object { $_.$($LocalizedData.AdminUser) -eq $LocalizedData.Enabled } | Set-Style -Style Warning -Property $LocalizedData.AdminUser
                        }
                        if ($Healthcheck.ContainerRegistry.AnonymousPull) {
                            $AzContainerRegistryInfo | Where-Object { $_.$($LocalizedData.AnonymousPull) -eq $LocalizedData.Enabled } | Set-Style -Style Warning -Property $LocalizedData.AnonymousPull
                        }

                        if ($InfoLevel.ContainerRegistry -ge 2) {
                            Paragraph ($LocalizedData.ParagraphDetail -f $AzSubscription.Name)
                            for ($Index = 0; $Index -lt $AzContainerRegistryInfo.Count; $Index++) {
                                $AzContainerRegistryRow = $AzContainerRegistryInfo[$Index]
                                $AzContainerRegistry = $AzContainerRegistries[$Index]
                                # Taken from the registry itself, not its row: the row's property names are translated
                                $RegistryName = $AzContainerRegistry.Name
                                $RegistryRg = $AzContainerRegistry.Id.split('/')[4]
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $RegistryName {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.TableHeading) - $RegistryName"
                                        List         = $true
                                        ColumnWidths = 40, 60
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $AzContainerRegistryRow | Table @TableParams

                                    if ($InfoLevel.ContainerRegistry -ge 3) {
                                        $IpRules = @($AzContainerRegistry.NetworkRuleSetIPRule | Where-Object { $_ })
                                        if ($IpRules.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.IpRules {
                                                $IpRuleInfo = @()
                                                foreach ($IpRule in $IpRules) {
                                                    $IpRuleObj = [Ordered]@{
                                                        $LocalizedData.IpAddressOrRange = if ($IpRule.IPAddressOrRange) { $IpRule.IPAddressOrRange } else { $LocalizedData.None }
                                                        $LocalizedData.Action           = if ($IpRule.Action) { $IpRule.Action } else { $LocalizedData.None }
                                                    }
                                                    $IpRuleInfo += [PSCustomObject]$IpRuleObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.IpRules) - $RegistryName"
                                                    List         = $false
                                                    ColumnWidths = 60, 40
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $IpRuleInfo | Sort-Object { $_.($LocalizedData.IpAddressOrRange) } | Table @TableParams
                                            }
                                        }

                                        $PrivateEndpointConnections = @($AzContainerRegistry.PrivateEndpointConnection | Where-Object { $_ })
                                        if ($PrivateEndpointConnections.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.PrivateEndpointConnections {
                                                $ConnectionInfo = @()
                                                foreach ($Connection in $PrivateEndpointConnections) {
                                                    $PrivateEndpointName = if ($Connection.PrivateEndpointId) { $Connection.PrivateEndpointId.split('/')[-1] } else { $LocalizedData.None }
                                                    $ConnectionObj = [Ordered]@{
                                                        $LocalizedData.Name              = $Connection.Name
                                                        $LocalizedData.PrivateEndpoint   = $PrivateEndpointName
                                                        $LocalizedData.ConnectionStatus  = if ($Connection.PrivateLinkServiceConnectionStateStatus) { $Connection.PrivateLinkServiceConnectionStateStatus } else { $LocalizedData.None }
                                                        $LocalizedData.ProvisioningState = if ($Connection.ProvisioningState) { $Connection.ProvisioningState } else { $LocalizedData.None }
                                                    }
                                                    $ConnectionInfo += [PSCustomObject]$ConnectionObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.PrivateEndpointConnections) - $RegistryName"
                                                    List         = $false
                                                    ColumnWidths = 30, 30, 20, 20
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $ConnectionInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }

                                        # Geo-replication is a Premium feature. Replications belong to a resource group and registry, so both are needed.
                                        if ($AzContainerRegistry.SkuName -eq 'Premium') {
                                            $AzReplications = @(Get-AzContainerRegistryReplication -RegistryName $RegistryName -ResourceGroupName $RegistryRg -ErrorAction SilentlyContinue | Where-Object { $_ })
                                            if ($AzReplications.Count -gt 0) {
                                                Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.Replications {
                                                    $ReplicationInfo = @()
                                                    foreach ($AzReplication in $AzReplications) {
                                                        $ReplicationObj = [Ordered]@{
                                                            $LocalizedData.Name              = $AzReplication.Name
                                                            $LocalizedData.Location          = $AzLocationLookup."$($AzReplication.Location)"
                                                            $LocalizedData.ZoneRedundancy    = if ($AzReplication.ZoneRedundancy) { $AzReplication.ZoneRedundancy } else { $LocalizedData.None }
                                                            $LocalizedData.RegionEndpoint    = if ($null -eq $AzReplication.RegionEndpointEnabled) { $LocalizedData.NotConfigured } elseif ($AzReplication.RegionEndpointEnabled) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                                            $LocalizedData.ProvisioningState = if ($AzReplication.ProvisioningState) { $AzReplication.ProvisioningState } else { $LocalizedData.None }
                                                        }
                                                        $ReplicationInfo += [PSCustomObject]$ReplicationObj
                                                    }
                                                    $TableParams = @{
                                                        Name         = "$($LocalizedData.Replications) - $RegistryName"
                                                        List         = $false
                                                        ColumnWidths = 25, 20, 20, 15, 20
                                                    }
                                                    if ($Report.ShowTableCaptions) {
                                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                                    }
                                                    $ReplicationInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                                }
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
                                Columns      = $LocalizedData.Name, $LocalizedData.ResourceGroup, $LocalizedData.Location, $LocalizedData.Sku, $LocalizedData.PublicNetworkAccess, $LocalizedData.AdminUser, $LocalizedData.ProvisioningState
                                ColumnWidths = 20, 16, 12, 10, 14, 12, 16
                            }
                            if ($Report.ShowTableCaptions) {
                                $TableParams['Caption'] = "- $($TableParams.Name)"
                            }
                            $AzContainerRegistryInfo | Table @TableParams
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
