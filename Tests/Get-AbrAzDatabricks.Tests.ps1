# Behaviour tests for Get-AbrAzDatabricks.
#
# Runs the real function with stubbed PScribo and Az commands, so no Azure connection is needed.
# The stubs follow the Az.Databricks 2.0.0 models (checked with reflection on IWorkspace):
# the workspace has no ResourceGroupName (it is parsed from Id), the URL is `Url`, tags are `Tag`
# rather than `Tags`, and the booleans are nullable. These tests do not replace a run against a live tenant.
#
# Covered: summary and detail rows, child tables keyed by resource group and name, health check styling,
# tags, that creator / principal identities are never reported, and every supported language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzDatabricks.Tests.ps1

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Get-AbrAzDatabricks.ps1')
    # The Locks column looks locks up through this helper, so it is loaded with the function
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'
    # Values that must never reach the report: creator and principal identities on the workspace model
    $script:SecretUpn = 'alice.creator@contoso.example'
    $script:SecretOid = '99999999-aaaa-bbbb-cccc-999999999999'

    function New-TestWorkspace {
        param (
            [string] $Name,
            [string] $ResourceGroup = 'rg-dbx',
            [string] $PublicNetworkAccess = 'Disabled',
            [string] $ProvisioningState = 'Succeeded',
            [object] $EnableNoPublicIP = $true,
            [string] $VNetName = 'vnet-dbx',
            $Tag = $null
        )
        [PSCustomObject]@{
            Name                            = $Name
            Id                              = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Databricks/workspaces/$Name"
            Location                        = 'westeurope'
            SkuName                         = 'premium'
            ProvisioningState               = $ProvisioningState
            PublicNetworkAccess             = $PublicNetworkAccess
            RequiredNsgRule                 = 'NoAzureDatabricksRules'
            Url                             = "adb-1.$Name.azuredatabricks.net"
            WorkspaceId                     = '1234567890'
            ManagedResourceGroupId          = "/subscriptions/$script:SubscriptionId/resourceGroups/databricks-rg-$Name"
            EnableNoPublicIP                = $EnableNoPublicIP
            CustomVirtualNetworkIdValue     = if ($VNetName) { "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Network/virtualNetworks/$VNetName" } else { $null }
            CustomPublicSubnetNameValue     = 'snet-public'
            CustomPrivateSubnetNameValue    = 'snet-private'
            PrivateEndpointConnection       = @([PSCustomObject]@{ Name = "pe-$Name"; PrivateLinkServiceConnectionStateStatus = 'Approved'; GroupId = @('databricks_ui_api'); ProvisioningState = 'Succeeded' })
            RequireInfrastructureEncryption = $true
            PrepareEncryption               = $false
            ManagedDiskKeySource            = $null
            ManagedServiceKeySource         = $null
            ComplianceSecurityProfileValue  = 'Disabled'
            EnhancedSecurityMonitoringValue = 'Disabled'
            AutomaticClusterUpdateValue     = 'Disabled'
            IsUcEnabled                     = $true
            ComputeMode                     = 'Hybrid'
            DefaultStorageFirewall          = 'Enabled'
            AccessConnectorId               = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Databricks/accessConnectors/ac-$Name"
            Tag                             = $Tag
            # Identity fields that exist on the real model and must not be reported
            CreatedByOid                    = $script:SecretOid
            UpdatedByOid                    = $script:SecretOid
            SystemDataCreatedBy             = $script:SecretUpn
            SystemDataLastModifiedBy        = $script:SecretUpn
            StorageAccountIdentityPrincipalId = $script:SecretOid
            ManagedDiskIdentityPrincipalId  = $script:SecretOid
        }
    }
    function New-TestPeering {
        param ([string] $Name, [string] $RemoteVNet)
        [PSCustomObject]@{
            Name                   = $Name
            RemoteVirtualNetworkId = "/subscriptions/$script:SubscriptionId/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/$RemoteVNet"
            PeeringState           = 'Connected'
            AllowForwardedTraffic  = $false
            AllowGatewayTransit    = $false
            UseRemoteGateway       = $true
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
    # Records which property of which row was styled, so health check tests can assert on both
    function Set-Style {
        param ([Parameter(ValueFromPipeline)] $InputObject, [string] $Style, [string] $Property)
        process { $script:Styled += [PSCustomObject]@{ Row = $InputObject; Style = $Style; Property = $Property } }
    }
    function Write-PScriboMessage {
        param ([switch] $IsWarning, [Parameter(Position = 0)][string] $Message)
        if ($IsWarning) { $script:Warnings += $Message }
    }

    # Az stubs. Peerings belong to a resource group and workspace, so lookups need both.
    function Get-AzDatabricksWorkspace {
        [CmdletBinding()] param ()
        if ($script:ThrowOnWorkspace) { throw "Authorization failed for $script:SecretUpn ($script:SecretOid)" }
        $script:Workspaces
    }
    function Get-AzDatabricksVNetPeering {
        [CmdletBinding()] param ($WorkspaceName, $ResourceGroupName)
        $script:Peerings["$ResourceGroupName/$WorkspaceName"]
    }
    function Get-AzResourceLock { [CmdletBinding()] param () $script:Locks }

    function Invoke-Databricks {
        param ([int] $Level = 2, [string] $Culture = 'en-US', [bool] $ShowTags = $false)
        $script:TableRows = @()
        $script:Warnings = @()
        $script:Styled = @()
        $InfoLevel = [PSCustomObject]@{ Databricks = $Level }
        $Healthcheck = [PSCustomObject]@{ Databricks = [PSCustomObject]@{ ProvisioningState = $true; PublicNetworkAccess = $true; NoPublicIp = $true; VNetInjection = $true } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $false; ShowTags = $ShowTags }
        $AzLocationLookup = @{ westeurope = 'West Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Dbx' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Dbx' }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzDatabricks
        Get-AbrAzDatabricks
    }

    function Get-TableRow {
        param ([string] $Table)
        ($script:TableRows | Where-Object { $_.Table -eq $Table }).Row
    }
}

Describe 'Get-AbrAzDatabricks' {
    BeforeEach {
        $script:ThrowOnWorkspace = $false
        $script:Locks = @()
        $script:Workspaces = @((New-TestWorkspace 'dbx-b'), (New-TestWorkspace 'dbx-a'))
        $script:Peerings = @{}
    }

    It 'Reports nothing when there are no workspaces' {
        $script:Workspaces = @()
        Invoke-Databricks
        $script:TableRows | Should -BeNullOrEmpty
        $script:Warnings | Should -BeNullOrEmpty
    }

    It 'Reports nothing at InfoLevel 0' {
        Invoke-Databricks -Level 0
        $script:TableRows | Should -BeNullOrEmpty
    }

    It 'Shows one summary table, in name order, at InfoLevel 1' {
        Invoke-Databricks -Level 1
        $script:TableRows.Count | Should -Be 2
        $script:TableRows[0].Table | Should -Be "$($script:Text.TableHeading) - Sub-Dbx"
        @($script:TableRows.Row).Count | Should -Be 2
        $script:TableRows[0].Row.($script:Text.Name) | Should -Be 'dbx-a'
        $script:TableRows[1].Row.($script:Text.Name) | Should -Be 'dbx-b'
    }

    It 'Parses the resource group and subscription from the resource ID' {
        $script:Workspaces = @(New-TestWorkspace 'dbx-a' 'rg-other')
        Invoke-Databricks
        $Row = Get-TableRow "$($script:Text.TableHeading) - dbx-a"
        $Row.($script:Text.ResourceGroup) | Should -Be 'rg-other'
        $Row.($script:Text.Subscription) | Should -Be 'Sub-Dbx'
        $Row.($script:Text.Location) | Should -Be 'West Europe'
    }

    It 'Reports the detail settings at InfoLevel 2' {
        Invoke-Databricks
        $Row = Get-TableRow "$($script:Text.TableHeading) - dbx-a"
        $Row.($script:Text.WorkspaceUrl) | Should -Be 'adb-1.dbx-a.azuredatabricks.net'
        $Row.($script:Text.ManagedResourceGroup) | Should -Be 'databricks-rg-dbx-a'
        $Row.($script:Text.NoPublicIp) | Should -Be $script:Text.Yes
        $Row.($script:Text.VNetInjection) | Should -Be $script:Text.Yes
        $Row.($script:Text.VirtualNetwork) | Should -Be 'vnet-dbx'
        $Row.($script:Text.CustomerManagedKeyDbfs) | Should -Be $script:Text.No
        $Row.($script:Text.PrivateEndpoints) | Should -Be 1
    }

    It 'Reports null optional settings as not configured or none rather than failing' {
        $Workspace = New-TestWorkspace 'dbx-a' -EnableNoPublicIP $null -VNetName ''
        $Workspace.IsUcEnabled = $null
        $Workspace.SkuName = $null
        $Workspace.PrivateEndpointConnection = $null
        $script:Workspaces = @($Workspace)
        Invoke-Databricks
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - dbx-a"
        $Row.($script:Text.NoPublicIp) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.UnityCatalog) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.Sku) | Should -Be $script:Text.None
        $Row.($script:Text.VirtualNetwork) | Should -Be $script:Text.None
        $Row.($script:Text.PrivateEndpoints) | Should -Be 0
    }

    It 'Reports resource locks' {
        # Matches Get-AzResourceLock: ResourceId and LockId both hold the lock's own path, not the locked resource's
        $LockPath = "$($script:Workspaces[1].Id)/providers/Microsoft.Authorization/locks/no-delete"
        $script:Locks = @([PSCustomObject]@{ ResourceId = $LockPath; LockId = $LockPath; Name = 'no-delete'; Properties = [PSCustomObject]@{ Level = 'CanNotDelete' } })
        Invoke-Databricks
        (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Locks) | Should -Be 'no-delete (CanNotDelete)'
        (Get-TableRow "$($script:Text.TableHeading) - dbx-b").($script:Text.Locks) | Should -Be $script:Text.None
    }

    It 'Reports a resource group lock as inherited' {
        $LockPath = "$($script:Workspaces[1].Id -replace '/providers/.*$', '')/providers/Microsoft.Authorization/locks/rg-lock"
        $script:Locks = @([PSCustomObject]@{ ResourceId = $LockPath; LockId = $LockPath; Name = 'rg-lock'; Properties = [PSCustomObject]@{ Level = 'ReadOnly' } })
        Invoke-Databricks
        (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Locks) | Should -Match '^rg-lock \(ReadOnly, .+\)$'
    }

    Context 'Tags' {
        It 'Omits tags unless ShowTags is on' {
            $script:Workspaces = @(New-TestWorkspace 'dbx-a' -Tag @{ env = 'prod' })
            Invoke-Databricks
            (Get-TableRow "$($script:Text.TableHeading) - dbx-a").PSObject.Properties.Name | Should -Not -Contain $script:Text.Tags
        }

        It 'Reads tags from the dictionary on the Tag property' {
            $script:Workspaces = @(New-TestWorkspace 'dbx-a' -Tag @{ env = 'prod' })
            Invoke-Databricks -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Tags) | Should -Be "env:`tprod"
        }

        # The real Az.Databricks tag class is not an IDictionary: it only offers ToJsonString()
        It 'Reads tags from the Az model type, which is not a dictionary' {
            $Tag = [PSCustomObject]@{}
            $Tag | Add-Member -MemberType ScriptMethod -Name ToJsonString -Value { '{"env":"prod"}' }
            $script:Workspaces = @(New-TestWorkspace 'dbx-a' -Tag $Tag)
            Invoke-Databricks -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Tags) | Should -Be "env:`tprod"
        }

        It 'Reports none for a workspace without tags' {
            Invoke-Databricks -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Tags) | Should -Be $script:Text.None
        }
    }

    Context 'Health checks' {
        It 'Styles only the settings that fail' {
            $script:Workspaces = @(
                (New-TestWorkspace 'dbx-bad' -PublicNetworkAccess 'Enabled' -ProvisioningState 'Failed' -EnableNoPublicIP $false -VNetName ''),
                (New-TestWorkspace 'dbx-good')
            )
            Invoke-Databricks
            $Bad = @($script:Styled | Where-Object { $_.Row.($script:Text.Name) -eq 'dbx-bad' })
            $Bad.Property | Sort-Object | Should -Be @($script:Text.NoPublicIp, $script:Text.ProvisioningState, $script:Text.PublicNetworkAccess, $script:Text.VNetInjection | Sort-Object)
            ($Bad | Where-Object { $_.Property -eq $script:Text.ProvisioningState }).Style | Should -Be 'Critical'
            ($Bad | Where-Object { $_.Property -eq $script:Text.PublicNetworkAccess }).Style | Should -Be 'Warning'
            $script:Styled | Where-Object { $_.Row.($script:Text.Name) -eq 'dbx-good' } | Should -BeNullOrEmpty
        }

        It 'Does not flag a setting that is not configured' {
            $script:Workspaces = @(New-TestWorkspace 'dbx-a' -EnableNoPublicIP $null)
            Invoke-Databricks
            $script:Styled | Where-Object { $_.Property -eq $script:Text.NoPublicIp } | Should -BeNullOrEmpty
        }
    }

    Context 'Associated objects at InfoLevel 3' {
        BeforeEach {
            $script:Peerings = @{
                'rg-dbx/dbx-a' = @((New-TestPeering 'peer-b' 'vnet-hub-b'), (New-TestPeering 'peer-a' 'vnet-hub-a'))
                'rg-dbx/dbx-b' = @(New-TestPeering 'peer-shared' 'vnet-hub-c')
            }
        }

        It 'Is not collected at InfoLevel 2' {
            Invoke-Databricks -Level 2
            Get-TableRow "$($script:Text.VNetPeerings) - dbx-a" | Should -BeNullOrEmpty
            Get-TableRow "$($script:Text.PrivateEndpointConnections) - dbx-a" | Should -BeNullOrEmpty
        }

        It 'Shows peerings, private endpoint connections and the access connector for each workspace' {
            Invoke-Databricks -Level 3
            $Peerings = @(Get-TableRow "$($script:Text.VNetPeerings) - dbx-a")
            $Peerings.($script:Text.Name) | Should -Be @('peer-a', 'peer-b')
            $Peerings[0].($script:Text.RemoteVirtualNetwork) | Should -Be 'vnet-hub-a'
            $Peerings[0].($script:Text.UseRemoteGateway) | Should -Be $script:Text.Yes
            (Get-TableRow "$($script:Text.PrivateEndpointConnections) - dbx-a").($script:Text.ConnectionStatus) | Should -Be 'Approved'
            (Get-TableRow "$($script:Text.AccessConnector) - dbx-a").($script:Text.Name) | Should -Be 'ac-dbx-a'
        }

        # Same name in two resource groups: lookups by name alone would mix up the children
        It 'Keeps children separate for workspaces with the same name in different resource groups' {
            $script:Workspaces = @((New-TestWorkspace 'dbx-a' 'rg-one'), (New-TestWorkspace 'dbx-a' 'rg-two'))
            $script:Peerings = @{
                'rg-one/dbx-a' = @(New-TestPeering 'peer-one' 'vnet-hub')
                'rg-two/dbx-a' = @(New-TestPeering 'peer-two' 'vnet-hub')
            }
            Invoke-Databricks -Level 3
            # Sort-Object is not stable in Windows PowerShell 5.1, so workspaces with the same name can appear in either order
            (Get-TableRow "$($script:Text.VNetPeerings) - dbx-a").($script:Text.Name) | Sort-Object | Should -Be @('peer-one', 'peer-two')
            (Get-TableRow "$($script:Text.AccessConnector) - dbx-a").($script:Text.ResourceGroup) | Sort-Object | Should -Be @('rg-one', 'rg-two')
        }

        It 'Omits child tables a workspace does not have' {
            $script:Peerings = @{}
            $script:Workspaces = @((New-TestWorkspace 'dbx-a'))
            $script:Workspaces[0].PrivateEndpointConnection = $null
            $script:Workspaces[0].AccessConnectorId = $null
            Invoke-Databricks -Level 3
            Get-TableRow "$($script:Text.VNetPeerings) - dbx-a" | Should -BeNullOrEmpty
            Get-TableRow "$($script:Text.PrivateEndpointConnections) - dbx-a" | Should -BeNullOrEmpty
            Get-TableRow "$($script:Text.AccessConnector) - dbx-a" | Should -BeNullOrEmpty
        }
    }

    Context 'Identities' {
        It 'Never reports creator or principal identities' {
            $script:Peerings = @{ 'rg-dbx/dbx-a' = @(New-TestPeering 'peer-a' 'vnet-hub') }
            Invoke-Databricks -Level 3 -ShowTags $true
            $Text = ($script:TableRows | ForEach-Object { $_.Row.PSObject.Properties.Value } | Out-String)
            $Text | Should -Not -Match ([regex]::Escape($script:SecretUpn))
            $Text | Should -Not -Match ([regex]::Escape($script:SecretOid))
        }

        It 'Keeps identities out of the warning when collection fails' {
            $script:ThrowOnWorkspace = $true
            Invoke-Databricks
            $script:Warnings.Count | Should -Be 1
            $script:Warnings[0] | Should -Match ([regex]::Escape($script:Text.ErrorMessage))
            $script:Warnings[0] | Should -Not -Match ([regex]::Escape($script:SecretUpn))
            $script:Warnings[0] | Should -Not -Match ([regex]::Escape($script:SecretOid))
        }
    }

    It 'Reports workspaces in <_>' -ForEach @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR') {
        $script:Peerings = @{ 'rg-dbx/dbx-a' = @(New-TestPeering 'peer-a' 'vnet-hub') }
        Invoke-Databricks -Level 3 -Culture $_ -ShowTags $true
        $script:Warnings | Should -BeNullOrEmpty
        $script:Text.Heading | Should -Not -BeNullOrEmpty
        (Get-TableRow "$($script:Text.TableHeading) - dbx-a").($script:Text.Sku) | Should -Be 'premium'
        (Get-TableRow "$($script:Text.VNetPeerings) - dbx-a").($script:Text.Name) | Should -Be 'peer-a'
    }
}
