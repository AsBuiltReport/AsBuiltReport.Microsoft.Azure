# Tests for Resolve-AbrAzResourceLockMap, the lookup behind the Locks column in the report sections.
#
# Covers the lock-to-resource mapping, and a scan that stops sections from keying locks on
# $Lock.ResourceId again. Stubs follow Get-AzResourceLock, where ResourceId and LockId both hold the
# lock's own path (the resource path plus /providers/Microsoft.Authorization/locks/<name>), not the
# locked resource's. Before the fix every section looked locks up by the resource path, so the Locks
# column never showed a lock. This does not replace a run against a live tenant.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\Resolve-AbrAzResourceLockMap.Tests.ps1

BeforeAll {
    $script:ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path (Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure') -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    . (Join-Path -Path $script:ReportPath -ChildPath 'Resolve-AbrAzResourceLockMap.ps1')

    $script:Sub = '/subscriptions/11111111-1111-1111-1111-111111111111'
    function New-TestLock {
        param ([string] $Scope, [string] $Name, [string] $Level = 'CanNotDelete')
        $Path = "$Scope/providers/Microsoft.Authorization/locks/$Name"
        [PSCustomObject]@{ Name = $Name; ResourceId = $Path; LockId = $Path; Properties = [PSCustomObject]@{ Level = $Level } }
    }
}

Describe 'Resolve-AbrAzResourceLockMap' {
    BeforeAll {
        $script:Vault = "$script:Sub/resourceGroups/rg-a/providers/Microsoft.KeyVault/vaults/Vault-A"
    }

    It 'Keys a lock by the resource it is applied to, lower-cased' {
        $Map = Resolve-AbrAzResourceLockMap -Lock (New-TestLock $script:Vault 'no-delete')
        $Map[$script:Vault.ToLower()].Name | Should -Be 'no-delete'
        $Map.Count | Should -Be 1
    }

    It 'Finds the lock with a lower-cased lookup of a mixed-case resource ID' {
        $Map = Resolve-AbrAzResourceLockMap -Lock (New-TestLock $script:Vault 'no-delete')
        $Map[$script:Vault.ToLower()] | Should -Not -BeNullOrEmpty
    }

    It 'Groups several locks on one resource' {
        $Locks = @((New-TestLock $script:Vault 'no-delete'), (New-TestLock $script:Vault 'read-only' 'ReadOnly'))
        $Map = Resolve-AbrAzResourceLockMap -Lock $Locks
        $Map[$script:Vault.ToLower()].Name | Should -Be @('no-delete', 'read-only')
    }

    It 'Keeps locks on different resources apart' {
        $Other = "$script:Sub/resourceGroups/rg-b/providers/Microsoft.KeyVault/vaults/Vault-B"
        $Map = Resolve-AbrAzResourceLockMap -Lock @((New-TestLock $script:Vault 'lock-a'), (New-TestLock $Other 'lock-b'))
        $Map[$script:Vault.ToLower()].Name | Should -Be 'lock-a'
        $Map[$Other.ToLower()].Name | Should -Be 'lock-b'
    }

    # A resource group lock protects what is inside it, but it is not a lock on the resource itself
    It 'Does not copy a resource group lock to the resources inside it' {
        $Group = "$script:Sub/resourceGroups/rg-a"
        $Map = Resolve-AbrAzResourceLockMap -Lock (New-TestLock $Group 'group-lock')
        $Map[$Group.ToLower()].Name | Should -Be 'group-lock'
        $Map[$script:Vault.ToLower()] | Should -BeNullOrEmpty
    }

    It 'Keys a subscription lock by the subscription' {
        $Map = Resolve-AbrAzResourceLockMap -Lock (New-TestLock $script:Sub 'sub-lock')
        $Map[$script:Sub.ToLower()].Name | Should -Be 'sub-lock'
    }

    It 'Falls back to ResourceId when LockId is missing' {
        $Lock = New-TestLock $script:Vault 'no-delete'
        $Lock.LockId = $null
        $Map = Resolve-AbrAzResourceLockMap -Lock $Lock
        $Map[$script:Vault.ToLower()].Name | Should -Be 'no-delete'
    }

    It 'Skips a lock with no path rather than failing' {
        $Lock = New-TestLock $script:Vault 'no-delete'
        $Lock.LockId = $null
        $Lock.ResourceId = $null
        (Resolve-AbrAzResourceLockMap -Lock $Lock).Count | Should -Be 0
    }

    It 'Returns an empty map for <Name>' -ForEach @(
        @{ Name = 'null'; Value = $null }
        @{ Name = 'an empty array'; Value = @() }
    ) {
        $Map = Resolve-AbrAzResourceLockMap -Lock $Value
        $Map | Should -BeOfType [hashtable]
        $Map.Count | Should -Be 0
    }
}

# Sections that look a lock up by $Lock.ResourceId get an empty Locks column on a real tenant
Describe 'Report sections and resource locks' {
    It 'No report function keys locks on $Lock.ResourceId' {
        $Offenders = Get-ChildItem -Path $script:ReportPath -Filter '*.ps1' |
            Where-Object { $_.Name -ne 'Resolve-AbrAzResourceLockMap.ps1' } |
            Select-String -Pattern '\$Lock\.ResourceId' |
            ForEach-Object { "$($_.Filename):$($_.LineNumber)" }
        $Offenders | Should -BeNullOrEmpty
    }

    It 'Every function that calls Get-AzResourceLock for a Locks column uses the map helper' {
        $Missing = Get-ChildItem -Path $script:ReportPath -Filter 'Get-AbrAz*.ps1' |
            Where-Object { $Text = Get-Content -LiteralPath $_.FullName -Raw; $Text -match '\$LockMap\b' -and $Text -notmatch 'Resolve-AbrAzResourceLockMap' } |
            ForEach-Object Name
        $Missing | Should -BeNullOrEmpty
    }
}
