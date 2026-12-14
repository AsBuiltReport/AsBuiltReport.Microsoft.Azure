# Behaviour tests for Options.ShowIdentities in the sections that can report identities:
# AutomationAccount, DesktopVirtualization, NetAppFiles and UserAssignedManagedIdentity.
#
# Each section runs with its key off, on and missing, and with no ShowIdentities block, in every supported language. Everything that could reach a report or log is captured: section headings, paragraphs,
# table names and rows, and messages and warnings. With the key false or missing, none of the stub
# identities may appear. With it true, they must appear, which shows the stubs reach the identity fields.
#
# Stubbed: PScribo (Section, Paragraph, BlankLine, Table, Set-Style, Write-PScriboMessage) and the Az commands
# each section calls. The stubs follow the Az models: Az.Automation CredentialInfo (UserName), Az.DesktopVirtualization
# SessionHost (AssignedUser) and UserSession (ActiveDirectoryUserName, UserPrincipalName), Az.NetAppFiles
# PSNetAppFilesActiveDirectory (Username), and Az.ManagedServiceIdentity Identity (ClientId, PrincipalId).
# These tests do not replace a run against a live tenant.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\ShowIdentities.Tests.ps1

BeforeDiscovery {
    $Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
    # The levels at which each section shows its identity fields
    $Sections = @(
        @{ Section = 'AutomationAccount'; Levels = @(2) }
        @{ Section = 'DesktopVirtualization'; Levels = @(3, 4) }
        @{ Section = 'NetAppFiles'; Levels = @(2) }
        @{ Section = 'UserAssignedManagedIdentity'; Levels = @(1, 2) }
    )
    # A configuration file from before ShowIdentities, or one without a section's key, keeps identities hidden.
    # Value is the section's key; no Value means no key.
    $HiddenSettings = @(
        @{ Setting = 'the section key missing'; ShowIdentities = @{ } }
        @{ Setting = 'no ShowIdentities block'; ShowIdentities = $null }
    )

    $script:LanguageCases = foreach ($S in $Sections) { foreach ($Level in $S.Levels) { foreach ($Culture in $Cultures) {
                @{ Section = $S.Section; Level = $Level; Culture = $Culture }
            } } }
    $script:SettingCases = foreach ($S in $Sections) { foreach ($Level in $S.Levels) { foreach ($H in $HiddenSettings) {
                @{ Section = $S.Section; Level = $Level; Setting = $H.Setting; ShowIdentities = $H.ShowIdentities }
            } } }
    $script:SectionCases = foreach ($S in $Sections) { @{ Section = $S.Section; Level = $S.Levels[-1] } }
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    foreach ($File in 'Get-AbrAzAutomationAccount', 'Get-AbrAzDesktopVirtualization', 'Get-AbrAzNetAppFiles', 'Get-AbrAzUserAssignedManagedIdentity') {
        . (Join-Path -Path $ReportPath -ChildPath "$File.ps1")
    }

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'

    # The identities in the stub data. Each is distinctive, so a match can only come from an identity field.
    $script:Identities = @{
        AutomationAccount           = @('svc-runbook@contoso.com')
        DesktopVirtualization       = @('alice.assigned@contoso.com', 'CONTOSO\bob.session', 'bob.session@contoso.com')
        NetAppFiles                 = @('anf-join-account')
        UserAssignedManagedIdentity = @('aaaaaaaa-0000-0000-0000-00000000c11e', 'bbbbbbbb-0000-0000-0000-0000000000b1')
    }

    # PScribo stubs. Every piece of text is recorded, so the tests can search all of it.
    function Section {
        param (
            [string] $Style,
            [switch] $ExcludeFromTOC,
            [Parameter(Position = 0)][ValidateNotNullOrEmpty()][string] $Name,
            [Parameter(Position = 1)][scriptblock] $ScriptBlock
        )
        $script:Output += "Section: $Name"
        & $ScriptBlock
    }
    function Paragraph {
        param ([Parameter(Position = 0)][string] $Text, [switch] $Bold)
        $script:Output += "Paragraph: $Text"
    }
    function BlankLine { }
    function Table {
        param (
            [Parameter(ValueFromPipeline)] $InputObject,
            [string] $Name, [switch] $List, [int[]] $ColumnWidths, [string[]] $Columns, [string] $Caption
        )
        begin { $script:Output += "Table: $Name $Caption $($Columns -join ', ')" }
        process {
            $script:Output += ($InputObject.PSObject.Properties | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join '; '
            $script:Rows += [PSCustomObject]@{ Table = $Name; Columns = $Columns; ColumnWidths = $ColumnWidths; Row = $InputObject }
        }
    }
    function Set-Style { param ([Parameter(ValueFromPipeline)] $InputObject, [string] $Style, [string] $Property) }
    function Write-PScriboMessage {
        param ([switch] $IsWarning, [Parameter(Position = 0)][string] $Message)
        $script:Output += "Message: $Message"
        if ($IsWarning) { $script:Warnings += $Message }
    }

    # Az stubs. $script:ThrowMessage makes the first call of each section fail, to test the warning.
    function Get-AzAutomationAccount { [CmdletBinding()] param () if ($script:ThrowMessage) { throw $script:ThrowMessage } $script:AutomationAccounts }
    function Get-AzResource { [CmdletBinding()] param ([string] $ResourceType, [switch] $ExpandProperties) $script:AutomationResources }
    function Get-AzAutomationRunbook { [CmdletBinding()] param ($AutomationAccountName, $ResourceGroupName) }
    function Get-AzAutomationVariable { [CmdletBinding()] param ($AutomationAccountName, $ResourceGroupName) }
    function Get-AzAutomationSchedule { [CmdletBinding()] param ($AutomationAccountName, $ResourceGroupName) }
    function Get-AzAutomationCredential { [CmdletBinding()] param ($AutomationAccountName, $ResourceGroupName) $script:Credentials }

    function Get-AzWvdHostPool { [CmdletBinding()] param ($SubscriptionId) if ($script:ThrowMessage) { throw $script:ThrowMessage } $script:HostPools }
    function Get-AzWvdSessionHost { [CmdletBinding()] param ($ResourceGroupName, $HostPoolName) $script:SessionHosts }
    function Get-AzWvdUserSession { [CmdletBinding()] param ($ResourceGroupName, $HostPoolName) $script:UserSessions }
    function Get-AzWvdApplicationGroup { [CmdletBinding()] param ($SubscriptionId) }
    function Get-AzWvdApplication { [CmdletBinding()] param ($ResourceGroupName, $GroupName) }
    function Get-AzWvdWorkspace { [CmdletBinding()] param ($SubscriptionId) }
    function Get-AzWvdScalingPlan { [CmdletBinding()] param ($SubscriptionId) }

    function Get-AzNetAppFilesAccount { [CmdletBinding()] param () if ($script:ThrowMessage) { throw $script:ThrowMessage } $script:NetAppAccounts }
    function Get-AzNetAppFilesPool { [CmdletBinding()] param ($ResourceGroupName, $AccountName) }
    function Get-AzNetAppFilesSnapshotPolicy { [CmdletBinding()] param ($ResourceGroupName, $AccountName) }
    function Get-AzNetAppFilesBackupPolicy { [CmdletBinding()] param ($ResourceGroupName, $AccountName) }

    function Get-AzUserAssignedIdentity { [CmdletBinding()] param () if ($script:ThrowMessage) { throw $script:ThrowMessage } $script:ManagedIdentities }

    function Set-TestData {
        $Rg = "/subscriptions/$script:SubscriptionId/resourceGroups/rg-test"
        $script:AutomationAccounts = @([PSCustomObject]@{
                AutomationAccountName = 'aa-ops'; ResourceGroupName = 'rg-test'; Location = 'westeurope'
                SubscriptionId = $script:SubscriptionId; Tags = $null
            })
        $script:AutomationResources = @([PSCustomObject]@{ Name = 'aa-ops'; ResourceGroupName = 'rg-test'; Properties = [PSCustomObject]@{ state = 'Ok' } })
        $script:Credentials = @([PSCustomObject]@{ Name = 'cred-deploy'; UserName = 'svc-runbook@contoso.com' })

        $script:HostPools = @([PSCustomObject]@{
                Name = 'hp-personal'; Id = "$Rg/providers/Microsoft.DesktopVirtualization/hostPools/hp-personal"; Location = 'westeurope'
                FriendlyName = $null; HostPoolType = 'Personal'; LoadBalancerType = 'Persistent'; MaxSessionLimit = 1
                StartVMOnConnect = $true; ValidationEnvironment = $false; Tag = $null; CustomRdpProperty = $null
                AgentUpdateType = $null; RegistrationInfoExpirationTime = $null
            })
        $ShBase = @{ Status = 'Available'; Session = 1; AllowNewSession = $true; OSVersion = '10.0'; AgentVersion = '1.0'
            LastHeartBeat = [datetime]'2026-12-01'; UpdateState = 'Succeeded'; UpdateErrorMessage = $null
            ResourceId = "$Rg/providers/Microsoft.Compute/virtualMachines/sh1"; HealthCheckResult = $null }
        $script:SessionHosts = @(
            [PSCustomObject]($ShBase + @{ Name = 'hp-personal/sh1.contoso.local'; AssignedUser = 'alice.assigned@contoso.com' })
            [PSCustomObject]($ShBase + @{ Name = 'hp-personal/sh2.contoso.local'; AssignedUser = $null })
        )
        $script:UserSessions = @([PSCustomObject]@{
                Name = 'hp-personal/sh1.contoso.local/1'; ActiveDirectoryUserName = 'CONTOSO\bob.session'
                UserPrincipalName = 'bob.session@contoso.com'; SessionState = 'Active'; ApplicationType = 'Desktop'; CreateTime = [datetime]'2026-12-01'
            })

        $script:NetAppAccounts = @([PSCustomObject]@{
                Name = 'anf-account'; Id = "$Rg/providers/Microsoft.NetApp/netAppAccounts/anf-account"; ResourceGroupName = 'rg-test'
                Location = 'westeurope'; ProvisioningState = 'Succeeded'; Encryption = $null; Tags = $null
                ActiveDirectories = @([PSCustomObject]@{
                        Domain = 'contoso.local'; Username = 'anf-join-account'; Site = 'Default'; OrganizationalUnit = 'OU=ANF'
                        SmbServerName = 'anfsmb'; Dns = '10.0.0.4'; AesEncryption = $true; LdapSigning = $true
                        EncryptDCConnections = $false; AllowLocalNfsUsersWithLdap = $false; Status = 'InUse'
                    })
            })

        $script:ManagedIdentities = @([PSCustomObject]@{
                Name = 'id-app'; ResourceGroupName = 'rg-test'; Location = 'westeurope'
                Id = "$Rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/id-app"
                ClientId = 'aaaaaaaa-0000-0000-0000-00000000c11e'; PrincipalId = 'bbbbbbbb-0000-0000-0000-0000000000b1'
                TenantId = '22222222-2222-2222-2222-222222222222'; Tags = $null
            })
    }

    # Runs one section. $ShowIdentities is $null for no ShowIdentities block, or a hashtable whose Value key
    # (when present) is set as the section's key.
    function Invoke-Section {
        param ([string] $Section, [int] $Level, [string] $Culture = 'en-US', $ShowIdentities, [string] $ThrowMessage)
        Set-TestData
        $script:Output = @()
        $script:Rows = @()
        $script:Warnings = @()
        $script:ThrowMessage = $ThrowMessage
        $InfoLevel = [PSCustomObject]@{ $Section = $Level }
        $Healthcheck = [PSCustomObject]@{ }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $true; ShowTags = $false }
        if ($null -ne $ShowIdentities) {
            $Block = [PSCustomObject]@{ }
            if ($ShowIdentities.ContainsKey('Value')) { $Block | Add-Member -NotePropertyName $Section -NotePropertyValue $ShowIdentities.Value }
            $Options | Add-Member -NotePropertyName ShowIdentities -NotePropertyValue $Block
        }
        $AzLocationLookup = @{ westeurope = 'West Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Test' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Test'; Id = $script:SubscriptionId }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        & "Get-AbrAz$Section"
    }

    function Get-FoundIdentity {
        param ([string] $Section)
        $Text = $script:Output -join "`n"
        @($script:Identities[$Section] | Where-Object { $Text.Contains($_) })
    }
}

Describe 'Identities are hidden when the key is false' {
    It '<Section> at InfoLevel <Level> in <Culture>' -ForEach $script:LanguageCases {
        Invoke-Section -Section $Section -Level $Level -Culture $Culture -ShowIdentities @{ Value = $false }
        Get-FoundIdentity -Section $Section | Should -BeNullOrEmpty
        $script:Rows | Should -Not -BeNullOrEmpty -Because 'the section should still report its resources'
    }
}

Describe 'Identities are hidden when the key is missing' {
    It '<Section> at InfoLevel <Level> with <Setting>' -ForEach $script:SettingCases {
        Invoke-Section -Section $Section -Level $Level -ShowIdentities $ShowIdentities
        Get-FoundIdentity -Section $Section | Should -BeNullOrEmpty
    }
}

# Shows the stubs reach the identity fields, so the tests above can fail
Describe 'Identities are shown when the key is true' {
    It '<Section> at InfoLevel <Level> in <Culture>' -ForEach $script:LanguageCases {
        Invoke-Section -Section $Section -Level $Level -Culture $Culture -ShowIdentities @{ Value = $true }
        @(Get-FoundIdentity -Section $Section).Count | Should -BeGreaterThan 0
    }
}

Describe 'Tables stay consistent when identity columns are dropped' {
    It '<Section> with the key <Show>' -ForEach ($script:SectionCases | ForEach-Object { @{ Section = $_.Section; Level = $_.Level; Show = $true }; @{ Section = $_.Section; Level = $_.Level; Show = $false } }) {
        Invoke-Section -Section $Section -Level $Level -ShowIdentities @{ Value = $Show }
        foreach ($Call in $script:Rows) {
            $Properties = @($Call.Row.PSObject.Properties.Name)
            # A column missing from the row would be an empty column in the report
            foreach ($Column in $Call.Columns) { $Properties | Should -Contain $Column -Because "table '$($Call.Table)' lists it" }
            if ($Call.Columns -and $Call.ColumnWidths) {
                $Call.ColumnWidths.Count | Should -Be $Call.Columns.Count -Because "table '$($Call.Table)' needs a width per column"
            }
            if ($Call.ColumnWidths) {
                ($Call.ColumnWidths | Measure-Object -Sum).Sum | Should -Be 100 -Because "table '$($Call.Table)' widths should add up to 100"
            }
        }
    }
}

# Exception messages can quote the identity that caused them
Describe 'Warnings' {
    It '<Section> reports only the exception type with identities hidden' -ForEach $script:SectionCases {
        $Identity = $script:Identities[$Section][0]
        Invoke-Section -Section $Section -Level $Level -ShowIdentities @{ Value = $false } -ThrowMessage "Access denied for $Identity"
        $script:Warnings | Should -HaveCount 1
        $script:Warnings[0] | Should -Not -BeLike "*$Identity*"
        $script:Warnings[0] | Should -BeLike '*RuntimeException*'
    }

    It '<Section> reports the exception message with identities shown' -ForEach $script:SectionCases {
        $Identity = $script:Identities[$Section][0]
        Invoke-Section -Section $Section -Level $Level -ShowIdentities @{ Value = $true } -ThrowMessage "Access denied for $Identity"
        $script:Warnings | Should -HaveCount 1
        $script:Warnings[0] | Should -BeLike "*Access denied for $Identity*"
    }
}

Describe 'What each section reports with identities hidden' {
    BeforeAll {
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture 'en-US' -FileName 'MicrosoftAzure.psd1' -BindingVariable Text
    }

    It 'Automation Account still lists credential names' {
        Invoke-Section -Section 'AutomationAccount' -Level 2 -ShowIdentities @{ Value = $false }
        $Credential = ($script:Rows | Where-Object { $_.Table -like "$($Text.GetAbrAzAutomationAccount.CredentialsHeading) -*" }).Row
        $Credential.($Text.GetAbrAzAutomationAccount.Name) | Should -Be 'cred-deploy'
        $Credential.PSObject.Properties.Name | Should -Not -Contain $Text.GetAbrAzAutomationAccount.UserName
    }

    It 'Desktop Virtualization shows whether a personal session host is assigned, at InfoLevel <_>' -ForEach @(3, 4) {
        Invoke-Section -Section 'DesktopVirtualization' -Level $_ -ShowIdentities @{ Value = $false }
        $Assigned = @($script:Rows.Row | Where-Object { $_.PSObject.Properties.Name -contains $Text.GetAbrAzDesktopVirtualization.AssignedUser } |
                ForEach-Object { $_.($Text.GetAbrAzDesktopVirtualization.AssignedUser) })
        $Assigned | Should -Be @($Text.GetAbrAzDesktopVirtualization.Assigned, $Text.GetAbrAzDesktopVirtualization.Unassigned)
    }

    It 'Desktop Virtualization still lists active sessions' {
        Invoke-Section -Section 'DesktopVirtualization' -Level 4 -ShowIdentities @{ Value = $false }
        $Session = ($script:Rows | Where-Object { $_.Table -like 'Active Sessions -*' }).Row
        $Session.($Text.GetAbrAzDesktopVirtualization.SessionHost) | Should -Be 'sh1'
        $Session.PSObject.Properties.Name | Should -Not -Contain $Text.GetAbrAzDesktopVirtualization.User
    }

    It 'NetApp Files still reports the Active Directory connection' {
        Invoke-Section -Section 'NetAppFiles' -Level 2 -ShowIdentities @{ Value = $false }
        $Ad = ($script:Rows | Where-Object { $_.Table -like 'Active Directory -*' }).Row
        $Ad.($Text.GetAbrAzNetAppFiles.Domain) | Should -Be 'contoso.local'
        $Ad.PSObject.Properties.Name | Should -Not -Contain $Text.GetAbrAzNetAppFiles.Username
    }

    # The tenant ID identifies the directory, not a user, group or service principal
    It 'User Assigned Managed Identity still shows the tenant ID' {
        Invoke-Section -Section 'UserAssignedManagedIdentity' -Level 2 -ShowIdentities @{ Value = $false }
        $script:Rows.Row.($Text.GetAbrAzUserAssignedManagedIdentity.TenantID) | Should -Be '22222222-2222-2222-2222-222222222222'
    }
}
