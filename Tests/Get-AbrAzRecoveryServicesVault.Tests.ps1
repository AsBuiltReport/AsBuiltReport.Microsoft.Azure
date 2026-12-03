# Behaviour tests for the backup policies and protected items in Get-AbrAzRecoveryServicesVault.
#
# Runs the real function with stubbed PScribo and Az commands, so no Azure connection is needed.
# The stubs follow the Az.RecoveryServices backup models (Learn class reference): policies hold a SchedulePolicy
# (ScheduleRunFrequency, ScheduleRunDays, ScheduleRunTimes) and a LongTermRetentionPolicy (an Is...Enabled flag
# and a Duration... count for each of the daily, weekly, monthly and yearly schedules), and items need a
# management type and a workload type, so they are read once for each type and stubbed by workload type.
# These tests do not replace a run against a live tenant.
#
# Covered: policies at InfoLevel 2, items only at InfoLevel 3, policies and items staying with their own vault,
# schedule and retention text, missing optional properties, item names, health check styling and every language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzRecoveryServicesVault.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Get-AbrAzRecoveryServicesVault.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:SubscriptionId = '11111111-1111-1111-1111-111111111111'

    function New-TestVault {
        param ([string] $Name, [string] $ResourceGroup = 'rg-rsv')
        [PSCustomObject]@{
            Name              = $Name
            Id                = "/subscriptions/$script:SubscriptionId/resourceGroups/$ResourceGroup/providers/Microsoft.RecoveryServices/vaults/$Name"
            ResourceGroupName = $ResourceGroup
            Location          = 'westeurope'
            Tags              = @{}
            Properties        = [PSCustomObject]@{
                ProvisioningState             = 'Succeeded'
                PublicNetworkAccess           = 'Disabled'
                PrivateEndpointStateForBackup = 'None'
                RedundancySettings            = [PSCustomObject]@{ StandardTierStorageRedundancy = 'GeoRedundant'; CrossRegionRestore = 'Enabled' }
                SoftDeleteSettings            = [PSCustomObject]@{ SoftDeleteState = 'Enabled'; SoftDeleteRetentionPeriodInDays = 14 }
                ImmutabilitySettings          = [PSCustomObject]@{ ImmutabilityState = 'Disabled' }
            }
        }
    }
    function New-TestPolicy {
        param (
            [string] $Name,
            [string] $WorkloadType = 'AzureVM',
            [string] $Frequency = 'Daily',
            [datetime[]] $Times = @([datetime]::new(2026, 1, 1, 2, 30, 0, [DateTimeKind]::Utc)),
            $Days = $null,
            [int] $DailyDays = 30,
            [int] $WeeklyWeeks = 0,
            [int] $MonthlyMonths = 0,
            [int] $YearlyYears = 0
        )
        [PSCustomObject]@{
            Name            = $Name
            WorkloadType    = $WorkloadType
            SchedulePolicy  = [PSCustomObject]@{ ScheduleRunFrequency = $Frequency; ScheduleRunTimes = $Times; ScheduleRunDays = $Days; ScheduleInterval = $null }
            RetentionPolicy = [PSCustomObject]@{
                IsDailyScheduleEnabled   = $DailyDays -gt 0
                DailySchedule            = [PSCustomObject]@{ DurationCountInDays = $DailyDays }
                IsWeeklyScheduleEnabled  = $WeeklyWeeks -gt 0
                WeeklySchedule           = [PSCustomObject]@{ DurationCountInWeeks = $WeeklyWeeks }
                IsMonthlyScheduleEnabled = $MonthlyMonths -gt 0
                MonthlySchedule          = [PSCustomObject]@{ DurationCountInMonths = $MonthlyMonths }
                IsYearlyScheduleEnabled  = $YearlyYears -gt 0
                YearlySchedule           = [PSCustomObject]@{ DurationCountInYears = $YearlyYears }
            }
        }
    }
    function New-TestItem {
        param (
            [string] $Name = 'iaasvmcontainerv2;rg-vm;vm-one',
            $FriendlyName = $null,
            [string] $WorkloadType = 'AzureVM',
            [string] $ProtectionState = 'Protected',
            [string] $LastBackupStatus = 'Completed',
            $LastBackupTime = ([datetime]::new(2026, 3, 4, 5, 6, 0, [DateTimeKind]::Utc)),
            [string] $Policy = 'DefaultPolicy'
        )
        [PSCustomObject]@{
            Name = $Name; FriendlyName = $FriendlyName; WorkloadType = $WorkloadType; ProtectionState = $ProtectionState
            LastBackupStatus = $LastBackupStatus; LastBackupTime = $LastBackupTime; ProtectionPolicyName = $Policy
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

    # Az stubs. Policies and items are looked up by vault ID, as the real cmdlets are given -VaultId.
    function Get-AzRecoveryServicesVault { [CmdletBinding()] param () $script:Vaults }
    function Get-AzResourceLock { [CmdletBinding()] param () $script:Locks }
    function Get-AzRecoveryServicesBackupProtectionPolicy {
        [CmdletBinding()] param ([string] $VaultId)
        $script:Policies[$VaultId]
    }
    function Get-AzRecoveryServicesBackupItem {
        [CmdletBinding()] param ([string] $BackupManagementType, [string] $WorkloadType, [string] $VaultId)
        $script:ItemCalls += "$VaultId|$BackupManagementType|$WorkloadType"
        $script:Items["$VaultId|$WorkloadType"]
    }

    function Invoke-Vault {
        param ([int] $Level = 2, [string] $Culture = 'en-US')
        $script:TableRows = @()
        $script:Warnings = @()
        $script:Styled = @()
        $script:ItemCalls = @()
        $InfoLevel = [PSCustomObject]@{ RecoveryServicesVault = $Level }
        $Healthcheck = [PSCustomObject]@{ RecoveryServicesVault = [PSCustomObject]@{ ProtectionState = $true; LastBackupStatus = $true } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $Options = [PSCustomObject]@{ ShowSectionInfo = $false }
        $AzLocationLookup = @{ westeurope = 'West Europe' }
        $AzSubscriptionLookup = @{ $script:SubscriptionId = 'Sub-Rsv' }
        $AzSubscription = [PSCustomObject]@{ Name = 'Sub-Rsv' }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzRecoveryServicesVault
        Get-AbrAzRecoveryServicesVault
    }

    function Get-TableRow {
        param ([string] $Table)
        ($script:TableRows | Where-Object { $_.Table -eq $Table }).Row
    }
}

Describe 'Get-AbrAzRecoveryServicesVault backup policies and items' {
    BeforeEach {
        $script:Locks = @()
        $script:Vaults = @((New-TestVault 'rsv-b'), (New-TestVault 'rsv-a'))
        $script:Policies = @{}
        $script:Items = @{}
        foreach ($Vault in $script:Vaults) {
            $script:Policies[$Vault.Id] = @((New-TestPolicy "pol-$($Vault.Name)"))
            $script:Items["$($Vault.Id)|AzureVM"] = @((New-TestItem -Policy "pol-$($Vault.Name)"))
        }
    }

    It 'Reads no policies or items at InfoLevel 1' {
        Invoke-Vault -Level 1
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.BackupPolicies) - rsv-a"
        @($script:ItemCalls).Count | Should -Be 0
    }

    It 'Shows policies but reads no items at InfoLevel 2' {
        Invoke-Vault -Level 2
        $script:TableRows.Table | Should -Contain "$($script:Text.BackupPolicies) - rsv-a"
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.ProtectedItems) - rsv-a"
        @($script:ItemCalls).Count | Should -Be 0
    }

    It 'Keeps policies with their own vault' {
        Invoke-Vault -Level 2
        (Get-TableRow "$($script:Text.BackupPolicies) - rsv-a").($script:Text.Name) | Should -Be 'pol-rsv-a'
        (Get-TableRow "$($script:Text.BackupPolicies) - rsv-b").($script:Text.Name) | Should -Be 'pol-rsv-b'
    }

    It 'Shows no policies table for a vault with no policies' {
        $script:Policies[$script:Vaults[1].Id] = $null
        Invoke-Vault -Level 2
        $script:TableRows.Table | Should -Not -Contain "$($script:Text.BackupPolicies) - rsv-a"
        $script:Warnings | Should -BeNullOrEmpty
    }

    It 'Describes the schedule and the retention of each schedule' {
        $script:Policies[$script:Vaults[1].Id] = @(New-TestPolicy 'pol-full' -Frequency 'Weekly' -Days @('Sunday', 'Monday') -Times @([datetime]::new(2026, 1, 1, 2, 30, 0, [DateTimeKind]::Utc), [datetime]::new(2026, 1, 1, 14, 0, 0, [DateTimeKind]::Utc)) -DailyDays 7 -WeeklyWeeks 4 -MonthlyMonths 12 -YearlyYears 3)
        Invoke-Vault -Level 2
        $Row = Get-TableRow "$($script:Text.BackupPolicies) - rsv-a"
        $Row.($script:Text.Schedule) | Should -Be 'Weekly (Sunday, Monday), 02:30, 14:00 UTC'
        $Row.($script:Text.Retention) | Should -Be (@(
                ($script:Text.RetentionDaily -f 7), ($script:Text.RetentionWeekly -f 4), ($script:Text.RetentionMonthly -f 12), ($script:Text.RetentionYearly -f 3)
            ) -join [Environment]::NewLine)
        $Row.($script:Text.WorkloadType) | Should -Be 'AzureVM'
    }

    It 'Leaves out retention schedules that are not enabled' {
        Invoke-Vault -Level 2
        (Get-TableRow "$($script:Text.BackupPolicies) - rsv-a").($script:Text.Retention) | Should -Be ($script:Text.RetentionDaily -f 30)
    }

    It 'Shows none for a policy with no schedule or retention rather than failing' {
        $Policy = New-TestPolicy 'pol-empty'
        $Policy.SchedulePolicy = $null
        $Policy.RetentionPolicy = $null
        $Policy.WorkloadType = $null
        $script:Policies[$script:Vaults[1].Id] = @($Policy)
        Invoke-Vault -Level 2
        $script:Warnings | Should -BeNullOrEmpty
        $Row = Get-TableRow "$($script:Text.BackupPolicies) - rsv-a"
        $Row.($script:Text.Schedule) | Should -Be $script:Text.None
        $Row.($script:Text.Retention) | Should -Be $script:Text.None
        $Row.($script:Text.WorkloadType) | Should -Be $script:Text.None
    }

    It 'Reads items for every workload type from the right vault at InfoLevel 3' {
        Invoke-Vault -Level 3
        foreach ($Vault in $script:Vaults) {
            foreach ($Pair in 'AzureVM|AzureVM', 'AzureStorage|AzureFiles', 'AzureWorkload|MSSQL', 'AzureWorkload|SAPHanaDatabase', 'MAB|FileFolder') {
                $script:ItemCalls | Should -Contain "$($Vault.Id)|$Pair"
            }
        }
        @($script:ItemCalls).Count | Should -Be 10
    }

    It 'Keeps items with their own vault' {
        $script:Items["$($script:Vaults[0].Id)|AzureVM"] = @(New-TestItem 'iaasvmcontainerv2;rg;vm-b')
        $script:Items["$($script:Vaults[1].Id)|AzureVM"] = @(New-TestItem 'iaasvmcontainerv2;rg;vm-a')
        Invoke-Vault -Level 3
        (Get-TableRow "$($script:Text.ProtectedItems) - rsv-a").($script:Text.Name) | Should -Be 'vm-a'
        (Get-TableRow "$($script:Text.ProtectedItems) - rsv-b").($script:Text.Name) | Should -Be 'vm-b'
    }

    It 'Combines the items of all workload types, in name order' {
        $Id = $script:Vaults[1].Id
        $script:Items["$Id|AzureFiles"] = @(New-TestItem 'AzureFileShare;1234' -FriendlyName 'share-one' -WorkloadType 'AzureFiles')
        $script:Items["$Id|MSSQL"] = @(New-TestItem 'SQLDataBase;mssqlserver;sqldb' -WorkloadType 'MSSQL')
        Invoke-Vault -Level 3
        $Rows = @(($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.ProtectedItems) - rsv-a" }).Row)
        $Rows.Count | Should -Be 3
        $Rows.($script:Text.Name) -join ',' | Should -Be 'share-one,sqldb,vm-one'
    }

    It 'Reports the state, last backup in UTC and policy of an item' {
        Invoke-Vault -Level 3
        $Row = Get-TableRow "$($script:Text.ProtectedItems) - rsv-a"
        $Row.($script:Text.ProtectionState) | Should -Be 'Protected'
        $Row.($script:Text.LastBackupStatus) | Should -Be 'Completed'
        $Row.($script:Text.LastBackupTime) | Should -Be '2026-03-04 05:06 UTC'
        $Row.($script:Text.Policy) | Should -Be 'pol-rsv-a'
    }

    It 'Shows none for an item that has never been backed up' {
        $Item = New-TestItem -LastBackupTime $null -LastBackupStatus ''
        $script:Items["$($script:Vaults[1].Id)|AzureVM"] = @($Item)
        Invoke-Vault -Level 3
        $Row = Get-TableRow "$($script:Text.ProtectedItems) - rsv-a"
        $Row.($script:Text.LastBackupTime) | Should -Be $script:Text.None
        $Row.($script:Text.LastBackupStatus) | Should -Be $script:Text.None
    }

    Context 'Health checks' {
        It 'Marks items with a protection error or failed last backup as critical' {
            $script:Items["$($script:Vaults[1].Id)|AzureVM"] = @(
                (New-TestItem 'c;rg;vm-ok')
                (New-TestItem 'c;rg;vm-error' -ProtectionState 'ProtectionError')
                (New-TestItem 'c;rg;vm-failed' -LastBackupStatus 'Failed')
            )
            Invoke-Vault -Level 3
            $State = @($script:Styled | Where-Object { $_.Property -eq $script:Text.ProtectionState })
            $State.Count | Should -Be 1
            $State[0].Style | Should -Be 'Critical'
            $State[0].Row.($script:Text.Name) | Should -Be 'vm-error'
            $Status = @($script:Styled | Where-Object { $_.Property -eq $script:Text.LastBackupStatus })
            $Status.Count | Should -Be 1
            $Status[0].Row.($script:Text.Name) | Should -Be 'vm-failed'
        }
    }

    Context 'Errors' {
        It 'Warns rather than failing when collection throws' {
            function Get-AzRecoveryServicesVault { [CmdletBinding()] param () throw 'boom' }
            Invoke-Vault -Level 3
            @($script:Warnings).Count | Should -Be 1
            function Get-AzRecoveryServicesVault { [CmdletBinding()] param () $script:Vaults }
        }
    }
}

Describe 'Get-AbrAzRecoveryServicesVault backup policies and items in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeEach {
        $script:Locks = @()
        $script:Vaults = @(New-TestVault 'rsv-a')
        $script:Policies = @{ $script:Vaults[0].Id = @(New-TestPolicy 'pol-a' -WeeklyWeeks 4 -MonthlyMonths 12 -YearlyYears 3) }
        $script:Items = @{ "$($script:Vaults[0].Id)|AzureVM" = @(New-TestItem -ProtectionState 'ProtectionError') }
    }

    # Column names are translated, so a hardcoded name would give an empty heading in some languages
    It 'Reports the policies and items tables at InfoLevel 3' {
        Invoke-Vault -Level 3 -Culture $Culture
        $script:Warnings | Should -BeNullOrEmpty
        $Policy = Get-TableRow "$($script:Text.BackupPolicies) - rsv-a"
        $Policy.($script:Text.Name) | Should -Be 'pol-a'
        $Policy.($script:Text.Retention) | Should -BeLike ('*' + ($script:Text.RetentionYearly -f 3))
        (Get-TableRow "$($script:Text.ProtectedItems) - rsv-a").($script:Text.Name) | Should -Be 'vm-one'
        $script:Styled.Property | Should -Contain $script:Text.ProtectionState
    }
}
