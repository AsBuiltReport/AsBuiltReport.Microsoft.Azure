# Behaviour tests for Get-AbrAzPolicyManagementGroupAssignment, which run the real function with no Azure connection.
#
# PScribo and Az commands are replaced with stubs, as the Az modules are not installed in CI. The Get-AzPolicyAssignment
# stub returns the assignments on a scope and everything it inherits from the scopes above it, as the real cmdlet does
# with -Scope, so the function must keep only the assignments made on the group itself. These tests do not replace a
# run against a live tenant.
#
# Covered: assignments reported once per management group and only those made directly on it, the groups recorded in
# $PolicyState (which Get-AbrAzPolicyAssignment uses to leave them out of each subscription), a group that cannot be
# read, the layout at each InfoLevel, and every supported language.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Get-AbrAzPolicyManagementGroupAssignment.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $ModulePath -ChildPath 'Language'
    . (Join-Path -Path $ModulePath -ChildPath 'Src/Private/Report/Get-AbrAzPolicyManagementGroupAssignment.ps1')
    . (Join-Path -Path $ModulePath -ChildPath 'Src/Private/Report/Resolve-AbrAzPolicyAssignmentRow.ps1')
    . (Join-Path -Path $ModulePath -ChildPath 'Src/Private/Report/Resolve-AbrAzPolicyScopeName.ps1')

    $script:DefinitionId = '/providers/Microsoft.Authorization/policyDefinitions/definition'
    $script:RootScope = '/providers/Microsoft.Management/managementGroups/mg-root'
    $script:ChildScope = '/providers/Microsoft.Management/managementGroups/mg-child'

    function New-TestAssignment {
        param ([string] $DisplayName, [string] $Scope)
        [PSCustomObject]@{
            DisplayName        = $DisplayName
            Description        = ''
            Location           = ''
            Scope              = $Scope
            NotScope           = @()
            PolicyDefinitionId = $script:DefinitionId
            EnforcementMode    = 'Default'
        }
    }
    function New-TestGroup {
        param ([string] $Name, [string] $DisplayName)
        [PSCustomObject]@{ Name = $Name; DisplayName = $DisplayName }
    }

    # PScribo stubs. Section rejects an empty name, as PScribo does.
    function Section {
        param (
            [string] $Style,
            [switch] $ExcludeFromTOC,
            [Parameter(Position = 0)][ValidateNotNullOrEmpty()][string] $Name,
            [Parameter(Position = 1)][scriptblock] $ScriptBlock
        )
        $script:Headings += $Name
        & $ScriptBlock
    }
    function Paragraph { param ([Parameter(Position = 0)][string] $Text) $script:Paragraphs += $Text }
    function BlankLine { }
    function Table {
        param (
            [Parameter(ValueFromPipeline)] $InputObject,
            [string] $Name, [switch] $List, [int[]] $ColumnWidths, [string[]] $Columns, [string[]] $Headers, [string] $Caption
        )
        process { $script:TableRows += [PSCustomObject]@{ Table = $Name; Row = $InputObject } }
    }
    function Write-PScriboMessage {
        param ([switch] $IsWarning, [Parameter(Position = 0)][string] $Message)
        if ($IsWarning) { $script:Warnings += $Message }
    }

    # Az stubs. A scope returns what is assigned on it and on the scopes above it, as Get-AzPolicyAssignment does.
    function Get-AzPolicyAssignment {
        [CmdletBinding()]
        param ([string] $Scope)
        if ($script:UnreadableScope -and $Scope -eq $script:UnreadableScope) { throw 'AuthorizationFailed: secret detail' }
        $script:Assignments | Where-Object { $_.Scope -eq $Scope -or ($Scope -eq $script:ChildScope -and $_.Scope -eq $script:RootScope) }
    }
    function Get-AzPolicyDefinition { [PSCustomObject]@{ Id = $script:DefinitionId } }
    function Get-AzPolicySetDefinition { }

    function Invoke-ManagementGroupAssignment {
        param ([int] $Level = 1, [string] $Culture = 'en-US', [object[]] $Group, $PolicyState = @{ ReportedManagementGroups = @{} })
        $script:Headings = @()
        $script:Paragraphs = @()
        $script:TableRows = @()
        $script:Warnings = @()
        $script:State = $PolicyState
        $InfoLevel = [PSCustomObject]@{ Policy = [PSCustomObject]@{ Assignments = $Level } }
        $Report = [PSCustomObject]@{ ShowTableCaptions = $true }
        $AzLocationLookup = @{ }
        $AzSubscriptionLookup = @{ }
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.GetAbrAzPolicyManagementGroupAssignment
        Get-AbrAzPolicyManagementGroupAssignment -ManagementGroup $Group
    }
}

Describe 'Get-AbrAzPolicyManagementGroupAssignment' {
    BeforeEach {
        $script:UnreadableScope = $null
        $script:Assignments = @(
            New-TestAssignment 'Root B' $script:RootScope
            New-TestAssignment 'Root A' $script:RootScope
            New-TestAssignment 'Child one' $script:ChildScope
        )
        $script:Groups = @((New-TestGroup 'mg-root' 'Root Group'), (New-TestGroup 'mg-child' 'Child Group'))
    }

    It 'Reports nothing at InfoLevel 0' {
        Invoke-ManagementGroupAssignment -Level 0 -Group $script:Groups
        $script:Headings | Should -BeNullOrEmpty
        $script:State.ReportedManagementGroups.Count | Should -Be 0
    }

    It 'Reports nothing when there are no management groups' {
        Invoke-ManagementGroupAssignment -Group @()
        $script:Headings | Should -BeNullOrEmpty
    }

    It 'Reports each group once, with only the assignments made directly on it' {
        Invoke-ManagementGroupAssignment -Group $script:Groups
        $Root = @(($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.TableHeadings) - Root Group" }).Row)
        $Root.($script:Text.Name) -join ',' | Should -Be 'Root A,Root B'
        $Child = @(($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.TableHeadings) - Child Group" }).Row)
        $Child.($script:Text.Name) -join ',' | Should -Be 'Child one'
    }

    It 'Records each reported group in the policy state, by display name' {
        Invoke-ManagementGroupAssignment -Group $script:Groups
        $script:State.ReportedManagementGroups[$script:RootScope.ToLower()] | Should -Be 'Root Group'
        $script:State.ReportedManagementGroups[$script:ChildScope.ToLower()] | Should -Be 'Child Group'
    }

    It 'Records a group with no assignments, but gives it no heading' {
        $script:Assignments = @(New-TestAssignment 'Root A' $script:RootScope)
        Invoke-ManagementGroupAssignment -Group $script:Groups
        $script:State.ReportedManagementGroups.ContainsKey($script:ChildScope.ToLower()) | Should -BeTrue
        $script:Headings | Should -Not -Contain 'Child Group'
    }

    # The subscription code only leaves out groups recorded here, so an unreadable group must not be recorded
    It 'Does not record a group that cannot be read, and warns without the error text' {
        $script:UnreadableScope = $script:ChildScope
        Invoke-ManagementGroupAssignment -Group $script:Groups
        $script:State.ReportedManagementGroups.ContainsKey($script:ChildScope.ToLower()) | Should -BeFalse
        $script:State.ReportedManagementGroups.ContainsKey($script:RootScope.ToLower()) | Should -BeTrue
        @($script:Warnings).Count | Should -Be 1
        $script:Warnings[0] | Should -Not -BeLike '*secret detail*'
        $script:Headings | Should -Contain 'Root Group'
    }

    It 'Falls back to the group ID when it has no display name' {
        Invoke-ManagementGroupAssignment -Group @(New-TestGroup 'mg-root' '')
        $script:Headings | Should -Contain 'mg-root'
    }

    It 'Shows a table for each group at InfoLevel 1 and details for each assignment at InfoLevel 2' {
        Invoke-ManagementGroupAssignment -Level 1 -Group $script:Groups
        @($script:TableRows).Count | Should -Be 3
        $script:Headings | Should -Not -Contain 'Root A'
        Invoke-ManagementGroupAssignment -Level 2 -Group $script:Groups
        $script:Headings | Should -Contain 'Root A'
        $script:Headings | Should -Contain 'Child one'
    }

    It 'Works when no policy state is set' {
        $script:Groups = @(New-TestGroup 'mg-root' 'Root Group')
        Invoke-ManagementGroupAssignment -Group $script:Groups -PolicyState $null
        $script:Warnings | Should -BeNullOrEmpty
        $script:Headings | Should -Contain 'Root Group'
    }
}

Describe 'Get-AbrAzPolicyManagementGroupAssignment in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeEach {
        $script:UnreadableScope = $null
        $script:Assignments = @(New-TestAssignment 'Root A' $script:RootScope)
    }

    # Column and heading names are translated, so a hardcoded name would give an empty heading in some languages
    It 'Reports the table with translated labels' {
        Invoke-ManagementGroupAssignment -Culture $Culture -Group @(New-TestGroup 'mg-root' 'Root Group')
        $script:Warnings | Should -BeNullOrEmpty
        $script:Headings | Should -Contain $script:Text.Heading
        (($script:TableRows | Where-Object { $_.Table -eq "$($script:Text.TableHeadings) - Root Group" }).Row).($script:Text.Name) | Should -Be 'Root A'
        $script:Paragraphs | Should -Contain $script:Text.ParagraphManagementGroup
    }
}
