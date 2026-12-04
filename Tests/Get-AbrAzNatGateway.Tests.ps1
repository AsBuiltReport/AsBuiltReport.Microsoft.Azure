# Behaviour tests for Get-AbrAzNatGateway.
#
# Runs the real function with stubbed PScribo and Az commands, so no Azure connection is needed.
# The stubs follow the Az.Network PSNatGateway model (Learn class reference): the SKU is an object with a Name,
# addresses and prefixes are lists of resource IDs (not objects with values), tags are `Tag`, and there is no
# Subnets property, so subnets are found from the virtual networks' subnets that reference the gateway.
# These tests do not replace a run against a live tenant.
#
# Covered: summary and detail rows, subnet association by gateway ID (including same-named gateways in
# different resource groups), level 3 child tables, health check styling, tags, and every supported language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzNatGateway.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Get-AbrAzNatGateway.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'

    function New-TestNatGateway {
        param (
            [string] $Name,
            [string] $ResourceGroup = 'rg-nat',
            [string] $ProvisioningState = 'Succeeded',
            [string[]] $PublicIpNames = @("pip-$Name"),
            [string[]] $PrefixNames = @(),
            [string[]] $Zones = @(),
            $Tag = $null
        )
        $Base = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Network"
        [PSCustomObject]@{
            Name                 = $Name
            Id                   = "$Base/natGateways/$Name"
            ResourceGroupName    = $ResourceGroup
            Location             = 'westeurope'
            Sku                  = [PSCustomObject]@{ Name = 'Standard' }
            IdleTimeoutInMinutes = 4
            Zones                = $Zones
            ProvisioningState    = $ProvisioningState
            PublicIpAddresses    = @($PublicIpNames | ForEach-Object { [PSCustomObject]@{ Id = "$Base/publicIPAddresses/$_" } })
            PublicIpAddressesV6  = $null
            PublicIpPrefixes     = @($PrefixNames | ForEach-Object { [PSCustomObject]@{ Id = "$Base/publicIPPrefixes/$_" } })
            PublicIpPrefixesV6   = $null
            Tag                  = $Tag
        }
    }
    function New-TestVirtualNetwork {
        param ([string] $Name, [string] $ResourceGroup = 'rg-nat', [object[]] $Subnets)
        [PSCustomObject]@{ Name = $Name; ResourceGroupName = $ResourceGroup; Subnets = $Subnets }
    }
    function New-TestSubnet {
        param ([string] $Name, $NatGateway)
        [PSCustomObject]@{ Name = $Name; NatGateway = if ($NatGateway) { [PSCustomObject]@{ Id = $NatGateway.Id } } else { $null } }
    }

    # PScribo stubs. Section rejects an empty name, as PScribo does.
    function Section {
        param (
            [string] $Style,
            [switch] $ExcludeFromTOC,
            [Parameter(Position = 0)][ValidateNotNullOrEmpty()][string] $Name,
            [Parameter(Position = 1)][scriptblock] $ScriptBlock
        )
        & $ScriptBlock
    }
    function Paragraph { param ([Parameter(Position = 0)][string] $Text) }
    function BlankLine { }
    function Table {
        param (
            [Parameter(ValueFromPipeline)] $InputObject,
            [string] $Name, [switch] $List, [int[]] $ColumnWidths, [string[]] $Columns, [string] $Caption
        )
        process { $script:TableRows += [PSCustomObject]@{ Table = $Name; Row = $InputObject } }
    }
    function Set-Style {
        param ([Parameter(ValueFromPipeline)] $InputObject, [string] $Style, [string] $Property)
        process { $script:Styled += [PSCustomObject]@{ Row = $InputObject; Style = $Style; Property = $Property } }
    }
    function Write-PScriboMessage {
        param ([switch] $IsWarning, [Parameter(Position = 0)][string] $Message)
        if ($IsWarning) { $script:Warnings += $Message }
    }

    # Az stubs
    function Get-AzNatGateway { [CmdletBinding()] param () $script:NatGateways }
    function Get-AzVirtualNetwork { [CmdletBinding()] param () $script:VirtualNetworks }
    function Get-AzPublicIpAddress { [CmdletBinding()] param () $script:PublicIps }
    function Get-AzPublicIpPrefix { [CmdletBinding()] param () $script:Prefixes }
    function Get-AzResourceLock { [CmdletBinding()] param () $script:Locks }

    function Invoke-NatGateway {
        param ([int] $Level = 2, [string] $Culture = 'en-US', [bool] $ShowTags = $false)
        $script:TableRows = @()
        $script:Warnings = @()
        $script:Styled = @()
        $InfoLevel = [PSCustomObject]@{ NatGateway = $Level }
        $Healthcheck = [PSCustomObject]@{ NatGateway = [PSCustomObject]@{ ProvisioningState = $true; NoPublicIp = $true; NoSubnet = $true } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $false; ShowTags = $ShowTags }
        $AzLocationLookup = @{ westeurope = 'West Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Nat' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Nat' }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzNatGateway
        Get-AbrAzNatGateway
    }

    function Get-TableRow {
        param ([string] $Table)
        ($script:TableRows | Where-Object { $_.Table -eq $Table }).Row
    }
}

Describe 'Get-AbrAzNatGateway' {
    BeforeEach {
        $script:Locks = @()
        $script:NatGateways = @((New-TestNatGateway 'nat-b'), (New-TestNatGateway 'nat-a'))
        $script:VirtualNetworks = @(New-TestVirtualNetwork 'vnet-a' -Subnets @(
                (New-TestSubnet 'snet-a' $script:NatGateways[1])
                (New-TestSubnet 'snet-b' $script:NatGateways[1])
                (New-TestSubnet 'snet-none' $null)
            ))
        $script:PublicIps = @()
        $script:Prefixes = @()
    }

    It 'Reports nothing when there are no NAT gateways' {
        $script:NatGateways = @()
        Invoke-NatGateway
        $script:TableRows | Should -BeNullOrEmpty
        $script:Warnings | Should -BeNullOrEmpty
    }

    It 'Reports nothing at InfoLevel 0' {
        Invoke-NatGateway -Level 0
        $script:TableRows | Should -BeNullOrEmpty
    }

    It 'Shows one summary table, in name order, at InfoLevel 1' {
        Invoke-NatGateway -Level 1
        @($script:TableRows).Count | Should -Be 2
        $script:TableRows[0].Table | Should -Be "$($script:Text.TableHeading) - Sub-Nat"
        $script:TableRows[0].Row.($script:Text.Name) | Should -Be 'nat-a'
        $script:TableRows[1].Row.($script:Text.Name) | Should -Be 'nat-b'
    }

    It 'Reports the detail settings at InfoLevel 2' {
        $script:NatGateways = @(New-TestNatGateway 'nat-a' -Zones @('1') -PrefixNames @('pfx-a'))
        $script:VirtualNetworks = @()
        Invoke-NatGateway
        $Row = Get-TableRow "$($script:Text.TableHeading) - nat-a"
        $Row.($script:Text.ResourceGroup) | Should -Be 'rg-nat'
        $Row.($script:Text.Subscription) | Should -Be 'Sub-Nat'
        $Row.($script:Text.Location) | Should -Be 'West Europe'
        $Row.($script:Text.Sku) | Should -Be 'Standard'
        $Row.($script:Text.IdleTimeout) | Should -Be 4
        $Row.($script:Text.Zones) | Should -Be '1'
        $Row.($script:Text.PublicIpAddresses) | Should -Be 1
        $Row.($script:Text.PublicIpPrefixes) | Should -Be 1
    }

    It 'Reports no zones, addresses or prefixes as none or 0 rather than failing' {
        $Gateway = New-TestNatGateway 'nat-a' -PublicIpNames @()
        $Gateway.PublicIpAddresses = $null
        $Gateway.PublicIpPrefixes = $null
        $Gateway.Sku = $null
        $script:NatGateways = @($Gateway)
        Invoke-NatGateway
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - nat-a"
        $Row.($script:Text.Zones) | Should -Be $script:Text.None
        $Row.($script:Text.Sku) | Should -Be $script:Text.None
        $Row.($script:Text.PublicIpAddresses) | Should -Be 0
        $Row.($script:Text.PublicIpPrefixes) | Should -Be 0
    }

    It 'Counts IPv6 addresses and prefixes with the IPv4 ones' {
        $Gateway = New-TestNatGateway 'nat-a' -PrefixNames @('pfx-a')
        $Gateway.PublicIpAddressesV6 = @([PSCustomObject]@{ Id = "$($Gateway.Id -replace 'natGateways.*$', '')publicIPAddresses/pip6" })
        $Gateway.PublicIpPrefixesV6 = @([PSCustomObject]@{ Id = "$($Gateway.Id -replace 'natGateways.*$', '')publicIPPrefixes/pfx6" })
        $script:NatGateways = @($Gateway)
        Invoke-NatGateway
        $Row = Get-TableRow "$($script:Text.TableHeading) - nat-a"
        $Row.($script:Text.PublicIpAddresses) | Should -Be 2
        $Row.($script:Text.PublicIpPrefixes) | Should -Be 2
    }

    It 'Counts the subnets that reference each gateway' {
        Invoke-NatGateway
        (Get-TableRow "$($script:Text.TableHeading) - nat-a").($script:Text.Subnets) | Should -Be 2
        (Get-TableRow "$($script:Text.TableHeading) - nat-b").($script:Text.Subnets) | Should -Be 0
    }

    # Names are only unique within a resource group, so subnets must be matched on the gateway's ID
    It 'Keeps subnets with their own gateway when two gateways share a name' {
        $First = New-TestNatGateway 'nat-shared' 'rg-one'
        $Second = New-TestNatGateway 'nat-shared' 'rg-two'
        $script:NatGateways = @($First, $Second)
        $script:VirtualNetworks = @(New-TestVirtualNetwork 'vnet-two' 'rg-two' -Subnets @((New-TestSubnet 'snet-two' $Second)))
        Invoke-NatGateway -Level 3
        $Tables = $script:TableRows | Where-Object { $_.Table -like "$($script:Text.Subnets) - nat-shared" }
        @($Tables).Count | Should -Be 1
        $Tables.Row.($script:Text.Subnet) | Should -Be 'snet-two'
        $Tables.Row.($script:Text.VirtualNetwork) | Should -Be 'vnet-two'
    }

    It 'Shows child tables only at InfoLevel 3' {
        Invoke-NatGateway -Level 2
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.Subnets) - nat-a"
    }

    It 'Resolves public IP addresses and prefixes to their values at InfoLevel 3' {
        $script:NatGateways = @(New-TestNatGateway 'nat-a' -PublicIpNames @('pip-1') -PrefixNames @('pfx-1'))
        $Base = "/subscriptions/$script:SubscriptionId/resourceGroups/rg-nat/providers/Microsoft.Network"
        $script:PublicIps = @([PSCustomObject]@{ Id = "$Base/publicIPAddresses/pip-1"; IpAddress = '20.1.2.3' })
        $script:Prefixes = @([PSCustomObject]@{ Id = "$Base/publicIPPrefixes/pfx-1"; IpPrefix = '20.9.9.0/30' })
        Invoke-NatGateway -Level 3
        $Address = Get-TableRow "$($script:Text.PublicIpAddresses) - nat-a"
        $Address.($script:Text.Name) | Should -Be 'pip-1'
        $Address.($script:Text.IpAddress) | Should -Be '20.1.2.3'
        (Get-TableRow "$($script:Text.PublicIpPrefixes) - nat-a").($script:Text.IpPrefix) | Should -Be '20.9.9.0/30'
    }

    It 'Shows none for an address whose value cannot be read' {
        Invoke-NatGateway -Level 3
        (Get-TableRow "$($script:Text.PublicIpAddresses) - nat-a").($script:Text.IpAddress) | Should -Be $script:Text.None
    }

    Context 'Health checks' {
        It 'Marks a gateway that is not provisioned as critical' {
            $script:NatGateways = @((New-TestNatGateway 'nat-a' -ProvisioningState 'Failed'), (New-TestNatGateway 'nat-b'))
            Invoke-NatGateway
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.ProvisioningState })
            $Styled.Count | Should -Be 1
            $Styled[0].Style | Should -Be 'Critical'
            $Styled[0].Row.($script:Text.Name) | Should -Be 'nat-a'
        }

        It 'Warns about a gateway with no public IP address or prefix' {
            $script:NatGateways = @((New-TestNatGateway 'nat-a' -PublicIpNames @()), (New-TestNatGateway 'nat-b' -PublicIpNames @() -PrefixNames @('pfx-b')), (New-TestNatGateway 'nat-c'))
            Invoke-NatGateway
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.PublicIpAddresses })
            $Styled.Count | Should -Be 1
            $Styled[0].Style | Should -Be 'Warning'
            $Styled[0].Row.($script:Text.Name) | Should -Be 'nat-a'
        }

        It 'Warns about a gateway with no subnet' {
            Invoke-NatGateway
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.Subnets })
            $Styled.Count | Should -Be 1
            $Styled[0].Row.($script:Text.Name) | Should -Be 'nat-b'
        }
    }

    Context 'Tags and locks' {
        It 'Reports tags only when ShowTags is on' {
            $script:NatGateways = @(New-TestNatGateway 'nat-a' -Tag @{ env = 'prod'; app = 'web' })
            Invoke-NatGateway
            (Get-TableRow "$($script:Text.TableHeading) - nat-a").PSObject.Properties.Name | Should -Not -Contain $script:Text.Tags
            Invoke-NatGateway -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - nat-a").($script:Text.Tags) | Should -Be "app:`tweb$([Environment]::NewLine)env:`tprod"
        }

        It 'Shows none for a gateway with no tags' {
            Invoke-NatGateway -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - nat-a").($script:Text.Tags) | Should -Be $script:Text.None
        }

        It 'Reports a lock on the gateway' {
            $LockPath = "$($script:NatGateways[1].Id)/providers/Microsoft.Authorization/locks/no-delete"
            $script:Locks = @([PSCustomObject]@{ ResourceId = $LockPath; LockId = $LockPath; Name = 'no-delete'; Properties = [PSCustomObject]@{ Level = 'CanNotDelete' } })
            Invoke-NatGateway
            (Get-TableRow "$($script:Text.TableHeading) - nat-a").($script:Text.Locks) | Should -Be 'no-delete (CanNotDelete)'
            (Get-TableRow "$($script:Text.TableHeading) - nat-b").($script:Text.Locks) | Should -Be $script:Text.None
        }
    }

    Context 'Errors' {
        It 'Warns rather than failing when collection throws' {
            function Get-AzNatGateway { [CmdletBinding()] param () throw 'boom' }
            Invoke-NatGateway
            @($script:Warnings).Count | Should -Be 1
            function Get-AzNatGateway { [CmdletBinding()] param () $script:NatGateways }
        }
    }
}

Describe 'Get-AbrAzNatGateway in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeEach {
        $script:Locks = @()
        $script:NatGateways = @(New-TestNatGateway 'nat-a' -PrefixNames @('pfx-a'))
        $script:VirtualNetworks = @(New-TestVirtualNetwork 'vnet-a' -Subnets @((New-TestSubnet 'snet-a' $script:NatGateways[0])))
        $script:PublicIps = @()
        $script:Prefixes = @()
    }

    # Column names are translated, so a hardcoded name would give an empty heading in some languages
    It 'Reports every table and child table at InfoLevel 3' {
        Invoke-NatGateway -Level 3 -Culture $Culture -ShowTags $true
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - nat-a"
        $Row.($script:Text.Name) | Should -Be 'nat-a'
        $Row.($script:Text.Subnets) | Should -Be 1
        $script:TableRows.Table | Should -Contain "$($script:Text.PublicIpAddresses) - nat-a"
        $script:TableRows.Table | Should -Contain "$($script:Text.PublicIpPrefixes) - nat-a"
        $script:TableRows.Table | Should -Contain "$($script:Text.Subnets) - nat-a"
    }

    It 'Styles the health check column in the same language' {
        $script:NatGateways = @(New-TestNatGateway 'nat-a' -ProvisioningState 'Failed')
        Invoke-NatGateway -Level 1 -Culture $Culture
        $script:Styled.Property | Should -Contain $script:Text.ProvisioningState
    }
}
