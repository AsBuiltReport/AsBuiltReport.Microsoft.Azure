function Get-AbrAzNatGateway {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve Azure NAT Gateway information
    .DESCRIPTION
        Documents the configuration of Azure NAT Gateways, including their SKU, idle timeout,
        availability zones, public IP addresses and prefixes, and the subnets they serve.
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
        $LocalizedData = $reportTranslate.GetAbrAzNatGateway
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.NatGateway)
    }

    process {
        try {
            if ($InfoLevel.NatGateway -ge 1) {
                $AzNatGateways = Get-AzNatGateway -ErrorAction SilentlyContinue | Sort-Object Name
                if ($AzNatGateways) {
                    Write-PScriboMessage $LocalizedData.Collecting
                    Section -Style Heading4 $LocalizedData.Heading {
                        if ($Options.ShowSectionInfo) {
                            Paragraph $LocalizedData.SectionInfo
                            BlankLine
                        }

                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks

                        # The NAT gateway model lists no subnets, so they are found from the subnets that reference the gateway
                        $AzVirtualNetworks = Get-AzVirtualNetwork -ErrorAction SilentlyContinue
                        $SubnetMap = @{}
                        foreach ($AzVirtualNetwork in $AzVirtualNetworks) {
                            foreach ($AzSubnet in $AzVirtualNetwork.Subnets) {
                                if ($AzSubnet.NatGateway -and $AzSubnet.NatGateway.Id) {
                                    $NatKey = $AzSubnet.NatGateway.Id.ToLower()
                                    if (-not $SubnetMap.ContainsKey($NatKey)) { $SubnetMap[$NatKey] = @() }
                                    $SubnetMap[$NatKey] += [PSCustomObject]@{
                                        VirtualNetwork = $AzVirtualNetwork.Name
                                        ResourceGroup  = $AzVirtualNetwork.ResourceGroupName
                                        Subnet         = $AzSubnet.Name
                                    }
                                }
                            }
                        }

                        # IPv4 and IPv6 addresses and prefixes are reported together
                        $GetAddressIds = { param($Nat) @(@($Nat.PublicIpAddresses) + @($Nat.PublicIpAddressesV6) | Where-Object { $_ -and $_.Id }) }
                        $GetPrefixIds = { param($Nat) @(@($Nat.PublicIpPrefixes) + @($Nat.PublicIpPrefixesV6) | Where-Object { $_ -and $_.Id }) }

                        # Rows stay in the same order as $AzNatGateways, so a row's gateway is found by position, not by name
                        $AzNatGatewayInfo = @()
                        foreach ($AzNatGateway in $AzNatGateways) {
                            $IdParts = $AzNatGateway.Id.split('/')
                            $SubscriptionId = $IdParts[2]
                            $AddressCount = @(& $GetAddressIds $AzNatGateway).Count
                            $PrefixCount = @(& $GetPrefixIds $AzNatGateway).Count
                            $ZoneList = @($AzNatGateway.Zones) -join ', '
                            $SubnetCount = if ($SubnetMap.ContainsKey($AzNatGateway.Id.ToLower())) { @($SubnetMap[$AzNatGateway.Id.ToLower()]).Count } else { 0 }

                            $InObj = [Ordered]@{
                                $LocalizedData.Name              = $AzNatGateway.Name
                                $LocalizedData.ResourceGroup     = $AzNatGateway.ResourceGroupName
                                $LocalizedData.Location          = $AzLocationLookup."$($AzNatGateway.Location)"
                                $LocalizedData.Subscription      = "$($AzSubscriptionLookup.$SubscriptionId)"
                                $LocalizedData.SubscriptionID    = $SubscriptionId
                                $LocalizedData.Sku               = if ($AzNatGateway.Sku.Name) { $AzNatGateway.Sku.Name } else { $LocalizedData.None }
                                $LocalizedData.IdleTimeout       = if ($AzNatGateway.IdleTimeoutInMinutes) { $AzNatGateway.IdleTimeoutInMinutes } else { $LocalizedData.None }
                                $LocalizedData.Zones             = if ($ZoneList) { $ZoneList } else { $LocalizedData.None }
                                $LocalizedData.PublicIpAddresses = $AddressCount
                                $LocalizedData.PublicIpPrefixes  = $PrefixCount
                                $LocalizedData.Subnets           = $SubnetCount
                                $LocalizedData.ProvisioningState = $AzNatGateway.ProvisioningState
                            }

                            $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzNatGateway.Id -LockMap $LockMap -None $LocalizedData.None

                            if ($Options.ShowTags) {
                                $TagTable = @{}
                                if ($AzNatGateway.Tag -is [System.Collections.IDictionary]) {
                                    foreach ($TagKey in $AzNatGateway.Tag.Keys) { $TagTable[$TagKey] = $AzNatGateway.Tag[$TagKey] }
                                }
                                $InObj[$LocalizedData.Tags] = if ($TagTable.Count -eq 0) {
                                    $LocalizedData.None
                                } else {
                                    ($TagTable.Keys | Sort-Object | ForEach-Object { "$_`:`t$($TagTable[$_])" }) -join [Environment]::NewLine
                                }
                            }

                            $AzNatGatewayInfo += [PSCustomObject]$InObj
                        }

                        if ($Healthcheck.NatGateway.ProvisioningState) {
                            $AzNatGatewayInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                        }
                        if ($Healthcheck.NatGateway.NoPublicIp) {
                            $AzNatGatewayInfo | Where-Object { $_.$($LocalizedData.PublicIpAddresses) -eq 0 -and $_.$($LocalizedData.PublicIpPrefixes) -eq 0 } | Set-Style -Style Warning -Property $LocalizedData.PublicIpAddresses
                        }
                        if ($Healthcheck.NatGateway.NoSubnet) {
                            $AzNatGatewayInfo | Where-Object { $_.$($LocalizedData.Subnets) -eq 0 } | Set-Style -Style Warning -Property $LocalizedData.Subnets
                        }

                        if ($InfoLevel.NatGateway -ge 2) {
                            Paragraph ($LocalizedData.ParagraphDetail -f $AzSubscription.Name)

                            if ($InfoLevel.NatGateway -ge 3) {
                                # Looked up once for all gateways: the NAT gateway holds only the IDs of its addresses and prefixes
                                $AddressMap = @{}
                                $AzPublicIps = Get-AzPublicIpAddress -ErrorAction SilentlyContinue
                                foreach ($AzPublicIp in $AzPublicIps) { $AddressMap[$AzPublicIp.Id.ToLower()] = $AzPublicIp.IpAddress }
                                $PrefixMap = @{}
                                $AzPublicIpPrefixes = Get-AzPublicIpPrefix -ErrorAction SilentlyContinue
                                foreach ($AzPublicIpPrefix in $AzPublicIpPrefixes) { $PrefixMap[$AzPublicIpPrefix.Id.ToLower()] = $AzPublicIpPrefix.IpPrefix }
                            }

                            for ($Index = 0; $Index -lt $AzNatGatewayInfo.Count; $Index++) {
                                $AzNatGatewayRow = $AzNatGatewayInfo[$Index]
                                $AzNatGateway = $AzNatGateways[$Index]
                                $NatGatewayName = $AzNatGatewayRow.($LocalizedData.Name)
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $NatGatewayName {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.TableHeading) - $NatGatewayName"
                                        List         = $true
                                        ColumnWidths = 40, 60
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $AzNatGatewayRow | Table @TableParams

                                    if ($InfoLevel.NatGateway -ge 3) {
                                        $AddressIds = @(& $GetAddressIds $AzNatGateway)
                                        if ($AddressIds.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.PublicIpAddresses {
                                                $AddressInfo = @()
                                                foreach ($AddressId in $AddressIds) {
                                                    $AddressIdParts = $AddressId.Id.split('/')
                                                    $IpAddress = $AddressMap[$AddressId.Id.ToLower()]
                                                    $AddressObj = [Ordered]@{
                                                        $LocalizedData.Name          = $AddressIdParts[-1]
                                                        $LocalizedData.ResourceGroup = $AddressIdParts[4]
                                                        $LocalizedData.IpAddress     = if ($IpAddress) { $IpAddress } else { $LocalizedData.None }
                                                    }
                                                    $AddressInfo += [PSCustomObject]$AddressObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.PublicIpAddresses) - $NatGatewayName"
                                                    List         = $false
                                                    ColumnWidths = 40, 30, 30
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $AddressInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }

                                        $PrefixIds = @(& $GetPrefixIds $AzNatGateway)
                                        if ($PrefixIds.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.PublicIpPrefixes {
                                                $PrefixInfo = @()
                                                foreach ($PrefixId in $PrefixIds) {
                                                    $PrefixIdParts = $PrefixId.Id.split('/')
                                                    $IpPrefix = $PrefixMap[$PrefixId.Id.ToLower()]
                                                    $PrefixObj = [Ordered]@{
                                                        $LocalizedData.Name          = $PrefixIdParts[-1]
                                                        $LocalizedData.ResourceGroup = $PrefixIdParts[4]
                                                        $LocalizedData.IpPrefix      = if ($IpPrefix) { $IpPrefix } else { $LocalizedData.None }
                                                    }
                                                    $PrefixInfo += [PSCustomObject]$PrefixObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.PublicIpPrefixes) - $NatGatewayName"
                                                    List         = $false
                                                    ColumnWidths = 40, 30, 30
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $PrefixInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }

                                        # Wrapped in @() so a single subnet is still an array: Windows PowerShell 5.1 unrolls it, and an object has no Count there
                                        $GatewaySubnets = @(if ($SubnetMap.ContainsKey($AzNatGateway.Id.ToLower())) { $SubnetMap[$AzNatGateway.Id.ToLower()] })
                                        if ($GatewaySubnets.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.Subnets {
                                                $SubnetInfo = @()
                                                foreach ($GatewaySubnet in $GatewaySubnets) {
                                                    $SubnetObj = [Ordered]@{
                                                        $LocalizedData.VirtualNetwork = $GatewaySubnet.VirtualNetwork
                                                        $LocalizedData.ResourceGroup  = $GatewaySubnet.ResourceGroup
                                                        $LocalizedData.Subnet         = $GatewaySubnet.Subnet
                                                    }
                                                    $SubnetInfo += [PSCustomObject]$SubnetObj
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.Subnets) - $NatGatewayName"
                                                    List         = $false
                                                    ColumnWidths = 40, 30, 30
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $SubnetInfo | Sort-Object { $_.($LocalizedData.VirtualNetwork) }, { $_.($LocalizedData.Subnet) } | Table @TableParams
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
                                Columns      = $LocalizedData.Name, $LocalizedData.ResourceGroup, $LocalizedData.Location, $LocalizedData.Sku, $LocalizedData.PublicIpAddresses, $LocalizedData.Subnets, $LocalizedData.ProvisioningState
                                ColumnWidths = 22, 18, 14, 10, 12, 10, 14
                            }
                            if ($Report.ShowTableCaptions) {
                                $TableParams['Caption'] = "- $($TableParams.Name)"
                            }
                            $AzNatGatewayInfo | Table @TableParams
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
