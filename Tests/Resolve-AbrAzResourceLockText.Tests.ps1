# Tests for Resolve-AbrAzResourceLockText, the text shown in the Locks column of the report sections.
#
# Covers locks applied directly to a resource, and locks inherited from its resource group and subscription,
# in every supported language. The lock stubs follow Get-AzResourceLock, where ResourceId and LockId both hold
# the lock's own path. Inheritance is Azure's rule: a lock on a scope applies to everything beneath it. This
# does not replace a run against a live tenant.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Resolve-AbrAzResourceLockText.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $script:ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $script:ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')
    . (Join-Path -Path $ReportPath -ChildPath 'Resolve-AbrAzResourceLockText.ps1')

    $script:Sub = '/subscriptions/11111111-1111-1111-1111-111111111111'
    $script:Group = "$script:Sub/resourceGroups/Rg-A"
    $script:Vault = "$script:Group/providers/Microsoft.KeyVault/vaults/Vault-A"

    function New-TestLock {
        param ([string] $Scope, [string] $Name, [string] $Level = 'CanNotDelete')
        $Path = "$Scope/providers/Microsoft.Authorization/locks/$Name"
        [PSCustomObject]@{ Name = $Name; ResourceId = $Path; LockId = $Path; Properties = [PSCustomObject]@{ Level = $Level } }
    }
    function Get-LockText {
        param ([object[]] $Lock, [string] $ResourceId = $script:Vault)
        Resolve-AbrAzResourceLockText -ResourceId $ResourceId -LockMap (Resolve-AbrAzResourceLockMap -Lock $Lock) -None 'NONE'
    }
}

Describe 'Resolve-AbrAzResourceLockText in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeAll {
        Import-LocalizedData -BaseDirectory (Join-Path -Path $script:ModulePath -ChildPath 'Language') -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Text = $reportTranslate.ResolveAbrAzResourceLockText
    }

    It 'Has translated inheritance text' {
        $script:Text.InheritedResourceGroup | Should -Not -BeNullOrEmpty
        $script:Text.InheritedSubscription | Should -Not -BeNullOrEmpty
    }

    It 'Returns the None text when no lock applies' {
        Get-LockText -Lock @() | Should -Be 'NONE'
    }

    It 'Lists a lock on the resource without an inheritance note' {
        Get-LockText -Lock (New-TestLock $script:Vault 'no-delete') | Should -Be 'no-delete (CanNotDelete)'
    }

    It 'Lists a resource group lock as inherited from the resource group' {
        Get-LockText -Lock (New-TestLock $script:Group 'rg-lock' 'ReadOnly') | Should -Be "rg-lock (ReadOnly, $($script:Text.InheritedResourceGroup))"
    }

    It 'Lists a subscription lock as inherited from the subscription' {
        Get-LockText -Lock (New-TestLock $script:Sub 'sub-lock') | Should -Be "sub-lock (CanNotDelete, $($script:Text.InheritedSubscription))"
    }

    It 'Lists own locks first, then resource group, then subscription locks' {
        $Locks = @((New-TestLock $script:Sub 'c-sub'), (New-TestLock $script:Group 'b-group'), (New-TestLock $script:Vault 'a-own'))
        (Get-LockText -Lock $Locks) -split [Environment]::NewLine | Should -Be @(
            'a-own (CanNotDelete)'
            "b-group (CanNotDelete, $($script:Text.InheritedResourceGroup))"
            "c-sub (CanNotDelete, $($script:Text.InheritedSubscription))"
        )
    }
}

Describe 'Resolve-AbrAzResourceLockText scope' {
    BeforeAll {
        Import-LocalizedData -BaseDirectory (Join-Path -Path $script:ModulePath -ChildPath 'Language') -UICulture 'en-US' -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
    }

    It 'Matches resource IDs case-insensitively' {
        Get-LockText -Lock (New-TestLock $script:Group 'rg-lock') -ResourceId $script:Vault.ToUpper() | Should -Match '^rg-lock'
    }

    It 'Does not apply a lock from another resource group' {
        Get-LockText -Lock (New-TestLock "$script:Sub/resourceGroups/rg-b" 'other') | Should -Be 'NONE'
    }

    It 'Does not apply a lock on a sibling resource' {
        Get-LockText -Lock (New-TestLock "$script:Group/providers/Microsoft.KeyVault/vaults/Vault-B" 'other') | Should -Be 'NONE'
    }

    It 'Does not apply a lock from another subscription' {
        Get-LockText -Lock (New-TestLock '/subscriptions/22222222-2222-2222-2222-222222222222' 'other') | Should -Be 'NONE'
    }

    It 'Does not list a resource group lock as inherited by the resource group itself' {
        Get-LockText -Lock (New-TestLock $script:Group 'rg-lock') -ResourceId $script:Group | Should -Be 'rg-lock (CanNotDelete)'
    }

    It 'Returns the None text for an empty map or an empty resource ID' {
        Resolve-AbrAzResourceLockText -ResourceId $script:Vault -LockMap @{} -None 'NONE' | Should -Be 'NONE'
        Resolve-AbrAzResourceLockText -ResourceId '' -LockMap @{} -None 'NONE' | Should -Be 'NONE'
    }
}
