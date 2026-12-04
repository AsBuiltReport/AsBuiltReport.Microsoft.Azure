# Tests for the shared helper functions in Src/Private/Report that take an input and return an output:
# Convert-DataSize, Get-CountryName, Resolve-AbrAzPolicyScopeName, Resolve-AbrAzRoleScopeName,
# Resolve-AbrVNetIdFromSubnetId, Test-AbrAzInfoLevelEnabled and Test-AbrAzNvaVm.
#
# Nothing is stubbed: the helpers make no Azure or PScribo calls. Three of them read variables from the
# caller instead of taking parameters, so the tests set those up the way the report functions do:
# $reportTranslate (Get-CountryName), $LocalizedData (Resolve-AbrAzRoleScopeName) and $AzSubscriptionLookup
# (Resolve-AbrAzPolicyScopeName, and Resolve-AbrAzRoleScopeName through it).
#
# Helpers are used by many report sections, so a bug here shows up in all of them.
# (Resolve-AbrAzResourceLockMap and Resolve-AbrAzResourceLockText have their own test files.)
#
# Run from the repository root: Invoke-Pester -Path .\Tests\HelperFunctions.Tests.ps1

BeforeDiscovery {
    $script:Cultures = @('de-DE', 'en-GB', 'en-US', 'es-ES', 'fr-FR')
}

BeforeAll {
    $script:ModulePath = Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AsBuiltReport.Microsoft.Azure'
    $script:LanguagePath = Join-Path -Path $script:ModulePath -ChildPath 'Language'
    $ReportPath = Join-Path -Path (Join-Path -Path (Join-Path -Path $script:ModulePath -ChildPath 'Src') -ChildPath 'Private') -ChildPath 'Report'
    foreach ($Helper in 'Convert-DataSize', 'Get-CountryName', 'Resolve-AbrAzPolicyScopeName', 'Resolve-AbrAzRoleScopeName', 'Resolve-AbrVNetIdFromSubnetId', 'Test-AbrAzInfoLevelEnabled', 'Test-AbrAzNvaVm') {
        . (Join-Path -Path $ReportPath -ChildPath "$Helper.ps1")
    }

    $script:SubId = '11111111-1111-1111-1111-111111111111'
}

Describe 'Convert-DataSize' {
    # The output is formatted with the current culture ({0:N2}), so the tests pin it to get predictable separators
    BeforeAll {
        $script:OriginalCulture = [System.Threading.Thread]::CurrentThread.CurrentCulture
        [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::GetCultureInfo('en-US')
    }
    AfterAll {
        [System.Threading.Thread]::CurrentThread.CurrentCulture = $script:OriginalCulture
    }

    It 'Converts <Size> <InputUnit> to <OutputUnit>' -ForEach @(
        @{ Size = 1024; InputUnit = 'MiB'; OutputUnit = 'GiB'; Expected = '1.00 GiB' }
        @{ Size = 1; InputUnit = 'TiB'; OutputUnit = 'MiB'; Expected = '1,048,576.00 MiB' }
        @{ Size = 1; InputUnit = 'GiB'; OutputUnit = 'MiB'; Expected = '1,024.00 MiB' }
        @{ Size = 1000; InputUnit = 'KB'; OutputUnit = 'MB'; Expected = '1.00 MB' }
        @{ Size = 1; InputUnit = 'GB'; OutputUnit = 'MB'; Expected = '1,000.00 MB' }
        @{ Size = 1; InputUnit = 'TB'; OutputUnit = 'GB'; Expected = '1,000.00 GB' }
        @{ Size = 1; InputUnit = 'PB'; OutputUnit = 'TB'; Expected = '1,000.00 TB' }
        @{ Size = 1; InputUnit = 'PiB'; OutputUnit = 'TiB'; Expected = '1,024.00 TiB' }
    ) {
        Convert-DataSize -Size $Size -InputUnit $InputUnit -OutputUnit $OutputUnit | Should -Be $Expected
    }

    # Decimal and binary units differ, so a decimal input to a binary output is not a straight scale
    It 'Converts between decimal and binary units' {
        Convert-DataSize -Size 3000 -InputUnit KB -OutputUnit KiB | Should -Be '2,929.69 KiB'
        Convert-DataSize -Size 1 -InputUnit GiB -OutputUnit GB | Should -Be '1.07 GB'
    }

    It 'Defaults the input unit to GiB' {
        Convert-DataSize -Size 5 -OutputUnit MiB | Should -Be '5,120.00 MiB'
    }

    It 'Rounds to the number of places requested' {
        Convert-DataSize -Size 1000 -InputUnit KB -OutputUnit MB -RoundUnits 3 | Should -Be '1.000 MB'
        Convert-DataSize -Size 1.5 -InputUnit MiB -OutputUnit GiB -RoundUnits 4 | Should -Be '0.0015 GiB'
        Convert-DataSize -Size 1.5 -InputUnit MiB -OutputUnit GiB -RoundUnits 0 | Should -Be '0 GiB'
    }

    It 'Picks the largest binary unit that the size reaches when no output unit is given: <Size> <InputUnit>' -ForEach @(
        @{ Size = 512; InputUnit = 'KiB'; Expected = '512.00 KiB' }
        @{ Size = 1; InputUnit = 'MiB'; Expected = '1.00 MiB' }
        @{ Size = 1536; InputUnit = 'MiB'; Expected = '1.50 GiB' }
        @{ Size = 5; InputUnit = 'GiB'; Expected = '5.00 GiB' }
        @{ Size = 2048; InputUnit = 'GiB'; Expected = '2.00 TiB' }
        @{ Size = 0.5; InputUnit = 'PiB'; Expected = '512.00 TiB' }
        @{ Size = 3; InputUnit = 'PiB'; Expected = '3.00 PiB' }
        @{ Size = 2000; InputUnit = 'KB'; Expected = '1.91 MiB' }
    ) {
        Convert-DataSize -Size $Size -InputUnit $InputUnit | Should -Be $Expected
    }

    # Below 1 KiB no unit is reached, so the function falls back to GiB rather than bytes
    It 'Falls back to GiB for a size below 1 KiB' {
        Convert-DataSize -Size 0 | Should -Be '0.00 GiB'
        Convert-DataSize -Size 100 -InputUnit KB -OutputUnit GiB | Should -Be '0.00 GiB'
    }

    It 'Chooses the unit at exactly 1024 of the smaller unit' {
        Convert-DataSize -Size 1023 -InputUnit KiB | Should -Be '1,023.00 KiB'
        Convert-DataSize -Size 1024 -InputUnit KiB | Should -Be '1.00 MiB'
    }

    It 'Rejects an unknown unit' {
        { Convert-DataSize -Size 1 -InputUnit 'XB' } | Should -Throw
        { Convert-DataSize -Size 1 -OutputUnit 'XB' } | Should -Throw
    }

    It 'Accepts positional parameters' {
        Convert-DataSize 1.5 MiB GiB | Should -Be '0.00 GiB'
    }
}

Describe 'Get-CountryName in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeAll {
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $script:Names = $reportTranslate.GetCountryName
    }

    It 'Returns the localised name for a country code' {
        Get-CountryName -CountryCode 'AU' | Should -Be $script:Names.AU
        Get-CountryName -CountryCode 'GB' | Should -Be $script:Names.GB
        Get-CountryName -CountryCode 'US' | Should -Be $script:Names.US
    }

    It 'Ignores the case of the code' {
        Get-CountryName -CountryCode 'au' | Should -Be $script:Names.AU
        Get-CountryName -CountryCode 'Au' | Should -Be $script:Names.AU
    }

    It 'Returns the localised not-found message for an unknown code' {
        # Compared exactly: the code is upper-cased in the message, which a case-insensitive -Be would not notice
        Get-CountryName -CountryCode 'zz' | Should -BeExactly ($script:Names.CodeNotFound -f 'ZZ')
    }

    # A key missing from a language file would come back empty, and the report would show a blank country
    It 'Has a name for every code in the lookup table' {
        $Source = Get-Content -LiteralPath (Join-Path -Path $ReportPath -ChildPath 'Get-CountryName.ps1') -Raw
        $Codes = [regex]::Matches($Source, '(?m)^\s+([A-Z]{2}) = \$LocalizedData\.\1\s*$') | ForEach-Object { $_.Groups[1].Value }
        @($Codes).Count | Should -BeGreaterThan 200
        $Empty = $Codes | Where-Object { [string]::IsNullOrWhiteSpace((Get-CountryName -CountryCode $_)) }
        $Empty | Should -BeNullOrEmpty
    }
}

Describe 'Get-CountryName without localisation data' {
    It 'Falls back to an English message' {
        $reportTranslate = $null
        Get-CountryName -CountryCode 'zz' | Should -BeExactly "Country code 'ZZ' not found."
    }
}

Describe 'Resolve-AbrAzPolicyScopeName' {
    BeforeAll {
        $script:AzSubscriptionLookup = @{ $script:SubId = 'Production' }
    }

    It 'Returns the subscription name for a known subscription scope' {
        Resolve-AbrAzPolicyScopeName -Scope "/subscriptions/$script:SubId" | Should -Be 'Production'
    }

    It 'Ignores a trailing slash on a subscription scope' {
        Resolve-AbrAzPolicyScopeName -Scope "/subscriptions/$script:SubId/" | Should -Be 'Production'
    }

    It 'Returns the subscription ID for a subscription that is not known' {
        Resolve-AbrAzPolicyScopeName -Scope '/subscriptions/22222222-2222-2222-2222-222222222222' | Should -Be '22222222-2222-2222-2222-222222222222'
    }

    It 'Returns the name of a management group' {
        Resolve-AbrAzPolicyScopeName -Scope '/providers/Microsoft.Management/managementGroups/mg-platform' | Should -Be 'mg-platform'
    }

    It 'Returns the name of a resource group' {
        Resolve-AbrAzPolicyScopeName -Scope "/subscriptions/$script:SubId/resourceGroups/rg-app" | Should -Be 'rg-app'
    }

    It 'Returns the name of a resource' {
        Resolve-AbrAzPolicyScopeName -Scope "/subscriptions/$script:SubId/resourceGroups/rg-app/providers/Microsoft.KeyVault/vaults/kv-app" | Should -Be 'kv-app'
    }

    # Only a subscription scope is looked up: a resource group that shares a subscription's ID is not renamed
    It 'Does not look up the name of a resource group as a subscription' {
        $script:AzSubscriptionLookup['rg-app'] = 'Should not be used'
        Resolve-AbrAzPolicyScopeName -Scope "/subscriptions/$script:SubId/resourceGroups/rg-app" | Should -Be 'rg-app'
        $script:AzSubscriptionLookup.Remove('rg-app')
    }

    It 'Rejects an empty scope' {
        { Resolve-AbrAzPolicyScopeName -Scope '' } | Should -Throw
    }
}

Describe 'Resolve-AbrAzRoleScopeName in <Culture>' -ForEach ($script:Cultures | ForEach-Object { @{ Culture = $_ } }) {
    BeforeAll {
        Import-LocalizedData -BaseDirectory $script:LanguagePath -UICulture $Culture -FileName 'MicrosoftAzure.psd1' -BindingVariable reportTranslate
        $LocalizedData = $reportTranslate.GetAbrAzRoleAssignment
        $script:AzSubscriptionLookup = @{ $script:SubId = 'Production' }
        $script:Text = $LocalizedData
    }

    It 'Returns the root label for the root scope' {
        Resolve-AbrAzRoleScopeName -Scope '/' | Should -Be $script:Text.RootScope
    }

    It 'Labels a management group' {
        Resolve-AbrAzRoleScopeName -Scope '/providers/Microsoft.Management/managementGroups/mg-platform' | Should -Be ('{0}: mg-platform' -f $script:Text.ManagementGroup)
    }

    It 'Labels a subscription with its name' {
        Resolve-AbrAzRoleScopeName -Scope "/subscriptions/$script:SubId" | Should -Be ('{0}: Production' -f $script:Text.Subscription)
    }

    It 'Labels a resource group' {
        Resolve-AbrAzRoleScopeName -Scope "/subscriptions/$script:SubId/resourceGroups/rg-app" | Should -Be ('{0}: rg-app' -f $script:Text.ResourceGroup)
    }

    It 'Labels anything else as a resource' {
        Resolve-AbrAzRoleScopeName -Scope "/subscriptions/$script:SubId/resourceGroups/rg-app/providers/Microsoft.KeyVault/vaults/kv-app" | Should -Be ('{0}: kv-app' -f $script:Text.Resource)
    }

    It 'Uses a different label for each kind of scope' {
        $Labels = @($script:Text.ManagementGroup, $script:Text.Subscription, $script:Text.ResourceGroup, $script:Text.Resource)
        ($Labels | Select-Object -Unique).Count | Should -Be 4
    }
}

Describe 'Resolve-AbrVNetIdFromSubnetId' {
    BeforeAll {
        $script:VNetId = "/subscriptions/$script:SubId/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    }

    It 'Returns the virtual network ID of a subnet ID' {
        Resolve-AbrVNetIdFromSubnetId -SubnetId "$script:VNetId/subnets/snet-app" | Should -Be $script:VNetId
    }

    It 'Returns a virtual network ID unchanged' {
        Resolve-AbrVNetIdFromSubnetId -SubnetId $script:VNetId | Should -Be $script:VNetId
    }

    # Resource IDs are not always returned with the same casing, such as from Resource Graph
    It 'Finds the virtual network in an ID with different casing' {
        $Id = "/subscriptions/$script:SubId/resourcegroups/rg-net/providers/microsoft.network/virtualnetworks/vnet-hub/subnets/snet-app"
        Resolve-AbrVNetIdFromSubnetId -SubnetId $Id | Should -Be "/subscriptions/$script:SubId/resourcegroups/rg-net/providers/microsoft.network/virtualnetworks/vnet-hub"
    }

    It 'Is not confused by a resource group named virtualNetworks' {
        $Id = "/subscriptions/$script:SubId/resourceGroups/virtualNetworks/providers/Microsoft.Network/virtualNetworks/vnet-a/subnets/s"
        Resolve-AbrVNetIdFromSubnetId -SubnetId $Id | Should -Be "/subscriptions/$script:SubId/resourceGroups/virtualNetworks/providers/Microsoft.Network/virtualNetworks/vnet-a"
    }

    It 'Returns null for <Name>' -ForEach @(
        @{ Name = 'null'; Value = $null }
        @{ Name = 'an empty string'; Value = '' }
        @{ Name = 'an ID with no virtual network'; Value = "/subscriptions/$script:SubId/resourceGroups/rg-net" }
        @{ Name = 'an ID that ends at the virtualNetworks segment'; Value = "/subscriptions/$script:SubId/resourceGroups/rg-net/providers/Microsoft.Network/virtualNetworks" }
    ) {
        Resolve-AbrVNetIdFromSubnetId -SubnetId $Value | Should -BeNullOrEmpty
    }
}

Describe 'Test-AbrAzInfoLevelEnabled' {
    It 'Is true when a section has an InfoLevel above 0' {
        $InfoLevel = [PSCustomObject]@{ KeyVault = 0; Firewall = 1 }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault', 'Firewall' -InfoLevel $InfoLevel | Should -BeTrue
    }

    It 'Is false when every section is 0' {
        $InfoLevel = [PSCustomObject]@{ KeyVault = 0; Firewall = 0 }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault', 'Firewall' -InfoLevel $InfoLevel | Should -BeFalse
    }

    It 'Only looks at the sections in the order' {
        $InfoLevel = [PSCustomObject]@{ KeyVault = 0; Firewall = 3 }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel $InfoLevel | Should -BeFalse
    }

    It 'Ignores a section with no InfoLevel' {
        $InfoLevel = [PSCustomObject]@{ KeyVault = 0 }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'Missing', 'KeyVault' -InfoLevel $InfoLevel | Should -BeFalse
        Test-AbrAzInfoLevelEnabled -SectionOrder 'Missing' -InfoLevel $InfoLevel | Should -BeFalse
    }

    It 'Reads an InfoLevel that is a hashtable' {
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel @{ KeyVault = 2 } | Should -BeTrue
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel @{ KeyVault = 0 } | Should -BeFalse
    }

    It 'Reads an InfoLevel given as a string, as JSON can' {
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel ([PSCustomObject]@{ KeyVault = '2' }) | Should -BeTrue
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel ([PSCustomObject]@{ KeyVault = '0' }) | Should -BeFalse
    }

    It 'Treats a value that is not a number as disabled' {
        Test-AbrAzInfoLevelEnabled -SectionOrder 'KeyVault' -InfoLevel ([PSCustomObject]@{ KeyVault = 'high' }) | Should -BeFalse
    }

    # Policy has an InfoLevel per part, such as Assignments and Definitions
    It 'Sums a nested InfoLevel: <Name>' -ForEach @(
        @{ Name = 'object, one part enabled'; Level = [PSCustomObject]@{ Assignments = 2; Definitions = 0 }; Expected = $true }
        @{ Name = 'object, all parts 0'; Level = [PSCustomObject]@{ Assignments = 0; Definitions = 0 }; Expected = $false }
        @{ Name = 'hashtable, one part enabled'; Level = @{ Assignments = 0; Definitions = 1 }; Expected = $true }
        @{ Name = 'hashtable, all parts 0'; Level = @{ Assignments = 0; Definitions = 0 }; Expected = $false }
    ) {
        $InfoLevel = [PSCustomObject]@{ Policy = $Level }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'Policy' -InfoLevel $InfoLevel | Should -Be $Expected
    }

    It 'Stops at the first enabled section' {
        $InfoLevel = [PSCustomObject]@{ A = 1; B = 'not evaluated' }
        Test-AbrAzInfoLevelEnabled -SectionOrder 'A', 'B' -InfoLevel $InfoLevel | Should -BeTrue
    }
}

Describe 'Test-AbrAzNvaVm' {
    BeforeAll {
        function New-TestVm {
            param ([string] $Publisher, [hashtable] $Tags = @{})
            [PSCustomObject]@{
                Name           = 'vm-test'
                StorageProfile = [PSCustomObject]@{ ImageReference = [PSCustomObject]@{ Publisher = $Publisher } }
                Tags           = $Tags
            }
        }
    }

    Context 'Image publisher' {
        It 'Detects a default publisher: <Publisher>' -ForEach @(
            @{ Publisher = 'paloaltonetworks' }
            @{ Publisher = 'fortinet' }
            @{ Publisher = 'cisco' }
            @{ Publisher = 'checkpoint' }
            @{ Publisher = 'f5-networks' }
        ) {
            $Result = Test-AbrAzNvaVm -VM (New-TestVm -Publisher $Publisher)
            $Result.IsNva | Should -BeTrue
            $Result.IsNvaByImg | Should -BeTrue
            $Result.IsNvaByTag | Should -BeFalse
        }

        It 'Ignores the case of the image publisher' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'FortiNet')).IsNva | Should -BeTrue
        }

        It 'Does not treat another publisher as an NVA' {
            $Result = Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical')
            $Result.IsNva | Should -BeFalse
            $Result.IsNvaByImg | Should -BeFalse
        }

        It 'Does not match part of a publisher name' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'ciscosystems')).IsNva | Should -BeFalse
        }

        It 'Handles a VM with no image publisher, such as a custom image' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher $null)).IsNva | Should -BeFalse
        }

        It 'Replaces the default publishers with the ones given' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'contoso') -NvaPublishers 'contoso').IsNva | Should -BeTrue
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'fortinet') -NvaPublishers 'contoso').IsNva | Should -BeFalse
        }

        It 'Uses the default publishers when none are given: <Name>' -ForEach @(
            @{ Name = 'null'; Value = $null }
            @{ Name = 'an empty array'; Value = @() }
        ) {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'fortinet') -NvaPublishers $Value).IsNva | Should -BeTrue
        }
    }

    Context 'Tag' {
        It 'Detects a VM that has the tag, whatever its value' {
            $Result = Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'anything' }) -NvaTag 'Role'
            $Result.IsNva | Should -BeTrue
            $Result.IsNvaByTag | Should -BeTrue
            $Result.IsNvaByImg | Should -BeFalse
        }

        It 'Detects a VM whose tag has the value required' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'NVA' }) -NvaTag 'Role=NVA').IsNvaByTag | Should -BeTrue
        }

        It 'Does not detect a VM whose tag has a different value' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'web' }) -NvaTag 'Role=NVA').IsNva | Should -BeFalse
        }

        It 'Does not detect a VM without the tag' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Other = 'x' }) -NvaTag 'Role').IsNva | Should -BeFalse
        }

        It 'Ignores spaces around the key and value' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'NVA' }) -NvaTag ' Role = NVA ').IsNvaByTag | Should -BeTrue
        }

        It 'Keeps an equals sign in the value' {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'a=b' }) -NvaTag 'Role=a=b').IsNvaByTag | Should -BeTrue
        }

        It 'Handles a VM with no tags' {
            $Vm = New-TestVm -Publisher 'canonical'
            $Vm.Tags = $null
            (Test-AbrAzNvaVm -VM $Vm -NvaTag 'Role').IsNva | Should -BeFalse
        }

        It 'Ignores the tag when none is configured: <Name>' -ForEach @(
            @{ Name = 'null'; Value = $null }
            @{ Name = 'an empty string'; Value = '' }
        ) {
            (Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'canonical' -Tags @{ Role = 'NVA' }) -NvaTag $Value).IsNvaByTag | Should -BeFalse
        }
    }

    It 'Reports how a VM was detected when it matches both ways' {
        $Result = Test-AbrAzNvaVm -VM (New-TestVm -Publisher 'cisco' -Tags @{ Role = 'NVA' }) -NvaTag 'Role=NVA'
        $Result.IsNva | Should -BeTrue
        $Result.IsNvaByImg | Should -BeTrue
        $Result.IsNvaByTag | Should -BeTrue
    }
}
