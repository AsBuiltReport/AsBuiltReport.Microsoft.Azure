# Behaviour tests for Get-AbrAzContainerRegistry.
#
# Runs the real function with stubbed PScribo and Az commands, so no Azure connection is needed.
# The stubs follow the Az.ContainerRegistry IRegistry model (Learn reference): the registry has no
# ResourceGroupName (it is parsed from Id), tags are `Tag` rather than `Tags` and are not a dictionary
# (they have ToJsonString), the booleans are nullable, and policy settings are 'enabled'/'disabled' strings.
# These tests do not replace a run against a live tenant.
#
# Covered: summary and detail rows, IP rules, private endpoint connections and replications at InfoLevel 3
# (replications keyed by resource group and name, and read for Premium only), health check styling, tags,
# locks, that creator and identity principals are never reported, and every supported language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzContainerRegistry.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Get-AbrAzContainerRegistry.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'
    # Values that must never reach the report: creator and identity principals on the registry model
    $script:SecretUpn = 'alice.creator@contoso.example'
    $script:SecretOid = '99999999-aaaa-bbbb-cccc-999999999999'

    # Stands in for the AutoRest tag object, which is not an IDictionary and serialises with ToJsonString
    function New-TestTagObject {
        param ([hashtable] $Tags)
        $Object = [PSCustomObject]@{ Tags = $Tags }
        $Object | Add-Member -MemberType ScriptMethod -Name ToJsonString -Value { $this.Tags | ConvertTo-Json -Compress }
        $Object
    }

    function New-TestRegistry {
        param (
            [string] $Name,
            [string] $ResourceGroup = 'rg-acr',
            [string] $SkuName = 'Premium',
            [string] $ProvisioningState = 'Succeeded',
            [string] $PublicNetworkAccess = 'Disabled',
            [object] $AdminUserEnabled = $false,
            [object] $AnonymousPullEnabled = $false,
            $Tag = $null
        )
        [PSCustomObject]@{
            Name                                  = $Name
            Id                                    = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.ContainerRegistry/registries/$Name"
            Location                              = 'westeurope'
            SkuName                               = $SkuName
            LoginServer                           = "$Name.azurecr.io".ToLower()
            CreationDate                          = [datetime]'2024-03-05T10:20:30Z'
            ProvisioningState                     = $ProvisioningState
            PublicNetworkAccess                   = $PublicNetworkAccess
            AdminUserEnabled                      = $AdminUserEnabled
            AnonymousPullEnabled                  = $AnonymousPullEnabled
            NetworkRuleSetDefaultAction           = 'Deny'
            NetworkRuleBypassOption               = 'AzureServices'
            NetworkRuleSetIPRule                  = @([PSCustomObject]@{ IPAddressOrRange = '203.0.113.0/24'; Action = 'Allow' })
            PrivateEndpointConnection             = @([PSCustomObject]@{ Name = "pec-$Name"; PrivateEndpointId = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.Network/privateEndpoints/pe-$Name"; PrivateLinkServiceConnectionStateStatus = 'Approved'; ProvisioningState = 'Succeeded' })
            ZoneRedundancy                        = 'Enabled'
            DataEndpointEnabled                   = $true
            KeyVaultPropertyKeyIdentifier         = $null
            IdentityType                          = 'SystemAssigned'
            RetentionPolicyStatus                 = 'enabled'
            RetentionPolicyDay                    = 7
            SoftDeletePolicyStatus                = 'disabled'
            SoftDeletePolicyRetentionDay          = 0
            QuarantinePolicyStatus                = 'disabled'
            TrustPolicyStatus                     = 'disabled'
            ExportPolicyStatus                    = 'enabled'
            AzureAdAuthenticationAsArmPolicyStatus = 'enabled'
            Tag                                   = $Tag
            # Identity fields that exist on the real model and must not be reported
            IdentityPrincipalId                   = $script:SecretOid
            IdentityTenantId                      = $script:SecretOid
            KeyVaultPropertyIdentity              = $script:SecretOid
            SystemDataCreatedBy                   = $script:SecretUpn
            SystemDataLastModifiedBy              = $script:SecretUpn
        }
    }
    function New-TestReplication {
        param ([string] $Name, [string] $Location = 'northeurope')
        [PSCustomObject]@{ Name = $Name; Location = $Location; ZoneRedundancy = 'Disabled'; RegionEndpointEnabled = $true; ProvisioningState = 'Succeeded'; SystemDataCreatedBy = $script:SecretUpn }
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

    # Az stubs. Replications belong to a resource group and registry, so lookups need both.
    function Get-AzContainerRegistry {
        [CmdletBinding()] param ()
        if ($script:ThrowOnRegistry) { throw "Authorization failed for $script:SecretUpn ($script:SecretOid)" }
        $script:Registries
    }
    function Get-AzContainerRegistryReplication {
        [CmdletBinding()] param ($RegistryName, $ResourceGroupName)
        $script:ReplicationCalls += "$ResourceGroupName/$RegistryName"
        $script:Replications["$ResourceGroupName/$RegistryName"]
    }
    function Get-AzResourceLock { [CmdletBinding()] param () $script:Locks }

    function Invoke-ContainerRegistry {
        param ([int] $Level = 2, [string] $Culture = 'en-US', [bool] $ShowTags = $false)
        $script:TableRows = @()
        $script:Warnings = @()
        $script:Styled = @()
        $script:ReplicationCalls = @()
        $InfoLevel = [PSCustomObject]@{ ContainerRegistry = $Level }
        $Healthcheck = [PSCustomObject]@{ ContainerRegistry = [PSCustomObject]@{ ProvisioningState = $true; PublicNetworkAccess = $true; AdminUser = $true; AnonymousPull = $true } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $false; ShowTags = $ShowTags }
        $AzLocationLookup = @{ westeurope = 'West Europe'; northeurope = 'North Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Acr' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Acr' }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzContainerRegistry
        Get-AbrAzContainerRegistry
    }

    function Get-TableRow {
        param ([string] $Table)
        ($script:TableRows | Where-Object { $_.Table -eq $Table }).Row
    }
}

Describe 'Get-AbrAzContainerRegistry' {
    BeforeEach {
        $script:ThrowOnRegistry = $false
        $script:Locks = @()
        $script:Registries = @((New-TestRegistry 'acr-b'), (New-TestRegistry 'acr-a'))
        $script:Replications = @{}
    }

    It 'Reports nothing when there are no registries' {
        $script:Registries = @()
        Invoke-ContainerRegistry
        $script:TableRows | Should -BeNullOrEmpty
        $script:Warnings | Should -BeNullOrEmpty
    }

    It 'Reports nothing at InfoLevel 0' {
        Invoke-ContainerRegistry -Level 0
        $script:TableRows | Should -BeNullOrEmpty
    }

    It 'Shows one summary table, in name order, at InfoLevel 1' {
        Invoke-ContainerRegistry -Level 1
        @($script:TableRows).Count | Should -Be 2
        $script:TableRows[0].Table | Should -Be "$($script:Text.TableHeading) - Sub-Acr"
        $script:TableRows[0].Row.($script:Text.Name) | Should -Be 'acr-a'
        $script:TableRows[1].Row.($script:Text.Name) | Should -Be 'acr-b'
    }

    It 'Parses the resource group and subscription from the resource ID' {
        $script:Registries = @(New-TestRegistry 'acr-a' 'rg-other')
        Invoke-ContainerRegistry
        $Row = Get-TableRow "$($script:Text.TableHeading) - acr-a"
        $Row.($script:Text.ResourceGroup) | Should -Be 'rg-other'
        $Row.($script:Text.Subscription) | Should -Be 'Sub-Acr'
        $Row.($script:Text.Location) | Should -Be 'West Europe'
    }

    It 'Reports the detail settings at InfoLevel 2' {
        Invoke-ContainerRegistry
        $Row = Get-TableRow "$($script:Text.TableHeading) - acr-a"
        $Row.($script:Text.Sku) | Should -Be 'Premium'
        $Row.($script:Text.LoginServer) | Should -Be 'acr-a.azurecr.io'
        $Row.($script:Text.CreationDate) | Should -Be '2024-03-05 10:20 UTC'
        $Row.($script:Text.AdminUser) | Should -Be $script:Text.Disabled
        $Row.($script:Text.NetworkDefaultAction) | Should -Be 'Deny'
        $Row.($script:Text.IpRules) | Should -Be 1
        $Row.($script:Text.PrivateEndpointConnections) | Should -Be 1
        $Row.($script:Text.DataEndpoint) | Should -Be $script:Text.Enabled
        $Row.($script:Text.CustomerManagedKey) | Should -Be $script:Text.No
        $Row.($script:Text.IdentityType) | Should -Be 'SystemAssigned'
        $Row.($script:Text.RetentionPolicy) | Should -Be "enabled (7 $($script:Text.Days))"
        $Row.($script:Text.SoftDeletePolicy) | Should -Be 'disabled'
    }

    It 'Reports a customer-managed key when a key identifier is set' {
        $Registry = New-TestRegistry 'acr-a'
        $Registry.KeyVaultPropertyKeyIdentifier = 'https://kv-example.vault.azure.net/keys/acr-key'
        $script:Registries = @($Registry)
        Invoke-ContainerRegistry
        (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.CustomerManagedKey) | Should -Be $script:Text.Yes
    }

    It 'Reports null optional settings as not configured or none rather than failing' {
        $Registry = New-TestRegistry 'acr-a' -AdminUserEnabled $null -AnonymousPullEnabled $null
        $Registry.SkuName = $null
        $Registry.CreationDate = $null
        $Registry.DataEndpointEnabled = $null
        $Registry.NetworkRuleSetIPRule = $null
        $Registry.PrivateEndpointConnection = $null
        $Registry.IdentityType = $null
        $Registry.RetentionPolicyStatus = $null
        $Registry.QuarantinePolicyStatus = $null
        $script:Registries = @($Registry)
        Invoke-ContainerRegistry
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.TableHeading) - acr-a"
        $Row.($script:Text.AdminUser) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.AnonymousPull) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.DataEndpoint) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.Sku) | Should -Be $script:Text.None
        $Row.($script:Text.CreationDate) | Should -Be $script:Text.None
        $Row.($script:Text.IdentityType) | Should -Be $script:Text.None
        $Row.($script:Text.RetentionPolicy) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.QuarantinePolicy) | Should -Be $script:Text.NotConfigured
        $Row.($script:Text.IpRules) | Should -Be 0
        $Row.($script:Text.PrivateEndpointConnections) | Should -Be 0
    }

    Context 'InfoLevel 3 child tables' {
        It 'Shows child tables only at InfoLevel 3' {
            Invoke-ContainerRegistry -Level 2
            $script:TableRows.Table | Should -Not -Contain "$($script:Text.IpRules) - acr-a"
            $script:ReplicationCalls | Should -BeNullOrEmpty
        }

        It 'Reports IP rules and private endpoint connections' {
            Invoke-ContainerRegistry -Level 3
            $Rule = Get-TableRow "$($script:Text.IpRules) - acr-a"
            $Rule.($script:Text.IpAddressOrRange) | Should -Be '203.0.113.0/24'
            $Rule.($script:Text.Action) | Should -Be 'Allow'
            $Connection = Get-TableRow "$($script:Text.PrivateEndpointConnections) - acr-a"
            $Connection.($script:Text.PrivateEndpoint) | Should -Be 'pe-acr-a'
            $Connection.($script:Text.ConnectionStatus) | Should -Be 'Approved'
        }

        It 'Reports replications for a Premium registry' {
            $script:Replications['rg-acr/acr-a'] = @((New-TestReplication 'northeurope'))
            Invoke-ContainerRegistry -Level 3
            $Replication = Get-TableRow "$($script:Text.Replications) - acr-a"
            $Replication.($script:Text.Name) | Should -Be 'northeurope'
            $Replication.($script:Text.Location) | Should -Be 'North Europe'
            $Replication.($script:Text.RegionEndpoint) | Should -Be $script:Text.Enabled
        }

        It 'Does not ask for replications of a registry that is not Premium' {
            $script:Registries = @((New-TestRegistry 'acr-a' -SkuName 'Standard'))
            Invoke-ContainerRegistry -Level 3
            $script:ReplicationCalls | Should -BeNullOrEmpty
        }

        # Names are only unique within a resource group, so replications are looked up by both
        It 'Keeps replications with their own registry when two registries share a name' {
            $script:Registries = @((New-TestRegistry 'acr-shared' 'rg-one'), (New-TestRegistry 'acr-shared' 'rg-two'))
            $script:Replications['rg-one/acr-shared'] = @((New-TestReplication 'one-replica'))
            $script:Replications['rg-two/acr-shared'] = @((New-TestReplication 'two-replica'))
            Invoke-ContainerRegistry -Level 3
            $script:ReplicationCalls | Should -Contain 'rg-one/acr-shared'
            $script:ReplicationCalls | Should -Contain 'rg-two/acr-shared'
            $Tables = @($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.Replications) - acr-shared" })
            $Tables.Count | Should -Be 2
            $Tables.Row.($script:Text.Name) | Should -Contain 'one-replica'
            $Tables.Row.($script:Text.Name) | Should -Contain 'two-replica'
        }

        It 'Skips the replications table when there are none' {
            Invoke-ContainerRegistry -Level 3
            $script:TableRows.Table | Should -Not -Contain "$($script:Text.Replications) - acr-a"
        }
    }

    Context 'Health checks' {
        It 'Marks a registry that is not provisioned as critical' {
            $script:Registries = @((New-TestRegistry 'acr-a' -ProvisioningState 'Failed'), (New-TestRegistry 'acr-b'))
            Invoke-ContainerRegistry
            $Styled = @($script:Styled | Where-Object { $_.Property -eq $script:Text.ProvisioningState })
            $Styled.Count | Should -Be 1
            $Styled[0].Style | Should -Be 'Critical'
            $Styled[0].Row.($script:Text.Name) | Should -Be 'acr-a'
        }

        It 'Warns about public network access, an admin user and anonymous pull, only on the registries that have them' {
            $script:Registries = @(
                (New-TestRegistry 'acr-a' -PublicNetworkAccess 'Enabled' -AdminUserEnabled $true -AnonymousPullEnabled $true),
                (New-TestRegistry 'acr-b')
            )
            Invoke-ContainerRegistry
            foreach ($Property in $script:Text.PublicNetworkAccess, $script:Text.AdminUser, $script:Text.AnonymousPull) {
                $Styled = @($script:Styled | Where-Object { $_.Property -eq $Property })
                $Styled.Count | Should -Be 1
                $Styled[0].Style | Should -Be 'Warning'
                $Styled[0].Row.($script:Text.Name) | Should -Be 'acr-a'
            }
        }

        It 'Does not warn about a registry that is not configured' {
            $script:Registries = @((New-TestRegistry 'acr-a' -AdminUserEnabled $null -AnonymousPullEnabled $null))
            Invoke-ContainerRegistry
            $script:Styled | Should -BeNullOrEmpty
        }
    }

    Context 'Tags and locks' {
        It 'Reports tags only when ShowTags is on' {
            $script:Registries = @(New-TestRegistry 'acr-a' -Tag (New-TestTagObject @{ env = 'prod'; app = 'web' }))
            Invoke-ContainerRegistry
            (Get-TableRow "$($script:Text.TableHeading) - acr-a").PSObject.Properties.Name | Should -Not -Contain $script:Text.Tags
            Invoke-ContainerRegistry -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.Tags) | Should -Be "app:`tweb$([Environment]::NewLine)env:`tprod"
        }

        It 'Reads tags from a dictionary too' {
            $script:Registries = @(New-TestRegistry 'acr-a' -Tag @{ env = 'prod' })
            Invoke-ContainerRegistry -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.Tags) | Should -Be "env:`tprod"
        }

        It 'Shows none for a registry with no tags' {
            Invoke-ContainerRegistry -ShowTags $true
            (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.Tags) | Should -Be $script:Text.None
        }

        It 'Reports a lock on the registry' {
            $LockPath = "$($script:Registries[1].Id)/providers/Microsoft.Authorization/locks/no-delete"
            $script:Locks = @([PSCustomObject]@{ ResourceId = $LockPath; LockId = $LockPath; Name = 'no-delete'; Properties = [PSCustomObject]@{ Level = 'CanNotDelete' } })
            Invoke-ContainerRegistry
            (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.Locks) | Should -Be 'no-delete (CanNotDelete)'
            (Get-TableRow "$($script:Text.TableHeading) - acr-b").($script:Text.Locks) | Should -Be $script:Text.None
        }
    }

    Context 'Identities and errors' {
        # Principals on the model must never be written to the report, whatever the level
        It 'Never reports creator or identity principals' {
            $script:Replications['rg-acr/acr-a'] = @((New-TestReplication 'northeurope'))
            Invoke-ContainerRegistry -Level 3 -ShowTags $true
            $Output = ($script:TableRows | ForEach-Object { $_.Row | ConvertTo-Json -Depth 5 }) -join "`n"
            $Output | Should -Not -Match ([regex]::Escape($script:SecretUpn))
            $Output | Should -Not -Match $script:SecretOid
        }

        It 'Warns with the exception type only, so a message quoting a principal never reaches the report' {
            $script:ThrowOnRegistry = $true
            Invoke-ContainerRegistry
            # Get-AzContainerRegistry is called with -ErrorAction SilentlyContinue, so a terminating throw is what reaches the catch
            @($script:Warnings).Count | Should -BeLessOrEqual 1
            ($script:Warnings -join "`n") | Should -Not -Match ([regex]::Escape($script:SecretUpn))
            ($script:Warnings -join "`n") | Should -Not -Match $script:SecretOid
        }
    }
}

Describe 'Get-AbrAzContainerRegistry in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeEach {
        $script:ThrowOnRegistry = $false
        $script:Locks = @()
        $script:Registries = @(New-TestRegistry 'acr-a')
        $script:Replications = @{ 'rg-acr/acr-a' = @((New-TestReplication 'northeurope')) }
    }

    # Column names are translated, so a hardcoded name would give an empty heading in some languages
    It 'Reports every table and child table at InfoLevel 3' {
        Invoke-ContainerRegistry -Level 3 -Culture $Culture -ShowTags $true
        $script:Warnings | Should -BeNullOrEmpty
        (Get-TableRow "$($script:Text.TableHeading) - acr-a").($script:Text.Name) | Should -Be 'acr-a'
        $script:TableRows.Table | Should -Contain "$($script:Text.IpRules) - acr-a"
        $script:TableRows.Table | Should -Contain "$($script:Text.PrivateEndpointConnections) - acr-a"
        $script:TableRows.Table | Should -Contain "$($script:Text.Replications) - acr-a"
    }

    It 'Styles the health check columns in the same language' {
        $script:Registries = @(New-TestRegistry 'acr-a' -ProvisioningState 'Failed' -AdminUserEnabled $true)
        Invoke-ContainerRegistry -Level 1 -Culture $Culture
        $script:Styled.Property | Should -Contain $script:Text.ProvisioningState
        $script:Styled.Property | Should -Contain $script:Text.AdminUser
    }
}
