function Get-AbrAzRouteServer {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve Azure Route Server information
    .DESCRIPTION
        Documents the configuration of Azure Route Servers, including their ASN and IP addresses,
        hosted subnet, branch-to-branch setting and BGP peerings.
    .NOTES
        Version:        0.1.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    param ()

    begin {
        $LocalizedData = $reportTranslate.GetAbrAzRouteServer
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.RouteServer)
    }

    process {
        try {
            if ($InfoLevel.RouteServer -ge 1) {
                $AzRouteServers = Get-AzRouteServer -ErrorAction SilentlyContinue | Sort-Object Name
                if ($AzRouteServers) {
                    Write-PScriboMessage $LocalizedData.Collecting
                    Section -Style Heading4 $LocalizedData.Heading {
                        if ($Options.ShowSectionInfo) {
                            Paragraph $LocalizedData.SectionInfo
                            BlankLine
                        }

                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks

                        # Rows stay in the same order as $AzRouteServers, so a row's route server is found by position, not by name
                        $AzRouteServerInfo = @()
                        foreach ($AzRouteServer in $AzRouteServers) {
                            $IdParts = $AzRouteServer.Id.split('/')
                            $SubscriptionId = $IdParts[2]
                            $PeeringCount = @($AzRouteServer.Peerings | Where-Object { $_ }).Count
                            $IpList = @($AzRouteServer.RouteServerIps | Where-Object { $_ }) -join ', '

                            # The hosted subnet is a resource ID: /subscriptions/{id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{vnet}/subnets/{subnet}
                            $SubnetParts = @(if ($AzRouteServer.HostedSubnet) { $AzRouteServer.HostedSubnet.split('/') })
                            $HostedVNet = if ($SubnetParts.Count -ge 9) { $SubnetParts[8] } else { $null }
                            $HostedSubnetName = if ($SubnetParts.Count -ge 11) { $SubnetParts[10] } else { $null }

                            $InObj = [Ordered]@{
                                $LocalizedData.Name                 = $AzRouteServer.Name
                                $LocalizedData.ResourceGroup        = $AzRouteServer.ResourceGroupName
                                $LocalizedData.Location             = $AzLocationLookup."$($AzRouteServer.Location)"
                                $LocalizedData.Subscription         = "$($AzSubscriptionLookup.$SubscriptionId)"
                                $LocalizedData.SubscriptionID       = $SubscriptionId
                                $LocalizedData.Asn                  = if ($AzRouteServer.RouteServerAsn) { $AzRouteServer.RouteServerAsn } else { $LocalizedData.None }
                                $LocalizedData.IpAddresses          = if ($IpList) { $IpList } else { $LocalizedData.None }
                                $LocalizedData.VirtualNetwork       = if ($HostedVNet) { $HostedVNet } else { $LocalizedData.None }
                                $LocalizedData.Subnet               = if ($HostedSubnetName) { $HostedSubnetName } else { $LocalizedData.None }
                                $LocalizedData.PublicIpAddress      = if ($AzRouteServer.PublicIpAddress) { $AzRouteServer.PublicIpAddress.split('/')[-1] } else { $LocalizedData.None }
                                $LocalizedData.BranchToBranch       = if ($null -eq $AzRouteServer.AllowBranchToBranchTraffic) { $LocalizedData.None } elseif ($AzRouteServer.AllowBranchToBranchTraffic) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                $LocalizedData.HubRoutingPreference = if ($AzRouteServer.HubRoutingPreference) { $AzRouteServer.HubRoutingPreference } else { $LocalizedData.None }
                                $LocalizedData.Peerings             = $PeeringCount
                                $LocalizedData.ProvisioningState    = $AzRouteServer.ProvisioningState
                            }

                            $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzRouteServer.Id -LockMap $LockMap -None $LocalizedData.None

                            if ($Options.ShowTags) {
                                $TagTable = @{}
                                if ($AzRouteServer.Tag -is [System.Collections.IDictionary]) {
                                    foreach ($TagKey in $AzRouteServer.Tag.Keys) { $TagTable[$TagKey] = $AzRouteServer.Tag[$TagKey] }
                                }
                                $InObj[$LocalizedData.Tags] = if ($TagTable.Count -eq 0) {
                                    $LocalizedData.None
                                } else {
                                    ($TagTable.Keys | Sort-Object | ForEach-Object { "$_`:`t$($TagTable[$_])" }) -join [Environment]::NewLine
                                }
                            }

                            $AzRouteServerInfo += [PSCustomObject]$InObj
                        }

                        if ($Healthcheck.RouteServer.ProvisioningState) {
                            $AzRouteServerInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                        }
                        if ($Healthcheck.RouteServer.NoPeering) {
                            $AzRouteServerInfo | Where-Object { $_.$($LocalizedData.Peerings) -eq 0 } | Set-Style -Style Warning -Property $LocalizedData.Peerings
                        }

                        if ($InfoLevel.RouteServer -ge 2) {
                            Paragraph ($LocalizedData.ParagraphDetail -f $AzSubscription.Name)

                            for ($Index = 0; $Index -lt $AzRouteServerInfo.Count; $Index++) {
                                $AzRouteServerRow = $AzRouteServerInfo[$Index]
                                $AzRouteServer = $AzRouteServers[$Index]
                                $RouteServerName = $AzRouteServerRow.($LocalizedData.Name)
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $RouteServerName {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.TableHeading) - $RouteServerName"
                                        List         = $true
                                        ColumnWidths = 40, 60
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $AzRouteServerRow | Table @TableParams

                                    if ($InfoLevel.RouteServer -ge 3) {
                                        $AzPeerings = @($AzRouteServer.Peerings | Where-Object { $_ })
                                        if ($AzPeerings.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.PeeringsHeading {
                                                $PeeringInfo = @()
                                                foreach ($AzPeering in $AzPeerings) {
                                                    $PeeringObj = [Ordered]@{
                                                        $LocalizedData.Name              = $AzPeering.Name
                                                        $LocalizedData.PeerAsn           = if ($AzPeering.PeerAsn) { $AzPeering.PeerAsn } else { $LocalizedData.None }
                                                        $LocalizedData.PeerIp            = if ($AzPeering.PeerIp) { $AzPeering.PeerIp } else { $LocalizedData.None }
                                                        $LocalizedData.ProvisioningState = $AzPeering.ProvisioningState
                                                    }
                                                    $PeeringInfo += [PSCustomObject]$PeeringObj
                                                }
                                                if ($Healthcheck.RouteServer.ProvisioningState) {
                                                    $PeeringInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.PeeringsHeading) - $RouteServerName"
                                                    List         = $false
                                                    ColumnWidths = 34, 20, 26, 20
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $PeeringInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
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
                                Columns      = $LocalizedData.Name, $LocalizedData.ResourceGroup, $LocalizedData.Location, $LocalizedData.Asn, $LocalizedData.IpAddresses, $LocalizedData.BranchToBranch, $LocalizedData.Peerings, $LocalizedData.ProvisioningState
                                ColumnWidths = 20, 16, 12, 9, 17, 10, 8, 8
                            }
                            if ($Report.ShowTableCaptions) {
                                $TableParams['Caption'] = "- $($TableParams.Name)"
                            }
                            $AzRouteServerInfo | Table @TableParams
                        }
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "$($LocalizedData.ErrorMessage) $($_.Exception.Message)"
        }
    }

    end {}
}
