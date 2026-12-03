# Behaviour tests for Get-AbrAzRouteServer.
#
# Runs the real function with stubbed PScribo and Az commands, so no Azure connection is needed.
# The stubs follow the Az.Network PSRouteServer model (Learn class reference): the hosted subnet and public IP
# address are resource ID strings, the route server IP addresses are a list of strings, the BGP peerings are
# a Peerings property holding PSRouteServerPeer objects (Get-AzRouteServerPeer needs a peer name, so it cannot
# list them), and tags are `Tag`. These tests do not replace a run against a live tenant.
#
# Covered: summary and detail rows, hosted subnet parsing, optional properties, level 3 peering tables
# (kept with their own route server), health check styling, tags, locks, and every supported language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzRouteServer.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Get-AbrAzRouteServer.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'

    function New-TestPeering {
        param ([string] $Name, [long] $Asn = 65001, [string] $Ip = '10.0.1.4', [string] $ProvisioningState = 'Succeeded')
        [PSCustomObject]@{ Name = $Name; PeerAsn = $Asn; PeerIp = $Ip; ProvisioningState = $ProvisioningState }
    }
    function New-TestRouteServer {
        param (
            [string] $Name,
            [string] $ResourceGroup = 'rg-rs',
            [string] $ProvisioningState = 'Succeeded',
            [object[]] $Peerings = @((New-TestPeering "peer-$Name")),
            $BranchToBranch = $true,
            $Tag = $null
        )
        $Base = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Network"
        [PSCustomObject]@{
            Name                      = $Name
            Id                        = "$Base/virtualHubs/$Name"
            ResourceGroupName         = $ResourceGroup
            Location                  = 'westeurope'
            RouteServerAsn            = 65515
            RouteServerIps            = [System.Collections.Generic.List[string]]@('10.0.0.4', '10.0.0.5')
            HostedSubnet              = "$Base/virtualNetworks/vnet-hub/subnets/RouteServerSubnet"
            PublicIpAddress           = "$Base/publicIPAddresses/pip-$Name"
            AllowBranchToBranchTraffic = $BranchToBranch
            HubRoutingPreference      = 'ExpressRoute'
            ProvisioningState         = $ProvisioningState
            Peerings                  = $Peerings
            Tag                       = $Tag
        }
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
    function Get-AzRouteServer { [CmdletBinding()] param () $script:RouteServers }
    function Get-AzResourceLock { [CmdletBinding()] param () $script:Locks }

    function Invoke-RouteServer {
        param ([int] $Level = 2, [string] $Culture = 'en-US', [bool] $ShowTags = $false)
        $script:TableRows = @()
        $script:Warnings = @()
        $script:Styled = @()
        $InfoLevel = [PSCustomObject]@{ RouteServer = $Level }
        $Healthcheck = [PSCustomObject]@{ RouteServer = [PSCustomObject]@{ ProvisioningState = $true; NoPeering = $true } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $false; ShowTags = $ShowTags }
        $AzLocationLookup = @{ westeurope = 'West Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Rs' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Rs' }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzRouteServer
        Get-AbrAzRouteServer
    }

    function Get-TableRow {
        param ([string] $Table)
        ($script:TableRows | Where-Object { $_.Table -eq $Table }).Row
    }
}

Describe 'Get-AbrAzRouteServer' {
    BeforeEach {
        $script:Locks = @()
        $script:RouteServers = @((New-TestRouteServer 'rs-b'), (New-TestRouteServer 'rs-a'))
    }

    It 'Reports nothing when there are no route servers' {
        $script:RouteServers = @()
        Invoke-RouteServer
        $script:TableRows | Should -BeNullOrEmpty
        $script:Warnings | Should -BeNullOrEmpty
    }

    It 'Reports nothing at InfoLevel 0' {
        Invoke-RouteServer -Level 0
        $script:TableRows | Should -BeNullOrEmpty
    }

    It 'Shows one summary table, in name order, at InfoLevel 1' {
        Invoke-RouteServer -Level 1
        @($script:TableRows).Count | Should -Be 2
        $script:TableRows[0].Table | Should -Be "$($script:Text.TableHeading) - Sub-Rs"
        $script:TableRows[0].Row.($script:Text.Name) | Should -Be 'rs-a'
        $script:TableRows[1].Row.($script:Text.Name) | Should -Be 'rs-b'
    }

    It 'Reports the detail settings at InfoLevel 2' {
        Invoke-RouteServer
        $Row = Get-TableRow "$($script:Text.TableHeading) - rs-a"
        $Row.($script:Text.ResourceGroup) | Should -Be 'rg-rs'
        $Row.($script:Text.Subscription) | Should -Be 'Sub-Rs'
        $Row.($script:Text.Location) | Should -Be 'West Europe'
        $Row.($script:Text.Asn) | Should -Be 65515
        $Row.($script:Text.IpAddresses) | Should -Be '10.0.0.4, 10.0.0.5'
        $Row.($script:Text.VirtualNetwork) | Should -Be 'vnet-hub'
        $Row.($script:Text.Subnet) | Should -Be 'RouteServerSubnet'
        $Row.($script:Text.PublicIpAddress) | Should -Be 'pip-rs-a'
        $Row.($script:Text.BranchToBranch) | Should -Be $script:Text.Enabled
        $Row.($script:Text.HubRoutingPreference) | Should -Be 'ExpressRoute'
        $Row.($script:Text.Peerings) | Should -Be 1
    }

    It 'Reports a disabled and an unknown branch-to-branch setting' {
        $script:RouteServers = @((New-TestRouteServer 'rs-a' -BranchToBranch $false), (New-TestRouteServer 'rs-b' -BranchToBranch $null))
        Invoke-RouteServer
        (Get-TableRow "$($script:Text.TableHeading) - rs-a").($script:Text.BranchToBranch) | Should -Be $script:Text.Disabled
        (Get-TableRow "$($script:Text.TableHeading) - rs-b").($script:Text.BranchToBranch) | Should -Be $script:Text.None
    }

    It 'Reports missing optional properties as none rather than failing' {
        $Server = New-TestRouteServer 'rs-a'
        $Server.RouteServerAsn = $null
        $Server.RouteServerIps = $null
        $Server.HostedSubnet = $null
        $Server.PublicIpAddress = $null
        $Server.HubRoutingPreference = $null
        $Server.Peerings = $null
        $script:RouteServers = @($Server)
        Invoke-RouteServer -Level 3
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - rs-a"
        foreach ($Column in 'Asn', 'IpAddresses', 'VirtualNetwork', 'Subnet', 'PublicIpAddress', 'HubRoutingPreference') {
            $Row.($script:Text.$Column) | Should -Be $script:Text.None
        }
        $Row.($script:Text.Peerings) | Should -Be 0
    }

    It 'Counts a single peering as one' {
        Invoke-RouteServer
        (Get-TableRow "$($script:Text.TableHeading) - rs-a").($script:Text.Peerings) | Should -Be 1
    }

    It 'Shows the peerings only at InfoLevel 3' {
        Invoke-RouteServer -Level 2
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.PeeringsHeading) - rs-a"
    }

    # Each server's peerings must stay with that server, even when the peerings share a name
    It 'Keeps peerings with their own route server' {
        $script:RouteServers = @(
            (New-TestRouteServer 'rs-a' -Peerings @((New-TestPeering 'peer-1' -Asn 65001 -Ip '10.1.0.4')))
            (New-TestRouteServer 'rs-b' -Peerings @((New-TestPeering 'peer-1' -Asn 65002 -Ip '10.2.0.4'), (New-TestPeering 'peer-2' -Asn 65003 -Ip '10.2.0.5')))
        )
        Invoke-RouteServer -Level 3
        $A = @(($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.PeeringsHeading) - rs-a" }).Row)
        $B = @(($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.PeeringsHeading) - rs-b" }).Row)
        $A.Count | Should -Be 1
        $A[0].($script:Text.PeerAsn) | Should -Be 65001
        $A[0].($script:Text.PeerIp) | Should -Be '10.1.0.4'
        $B.Count | Should -Be 2
        $B[0].($script:Text.PeerAsn) | Should -Be 65002
        $B[1].($script:Text.Name) | Should -Be 'peer-2'
    }

    It 'Shows no peerings table for a route server with no peerings' {
        $script:RouteServers = @(New-TestRouteServer 'rs-a' -Peerings @())
        Invoke-RouteServer -Level 3
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.PeeringsHeading) - rs-a"
    }

    Context 'Health checks' {
        It 'Marks a route server that is not provisioned as critical' {
            $script:RouteServers = @((New-TestRouteServer 'rs-a' -ProvisioningState 'Failed'), (New-TestRouteServer 'rs-b'))
            Invoke-RouteServer
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.ProvisioningState })
            $Styled.Count | Should -Be 1
            $Styled[0].Style | Should -Be 'Critical'
            $Styled[0].Row.($script:Text.Name) | Should -Be 'rs-a'
        }

        It 'Marks a peering that is not provisioned as critical at InfoLevel 3' {
            $script:RouteServers = @(New-TestRouteServer 'rs-a' -Peerings @((New-TestPeering 'peer-ok'), (New-TestPeering 'peer-bad' -ProvisioningState 'Failed')))
            Invoke-RouteServer -Level 3
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.ProvisioningState })
            $Styled.Count | Should -Be 1
            $Styled[0].Row.($script:Text.Name) | Should -Be 'peer-bad'
        }

        It 'Warns about a route server with no peerings' {
            $script:RouteServers = @((New-TestRouteServer 'rs-a' -Peerings @()), (New-TestRouteServer 'rs-b'))
            Invoke-RouteServer
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.Peerings })
            $Styled.Count | Should -Be 1
            $Styled[0].Style | Should -Be 'Warning'
            $Styled[0].Row.($script:Text.Name) | Should -Be 'rs-a'
        }
    }

    Context 'Tags and locks' {
        It 'Reports tags only when ShowTags is on' {
            $script:RouteServers = @(New-TestRouteServer 'rs-a' -Tag @{ env = 'prod'; app = 'web' })
            Invoke-RouteServer
            (Get-TableRow "$($script:Text.TableHeading) - rs-a").PSObject.Properties.Name | Should -Not -Contain $script:Text.Tags
            Invoke-RouteServer -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - rs-a").($script:Text.Tags) | Should -Be "app:`tweb$([Environment]::NewLine)env:`tprod"
        }

        It 'Shows none for a route server with no tags' {
            Invoke-RouteServer -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - rs-a").($script:Text.Tags) | Should -Be $script:Text.None
        }

        It 'Reports a lock on the route server' {
            $LockPath = "$($script:RouteServers[1].Id)/providers/Microsoft.Authorization/locks/no-delete"
            $script:Locks = @([PSCustomObject]@{ ResourceId = $LockPath; LockId = $LockPath; Name = 'no-delete'; Properties = [PSCustomObject]@{ Level = 'CanNotDelete' } })
            Invoke-RouteServer
            (Get-TableRow "$($script:Text.TableHeading) - rs-a").($script:Text.Locks) | Should -Be 'no-delete (CanNotDelete)'
            (Get-TableRow "$($script:Text.TableHeading) - rs-b").($script:Text.Locks) | Should -Be $script:Text.None
        }
    }

    Context 'Errors' {
        It 'Warns rather than failing when collection throws' {
            function Get-AzRouteServer { [CmdletBinding()] param () throw 'boom' }
            Invoke-RouteServer
            @($script:Warnings).Count | Should -Be 1
            function Get-AzRouteServer { [CmdletBinding()] param () $script:RouteServers }
        }
    }
}

Describe 'Get-AbrAzRouteServer in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeEach {
        $script:Locks = @()
        $script:RouteServers = @(New-TestRouteServer 'rs-a')
    }

    # Column names are translated, so a hardcoded name would give an empty heading in some languages
    It 'Reports every table and child table at InfoLevel 3' {
        Invoke-RouteServer -Level 3 -Culture $Culture -ShowTags $true
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - rs-a"
        $Row.($script:Text.Name) | Should -Be 'rs-a'
        $Row.($script:Text.Peerings) | Should -Be 1
        $script:TableRows.Table | Should -Contain "$($script:Text.PeeringsHeading) - rs-a"
    }

    It 'Styles the health check column in the same language' {
        $script:RouteServers = @(New-TestRouteServer 'rs-a' -ProvisioningState 'Failed')
        Invoke-RouteServer -Level 1 -Culture $Culture
        $script:Styled.Property | Should -Contain $script:Text.ProvisioningState
    }
}
