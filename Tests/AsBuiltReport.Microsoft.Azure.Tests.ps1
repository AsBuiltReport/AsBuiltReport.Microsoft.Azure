# Structural tests for the module: its manifest, files, configuration, language data and code quality.
#
# These tests inspect the module without running any report functions, so they need no Azure connection.
# They cannot show that a report section works. For that, see the behaviour tests in this folder,
# such as Get-AbrAzPolicyAssignment.Tests.ps1.
#
# The per-section checks loop over what the code itself declares, so a new report section is covered without
# adding a test: the sections in $SectionFunctionMap, and the InfoLevel and HealthCheck settings the code reads.
#
# Run from the repository root: Invoke-Pester -Path .\Tests\

BeforeDiscovery {
    # Reads what Invoke-AsBuiltReport.Microsoft.Azure declares, so the tests follow it as sections are added
    $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
    $InvokeAst = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path -Path $ModuleRoot -ChildPath 'Src\Public\Invoke-AsBuiltReport.Microsoft.Azure.ps1'), [ref] $null, [ref] $null)
    $Assignments = $InvokeAst.FindAll({ param ($Node) $Node -is [System.Management.Automation.Language.AssignmentStatementAst] }, $true)
    $FindHashtable = { param ($Name) ($Assignments | Where-Object { $_.Left.Extent.Text -eq "`$$Name" } | Select-Object -First 1).Right.Find({ param ($Node) $Node -is [System.Management.Automation.Language.HashtableAst] }, $true) }
    $FindStrings = { param ($Name) @(($Assignments | Where-Object { $_.Left.Extent.Text -eq "`$$Name" } | Select-Object -First 1).Right.FindAll({ param ($Node) $Node -is [System.Management.Automation.Language.StringConstantExpressionAst] }, $true).Value) }

    $JsonConfig = Get-Content -Path (Join-Path -Path $ModuleRoot -ChildPath 'AsBuiltReport.Microsoft.Azure.json') -Raw | ConvertFrom-Json

    # A section is one that can be reported: in the default or configured order. Other keys of the map are aliases.
    $DefaultSectionOrder = @(& $FindStrings 'DefaultSectionOrder')
    $script:DefaultOrderCases = @(@{ DefaultSectionOrder = $DefaultSectionOrder })
    $ReportedSections = $DefaultSectionOrder + @($JsonConfig.Options.SectionOrder) | Select-Object -Unique
    $script:SectionCases = foreach ($Pair in (& $FindHashtable 'SectionFunctionMap').KeyValuePairs) {
        if ($Pair.Item1.Value -in $ReportedSections) {
            @{ Section = $Pair.Item1.Value; Function = $Pair.Item2.Extent.Text.Trim('"', "'") }
        }
    }

    # The InfoLevel and HealthCheck settings read anywhere in the code, and the files that read them.
    # PowerShell names are not case sensitive, and the code uses both $Healthcheck and $HealthCheck.
    $Reads = foreach ($File in (Get-ChildItem -Path (Join-Path -Path $ModuleRoot -ChildPath 'Src') -Filter '*.ps1' -Recurse)) {
        foreach ($Match in [regex]::Matches((Get-Content -LiteralPath $File.FullName -Raw), '(?i)\$(InfoLevel|Healthcheck)\.(\w+)(?:\.(\w+))?')) {
            # Members of the object itself, not settings
            if ($Match.Groups[2].Value -in 'PSObject', 'ContainsKey', 'Keys', 'Values', 'Count') { continue }
            if ($Match.Groups[3].Value -in 'PSObject', 'Keys', 'Values', 'Count') { continue }
            [PSCustomObject]@{ Kind = $Match.Groups[1].Value; Name = $Match.Groups[2].Value; Setting = $Match.Groups[3].Value; File = $File.Name }
        }
    }
    $script:InfoLevelCases = $Reads | Where-Object { $_.Kind -eq 'InfoLevel' } | ForEach-Object { "$($_.Name).$($_.Setting)".TrimEnd('.') } | Select-Object -Unique | ForEach-Object { @{ Path = $_ } }
    $script:HealthCheckCases = $Reads | Where-Object { $_.Kind -eq 'Healthcheck' } | ForEach-Object { "$($_.Name).$($_.Setting)".TrimEnd('.') } | Select-Object -Unique | ForEach-Object { @{ Path = $_ } }
    $script:HealthCheckSettingCases = foreach ($Section in $JsonConfig.HealthCheck.PSObject.Properties) {
        foreach ($Check in $Section.Value.PSObject.Properties.Name) {
            $ReadBy = @($Reads | Where-Object { $_.Kind -eq 'Healthcheck' -and $_.Name -eq $Section.Name -and $_.Setting -eq $Check } | Select-Object -ExpandProperty File -Unique)
            @{ Path = "$($Section.Name).$Check"; ReadBy = $ReadBy }
        }
    }

    # The Options.ShowIdentities keys the code reads, and the ones in the JSON
    $IdentityReads = foreach ($File in (Get-ChildItem -Path (Join-Path -Path $ModuleRoot -ChildPath 'Src') -Filter '*.ps1' -Recurse)) {
        foreach ($Match in [regex]::Matches((Get-Content -LiteralPath $File.FullName -Raw), '\$Options\.ShowIdentities\.(\w+)')) {
            [PSCustomObject]@{ Section = $Match.Groups[1].Value; File = $File.Name }
        }
    }
    $script:ShowIdentityReadCases = @($IdentityReads | Select-Object -ExpandProperty Section -Unique | ForEach-Object { @{ Section = $_ } })
    $script:ShowIdentitySettingCases = foreach ($Setting in $JsonConfig.Options.ShowIdentities.PSObject.Properties) {
        $ReadBy = @($IdentityReads | Where-Object { $_.Section -eq $Setting.Name } | Select-Object -ExpandProperty File -Unique)
        @{ Section = $Setting.Name; Value = $Setting.Value; ReadBy = $ReadBy }
    }
}

BeforeAll {
    # Import the module
    $ModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.psd1'
    $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
    try {
        Import-Module $ModulePath -Force -ErrorAction Stop
    } catch {
        # Fallback: import .psm1 directly when required module dependencies are not available
        $PsmPath = Join-Path -Path $ModuleRoot -ChildPath 'AsBuiltReport.Microsoft.Azure.psm1'
        Import-Module $PsmPath -Force
    }
}

Describe 'AsBuiltReport.Microsoft.Azure Module Tests' {
    # Checks the metadata in the .psd1 file, which the PowerShell Gallery and module loader rely on.
    Context 'Module Manifest' {
        BeforeAll {
            $ManifestPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.psd1'
            $Manifest = Test-ModuleManifest -Path $ManifestPath -ErrorAction Stop
        }

        It 'Should have a valid module manifest' {
            $Manifest | Should -Not -BeNullOrEmpty
        }

        It 'Should have the correct module name' {
            $Manifest.Name | Should -Be 'AsBuiltReport.Microsoft.Azure'
        }

        It 'Should have a valid GUID' {
            $Manifest.Guid | Should -Be '9be3285b-e0df-4744-96d7-903fac96f457'
        }

        It 'Should require AsBuiltReport.Core module' {
            $Manifest.RequiredModules | Should -Not -BeNullOrEmpty
            $Manifest.RequiredModules.Name | Should -Contain 'AsBuiltReport.Core'
        }

        It 'Should require AsBuiltReport.Core version 1.6.5 or higher' {
            $CoreModule = $Manifest.RequiredModules | Where-Object { $_.Name -eq 'AsBuiltReport.Core' }
            $CoreModule.Version | Should -BeGreaterOrEqual ([Version]'1.6.5')
        }

        It 'Should declare Az as an external module dependency' {
            $Manifest.PrivateData.PSData.ExternalModuleDependencies | Should -Not -BeNullOrEmpty
            $Manifest.PrivateData.PSData.ExternalModuleDependencies | Should -Contain 'Az'
        }

        It 'Should export the Invoke-AsBuiltReport.Microsoft.Azure function' {
            $Manifest.ExportedFunctions.Keys | Should -Contain 'Invoke-AsBuiltReport.Microsoft.Azure'
        }

        It 'Should have valid tags' {
            $Manifest.Tags | Should -Contain 'AsBuiltReport'
            $Manifest.Tags | Should -Contain 'Report'
            $Manifest.Tags | Should -Contain 'Microsoft'
            $Manifest.Tags | Should -Contain 'Azure'
        }

        It 'Should have a valid project URI' {
            $Manifest.ProjectUri | Should -Not -BeNullOrEmpty
            $Manifest.ProjectUri.ToString() | Should -Match '^https?://'
        }

        It 'Should have a valid license URI' {
            $Manifest.LicenseUri | Should -Not -BeNullOrEmpty
            $Manifest.LicenseUri.ToString() | Should -Match '^https?://'
        }

        It 'Should support PowerShell 5.1 and higher' {
            $Manifest.PowerShellVersion | Should -BeGreaterOrEqual ([Version]'5.1')
        }

        It 'Should support Desktop and Core editions' {
            $Manifest.CompatiblePSEditions | Should -Contain 'Desktop'
            $Manifest.CompatiblePSEditions | Should -Contain 'Core'
        }

        It 'Should have a copyright with current or recent year' {
            $Manifest.Copyright | Should -Not -BeNullOrEmpty
            $Manifest.Copyright | Should -Match '202[0-9]'
        }

        It 'Should have a meaningful description' {
            $Manifest.Description | Should -Not -BeNullOrEmpty
            $Manifest.Description.Length | Should -BeGreaterThan 50
        }

        It 'Should have a ReleaseNotes URI' {
            $Manifest.PrivateData.PSData.ReleaseNotes | Should -Not -BeNullOrEmpty
            $Manifest.PrivateData.PSData.ReleaseNotes | Should -Match '^https?://'
        }



        It 'Should have module version matching expected format' {
            $Manifest.Version.ToString() | Should -Match '^\d+\.\d+\.\d+$'
        }

        It 'Should have author information' {
            $Manifest.Author | Should -Not -BeNullOrEmpty
            $Manifest.Author.Length | Should -BeGreaterThan 2
        }
    }

    # Checks that the folders and files the module loads at runtime are present.
    Context 'Module Structure' {
        It 'Should have a valid root module file' {
            $RootModulePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.psm1'
            Test-Path $RootModulePath | Should -Be $true
        }

        It 'Should have a Src folder' {
            $SrcPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Src'
            Test-Path $SrcPath | Should -Be $true
        }

        It 'Should have a Public functions folder' {
            $PublicPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Src\Public'
            Test-Path $PublicPath | Should -Be $true
        }

        It 'Should have a Private functions folder' {
            $PrivatePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Src\Private'
            Test-Path $PrivatePath | Should -Be $true
        }

        It 'Should have a Language folder' {
            $LanguagePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Language'
            Test-Path $LanguagePath | Should -Be $true
        }

        foreach ($lang in @('en-US', 'en-GB', 'de-DE', 'es-ES', 'fr-FR')) {
            It "Should have <Language> language folder" -TestCases @(@{ Language = $lang }) {
                $LangPath = Join-Path -Path $PSScriptRoot -ChildPath "..\AsBuiltReport.Microsoft.Azure\Language\$Language"
                Test-Path $LangPath | Should -Be $true
            }

            It "Should have <Language> MicrosoftAzure.psd1 localization file" -TestCases @(@{ Language = $lang }) {
                $LangFile = Join-Path -Path $PSScriptRoot -ChildPath "..\AsBuiltReport.Microsoft.Azure\Language\$Language\MicrosoftAzure.psd1"
                Test-Path $LangFile | Should -Be $true
            }

            It "Should be able to load <Language> localization file" -TestCases @(@{ Language = $lang }) {
                $LangPath = Join-Path -Path $PSScriptRoot -ChildPath "..\AsBuiltReport.Microsoft.Azure\Language\$Language"
                { Import-LocalizedData -BaseDirectory $LangPath -FileName 'MicrosoftAzure.psd1' -ErrorAction Stop } | Should -Not -Throw
            }
        }

        It 'Should have a JSON configuration file' {
            $JsonConfigPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.json'
            Test-Path $JsonConfigPath | Should -Be $true
        }

        It 'Should have at least one private function' {
            $PrivatePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Src\Private'
            $PrivateFunctions = Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue
            $PrivateFunctions.Count | Should -BeGreaterThan 0
        }
    }

    # The report framework calls one exported function, so nothing else should be exported.
    # The manifest decides this: the .psm1 exports every function so that the other tests can call them.
    Context 'Public Functions' {
        It 'Should export Invoke-AsBuiltReport.Microsoft.Azure function' {
            Get-Command -Name 'Invoke-AsBuiltReport.Microsoft.Azure' -Module 'AsBuiltReport.Microsoft.Azure' -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It 'Should export only the Invoke-AsBuiltReport.Microsoft.Azure function' {
            $Manifest = Test-ModuleManifest -Path (Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.psd1') -ErrorAction Stop
            @($Manifest.ExportedFunctions.Keys) | Should -Be @('Invoke-AsBuiltReport.Microsoft.Azure')
        }

    }

    # AsBuiltReport.Core passes these parameters by name, so renaming one would break report generation.
    Context 'Function Parameter Validation' {
        BeforeAll {
            $InvokeCommand = Get-Command -Name 'Invoke-AsBuiltReport.Microsoft.Azure'
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have Target parameter' {
            $InvokeCommand.Parameters.Keys | Should -Contain 'Target'
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have Credential parameter' {
            $InvokeCommand.Parameters.Keys | Should -Contain 'Credential'
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have UseInteractiveAuth parameter' {
            $InvokeCommand.Parameters.Keys | Should -Contain 'UseInteractiveAuth'
        }

        It 'Target parameter should accept string array' {
            $TargetParam = $InvokeCommand.Parameters['Target']
            $TargetParam.ParameterType.Name | Should -Be 'String[]'
        }

        It 'Credential parameter should accept PSCredential' {
            $CredentialParam = $InvokeCommand.Parameters['Credential']
            $CredentialParam.ParameterType.Name | Should -Be 'PSCredential'
        }

        It 'UseInteractiveAuth parameter should be a switch' {
            $UseInteractiveAuthParam = $InvokeCommand.Parameters['UseInteractiveAuth']
            $UseInteractiveAuthParam.SwitchParameter | Should -Be $true
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have Token parameter' {
            $InvokeCommand.Parameters.Keys | Should -Contain 'Token'
        }

        It 'Token parameter should accept string' {
            $TokenParam = $InvokeCommand.Parameters['Token']
            $TokenParam.ParameterType.Name | Should -Be 'String'
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have AccountId parameter' {
            $InvokeCommand.Parameters.Keys | Should -Contain 'AccountId'
        }

        It 'AccountId parameter should accept string' {
            $AccountIdParam = $InvokeCommand.Parameters['AccountId']
            $AccountIdParam.ParameterType.Name | Should -Be 'String'
        }
    }

    # Checks the comment-based help that Get-Help shows for the public function.
    Context 'Help Content' {
        It 'Invoke-AsBuiltReport.Microsoft.Azure should have help content' {
            $Help = Get-Help -Name 'Invoke-AsBuiltReport.Microsoft.Azure' -ErrorAction SilentlyContinue
            $Help | Should -Not -BeNullOrEmpty
            $Help.Synopsis | Should -Not -BeNullOrEmpty
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have description' {
            $Help = Get-Help -Name 'Invoke-AsBuiltReport.Microsoft.Azure' -ErrorAction SilentlyContinue
            $Help.Description | Should -Not -BeNullOrEmpty
        }

        It 'Invoke-AsBuiltReport.Microsoft.Azure should have a link' {
            $Help = Get-Help -Name 'Invoke-AsBuiltReport.Microsoft.Azure' -ErrorAction SilentlyContinue
            $Help.relatedLinks | Should -Not -BeNullOrEmpty
        }
    }

    # Guards against a function file being deleted or renamed by accident.
    # These only check that the functions exist. They do not run them: see the behaviour tests for that.
    Context 'Private Functions' {
        BeforeAll {
            $SrcPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Src'
            $script:Defined = @{}
            $script:Called = @{}
            foreach ($File in (Get-ChildItem -Path $SrcPath -Filter '*.ps1' -Recurse)) {
                $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref] $null, [ref] $null)
                foreach ($Function in $Ast.FindAll({ param ($Node) $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
                    $script:Defined[$Function.Name] = $File.Name
                }
                foreach ($Command in $Ast.FindAll({ param ($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true)) {
                    $CommandName = $Command.GetCommandName()
                    if ($CommandName) { $script:Called[$CommandName] = $File.Name }
                }
            }
        }

        It 'Section <Section> has its function <Function>' -ForEach $script:SectionCases {
            $script:Defined.Keys | Should -Contain $Function
        }

        # Covers the helpers and the functions that the sections call, such as Get-CountryName and Resolve-AbrVNetIdFromSubnetId
        It 'Every function of the module that the code calls is defined' {
            $Missing = $script:Called.Keys | Where-Object { $_ -match '^(Get-AbrAz|Get-AbrAsr|Get-AbrDiag|Resolve-Abr|Test-Abr)|^(Convert-DataSize|Get-CountryName)$' } | Where-Object { $_ -notin $script:Defined.Keys }
            $Missing | Should -BeNullOrEmpty
        }
    }

    # Checks that the default report configuration has the expected sections and keys.
    # A section or setting missing from the JSON is disabled for users. The checks are taken from the code: every
    # section it can report, and every InfoLevel and HealthCheck setting it reads, must be in the configuration.
    Context 'JSON Configuration' {
        BeforeAll {
            $JsonConfigPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.json'
            $JsonConfig = Get-Content -Path $JsonConfigPath -Raw | ConvertFrom-Json
        }

        It 'Should have a valid JSON configuration file' {
            $JsonConfig | Should -Not -BeNullOrEmpty
        }

        It 'Should have a Report section' {
            $JsonConfig.Report | Should -Not -BeNullOrEmpty
        }

        It 'Should have an Options section' {
            $JsonConfig.Options | Should -Not -BeNullOrEmpty
        }

        It 'Should have a Filter section' {
            $JsonConfig.Filter | Should -Not -BeNullOrEmpty
        }

        It 'Options should have SectionOrder array' {
            $JsonConfig.Options.SectionOrder | Should -Not -BeNullOrEmpty
            $JsonConfig.Options.SectionOrder.Count | Should -BeGreaterThan 0
        }

        It 'SectionOrder includes <Section>' -ForEach $script:SectionCases {
            $JsonConfig.Options.SectionOrder | Should -Contain $Section
        }

        # Used when SectionOrder is omitted. A section left out of it is never reported for those users, as
        # NetworkVirtualAppliance was.
        It 'Default section order is the same as the SectionOrder in the configuration' -ForEach $script:DefaultOrderCases {
            @($DefaultSectionOrder) | Should -Be @($JsonConfig.Options.SectionOrder)
        }

        It 'InfoLevel includes <Section>' -ForEach $script:SectionCases {
            $JsonConfig.InfoLevel.PSObject.Properties.Name | Should -Contain $Section
        }

        It 'Should have an InfoLevel section' {
            $JsonConfig.InfoLevel | Should -Not -BeNullOrEmpty
        }

        It 'Should have a HealthCheck section' {
            $JsonConfig.HealthCheck | Should -Not -BeNullOrEmpty
        }

        # A setting the code reads that is missing from the JSON is never switched on
        It 'InfoLevel.<Path>, which the code reads, is in the configuration' -ForEach $script:InfoLevelCases {
            $Value = $JsonConfig.InfoLevel
            foreach ($Part in $Path.Split('.')) {
                $Value.PSObject.Properties.Name | Should -Contain $Part
                $Value = $Value.$Part
            }
        }

        It 'HealthCheck.<Path>, which the code reads, is in the configuration' -ForEach $script:HealthCheckCases {
            $Value = $JsonConfig.HealthCheck
            foreach ($Part in $Path.Split('.')) {
                $Value.PSObject.Properties.Name | Should -Contain $Part
                $Value = $Value.$Part
            }
        }

        # A setting nothing reads does nothing, however a user sets it
        It 'HealthCheck.<Path> in the configuration is read by the code' -ForEach $script:HealthCheckSettingCases {
            # Counted, as an empty list piped to Should passes without checking anything
            @($ReadBy).Count | Should -BeGreaterThan 0 -Because "no function reads HealthCheck.$Path"
        }

        It 'Should have a Diagram section' {
            $JsonConfig.Diagram | Should -Not -BeNullOrEmpty
        }

        It 'Diagram should include ManagementGroup' {
            $JsonConfig.Diagram.PSObject.Properties.Name | Should -Contain 'ManagementGroup'
        }

        It 'Diagram should include NetworkTopology' {
            $JsonConfig.Diagram.PSObject.Properties.Name | Should -Contain 'NetworkTopology'
        }

        It 'Diagram.ManagementGroup should have Enabled, Theme, and Dpi' {
            $JsonConfig.Diagram.ManagementGroup.PSObject.Properties.Name | Should -Contain 'Enabled'
            $JsonConfig.Diagram.ManagementGroup.PSObject.Properties.Name | Should -Contain 'Theme'
            $JsonConfig.Diagram.ManagementGroup.PSObject.Properties.Name | Should -Contain 'Dpi'
        }

        It 'Diagram.NetworkTopology should have Enabled, Theme, Dpi, and Columns' {
            $JsonConfig.Diagram.NetworkTopology.PSObject.Properties.Name | Should -Contain 'Enabled'
            $JsonConfig.Diagram.NetworkTopology.PSObject.Properties.Name | Should -Contain 'Theme'
            $JsonConfig.Diagram.NetworkTopology.PSObject.Properties.Name | Should -Contain 'Dpi'
            $JsonConfig.Diagram.NetworkTopology.PSObject.Properties.Name | Should -Contain 'Columns'
        }

        # Options.ShowIdentities has one key per section that can report identities, named after its InfoLevel key
        It 'Options.ShowIdentities.<Section>, which the code reads, is in the configuration' -ForEach $script:ShowIdentityReadCases {
            $JsonConfig.Options.ShowIdentities.PSObject.Properties.Name | Should -Contain $Section
        }

        It 'Options.ShowIdentities.<Section> matches an InfoLevel key' -ForEach $script:ShowIdentitySettingCases {
            $JsonConfig.InfoLevel.PSObject.Properties.Name | Should -Contain $Section
        }

        It 'Options.ShowIdentities.<Section> is read by the code' -ForEach $script:ShowIdentitySettingCases {
            @($ReadBy).Count | Should -BeGreaterThan 0 -Because "no function reads Options.ShowIdentities.$Section"
        }

        # Reports get shared widely, so a new configuration file hides identities until a user turns them on
        It 'Options.ShowIdentities.<Section> is false by default' -ForEach $script:ShowIdentitySettingCases {
            $Value | Should -BeOfType [bool]
            $Value | Should -BeFalse
        }

        It 'InfoLevel Policy should be a complex object with Assignments, Definitions and Exemptions' {
            $JsonConfig.InfoLevel.Policy | Should -Not -BeNullOrEmpty
            $JsonConfig.InfoLevel.Policy.PSObject.Properties.Name | Should -Contain 'Assignments'
            $JsonConfig.InfoLevel.Policy.PSObject.Properties.Name | Should -Contain 'Definitions'
            $JsonConfig.InfoLevel.Policy.PSObject.Properties.Name | Should -Contain 'Exemptions'
        }

    }

    # Checks that the values in the default configuration have the types and ranges the report expects.
    Context 'Configuration Schema Validation' {
        BeforeAll {
            $JsonConfigPath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\AsBuiltReport.Microsoft.Azure.json'
            $JsonConfig = Get-Content -Path $JsonConfigPath -Raw | ConvertFrom-Json
        }

        It 'All InfoLevel values should be valid (0-4 or complex object)' {
            $InvalidInfoLevels = @()

            foreach ($Property in $JsonConfig.InfoLevel.PSObject.Properties) {
                # Skip comment fields (fields starting with underscore)
                if ($Property.Name -match '^_') {
                    continue
                }

                $Value = $Property.Value

                # Check if it's a complex object (like Policy with Assignments/Definitions)
                if ($Value -is [PSCustomObject]) {
                    # Validate each sub-property
                    foreach ($SubProperty in $Value.PSObject.Properties) {
                        $SubValue = $SubProperty.Value
                        # Accept both Int32 and Int64 (JSON deserializes to Int64)
                        $IsValidInteger = ($SubValue -is [int] -or $SubValue -is [int64])
                        if (-not $IsValidInteger -or $SubValue -lt 0 -or $SubValue -gt 4) {
                            $InvalidInfoLevels += "$($Property.Name).$($SubProperty.Name) = $SubValue (expected 0-4)"
                        }
                    }
                } elseif ($Value -is [int] -or $Value -is [int64]) {
                    # Accept both Int32 and Int64
                    if ($Value -lt 0 -or $Value -gt 4) {
                        $InvalidInfoLevels += "$($Property.Name) = $Value (expected 0-4)"
                    }
                } else {
                    $InvalidInfoLevels += "$($Property.Name) has invalid type: $($Value.GetType().Name)"
                }
            }

            if ($InvalidInfoLevels.Count -gt 0) {
                $ErrorMessage = "Found $($InvalidInfoLevels.Count) invalid InfoLevel value(s):`n" + ($InvalidInfoLevels -join "`n")
                $InvalidInfoLevels.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

        It 'All HealthCheck values should be boolean' {
            $InvalidHealthChecks = @()

            foreach ($Section in $JsonConfig.HealthCheck.PSObject.Properties) {
                foreach ($Check in $Section.Value.PSObject.Properties) {
                    if ($Check.Value -isnot [bool]) {
                        $InvalidHealthChecks += "$($Section.Name).$($Check.Name) = $($Check.Value) (expected boolean)"
                    }
                }
            }

            if ($InvalidHealthChecks.Count -gt 0) {
                $ErrorMessage = "Found $($InvalidHealthChecks.Count) non-boolean HealthCheck value(s):`n" + ($InvalidHealthChecks -join "`n")
                $InvalidHealthChecks.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

        It 'Filter.Subscription should be an array or wildcard string' {
            # Allow either an array or a string "*" (wildcard)
            $IsValid = ($JsonConfig.Filter.Subscription -is [System.Array]) -or
                       ($JsonConfig.Filter.Subscription -is [string] -and $JsonConfig.Filter.Subscription -eq '*')

            $IsValid | Should -Be $true -Because "Filter.Subscription should be an array like ['*'] or a wildcard string '*'"
        }

        It 'Options.ShowSectionInfo should be boolean' {
            $JsonConfig.Options.ShowSectionInfo | Should -BeOfType [bool]
        }

        It 'Options.ShowTags should be boolean' {
            $JsonConfig.Options.ShowTags | Should -BeOfType [bool]
        }

        It 'Options.TagCoverageLimit should default to 10' {
            $JsonConfig.Options.TagCoverageLimit | Should -Be 10
        }

        It 'Options should no longer have diagram settings' {
            $JsonConfig.Options.PSObject.Properties.Name | Should -Not -Contain 'EnableDiagrams'
            $JsonConfig.Options.PSObject.Properties.Name | Should -Not -Contain 'DiagramTheme'
            $JsonConfig.Options.PSObject.Properties.Name | Should -Not -Contain 'DiagramDpi'
            $JsonConfig.Options.PSObject.Properties.Name | Should -Not -Contain 'DiagramColumnSize'
        }

        It 'Diagram.<Name>.Enabled should be boolean' {
            foreach ($DiagramName in $JsonConfig.Diagram.PSObject.Properties.Name) {
                $JsonConfig.Diagram.$DiagramName.Enabled | Should -BeOfType [bool] -Because "Diagram.$DiagramName.Enabled should be boolean"
            }
        }

        It 'Diagram.<Name>.Dpi should be a positive integer' {
            foreach ($DiagramName in $JsonConfig.Diagram.PSObject.Properties.Name) {
                $Dpi = $JsonConfig.Diagram.$DiagramName.Dpi
                ($Dpi -is [int] -or $Dpi -is [int64]) | Should -Be $true -Because "Diagram.$DiagramName.Dpi should be an integer"
                $Dpi | Should -BeGreaterThan 0 -Because "Diagram.$DiagramName.Dpi should be positive"
            }
        }

        It 'RoleAssignment InfoLevel structure should have Assignments and CustomRoles' {
            $JsonConfig.InfoLevel.RoleAssignment.PSObject.Properties.Name | Should -Contain 'Assignments'
            $JsonConfig.InfoLevel.RoleAssignment.PSObject.Properties.Name | Should -Contain 'CustomRoles'
        }

        It 'All SectionOrder entries should have corresponding InfoLevel sections' {
            $MissingSections = @()

            foreach ($Section in $JsonConfig.Options.SectionOrder) {
                if ($Section -notin $JsonConfig.InfoLevel.PSObject.Properties.Name) {
                    $MissingSections += $Section
                }
            }

            if ($MissingSections.Count -gt 0) {
                $ErrorMessage = "SectionOrder contains sections without InfoLevel definitions:`n" + ($MissingSections -join "`n")
                $MissingSections.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

        It 'Report.Name should not be empty' {
            $JsonConfig.Report.Name | Should -Not -BeNullOrEmpty
            $JsonConfig.Report.Name.Length | Should -BeGreaterThan 5
        }

        It 'Report.Version should be valid' {
            $JsonConfig.Report.Version | Should -Not -BeNullOrEmpty
            $JsonConfig.Report.Version | Should -Match '^\d+\.\d+$'
        }

        It 'Report boolean settings should be boolean type' {
            $JsonConfig.Report.ShowCoverPageImage | Should -BeOfType [bool]
            $JsonConfig.Report.ShowTableOfContents | Should -BeOfType [bool]
            $JsonConfig.Report.ShowHeaderFooter | Should -BeOfType [bool]
            $JsonConfig.Report.ShowTableCaptions | Should -BeOfType [bool]
        }
    }
}

Describe 'Module File Syntax and Quality' {
    # Catches syntax errors in files that may not be run by any other test.
    Context 'PowerShell Script Files' {
        It 'Should have valid PowerShell syntax in all script files' {
            $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
            $ScriptFiles = Get-ChildItem -Path $ModuleRoot -Include '*.ps1', '*.psm1' -Recurse

            foreach ($File in $ScriptFiles) {
                $FileContent = Get-Content -Path $File.FullName -Raw -ErrorAction Stop
                $Errors = $null
                $null = [System.Management.Automation.PSParser]::Tokenize($FileContent, [ref]$Errors)
                $Errors.Count | Should -Be 0 -Because "File $($File.Name) should have no syntax errors"
            }
        }
    }

    # Parses each function to find the strings it reads from $LocalizedData, then checks they are defined.
    # A missing string would otherwise show as a blank label, with no error, at report time.
    Context 'Language Files' {
        BeforeAll {
            $LanguagePath = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure\Language\en-US'
            $LocalizedData = Import-LocalizedData -BaseDirectory $LanguagePath -FileName 'MicrosoftAzure.psd1'
            $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
            $PrivateFunctions = Get-ChildItem -Path "$ModuleRoot\Src\Private" -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue
        }

        # Test that every Get-AbrAz* private function has a corresponding localization section
        It 'All Get-AbrAz* functions should have localization sections' {
            $AzFunctions = $PrivateFunctions | Where-Object { $_.BaseName -match '^Get-AbrAz' }

            foreach ($Function in $AzFunctions) {
                # Convert Get-AbrAzStorageAccount to GetAbrAzStorageAccount
                $LocalizationKey = $Function.BaseName -replace '^Get-', 'Get'
                $LocalizationKey = $LocalizationKey -replace '-', ''

                $LocalizedData.$LocalizationKey | Should -Not -BeNullOrEmpty -Because "Function $($Function.BaseName) should have localization section '$LocalizationKey'"
            }
        }

        # Test that all $LocalizedData.* references in private functions have corresponding localization strings
        It 'All $LocalizedData property references should exist in localization file' {
            $AzFunctions = $PrivateFunctions | Where-Object { $_.BaseName -match '^Get-AbrAz' }
            $MissingProperties = @()

            foreach ($Function in $AzFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw

                # Convert Get-AbrAzStorageAccount to GetAbrAzStorageAccount
                $LocalizationKey = $Function.BaseName -replace '^Get-', 'Get'
                $LocalizationKey = $LocalizationKey -replace '-', ''

                # Find all $LocalizedData.PropertyName references
                # Pattern matches: $LocalizedData.PropertyName or $LocalizedData.'PropertyName' or $LocalizedData."PropertyName"
                $Pattern = '\$LocalizedData\.([''"])?(\w+)\1'
                $Matches = [regex]::Matches($Content, $Pattern)

                if ($Matches.Count -gt 0) {
                    $LocalizationSection = $LocalizedData.$LocalizationKey

                    foreach ($Match in $Matches) {
                        $PropertyName = $Match.Groups[2].Value

                        # Skip if it's a method call or special case
                        if ($PropertyName -notmatch '^(GetEnumerator|Count|Keys|Values)$') {
                            if ([string]::IsNullOrEmpty($LocalizationSection.$PropertyName)) {
                                $MissingProperties += "Function '$($Function.BaseName)' references `$LocalizedData.$PropertyName which should exist in localization section '$LocalizationKey'"
                            }
                        }
                    }
                }
            }

            # Assert all missing properties at once
            if ($MissingProperties.Count -gt 0) {
                $ErrorMessage = "Found $($MissingProperties.Count) missing localization property reference(s):`n" + ($MissingProperties -join "`n")
                $MissingProperties.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

        # Test that all hashtable keys using $LocalizedData.* are defined
        It 'All hashtable keys using $LocalizedData should be defined' {
            $AzFunctions = $PrivateFunctions | Where-Object { $_.BaseName -match '^Get-AbrAz' }
            $MissingHashtableKeys = @()

            foreach ($Function in $AzFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw

                # Convert Get-AbrAzStorageAccount to GetAbrAzStorageAccount
                $LocalizationKey = $Function.BaseName -replace '^Get-', 'Get'
                $LocalizationKey = $LocalizationKey -replace '-', ''

                # Find all hashtable key patterns: $LocalizedData.Key = value
                # This catches cases like: $InObj[$LocalizedData.Name] = $Value
                $Pattern = '\$LocalizedData\.(\w+)\s*[=\]]'
                $Matches = [regex]::Matches($Content, $Pattern)

                if ($Matches.Count -gt 0) {
                    $LocalizationSection = $LocalizedData.$LocalizationKey

                    foreach ($Match in $Matches) {
                        $PropertyName = $Match.Groups[1].Value

                        # Skip method calls and special cases
                        if ($PropertyName -notmatch '^(GetEnumerator|Count|Keys|Values)$') {
                            if ([string]::IsNullOrEmpty($LocalizationSection.$PropertyName)) {
                                $MissingHashtableKeys += "Function '$($Function.BaseName)' uses `$LocalizedData.$PropertyName as a key which should exist in localization section '$LocalizationKey'"
                            }
                        }
                    }
                }
            }

            # Assert all missing hashtable keys at once
            if ($MissingHashtableKeys.Count -gt 0) {
                $ErrorMessage = "Found $($MissingHashtableKeys.Count) missing hashtable key localization(s):`n" + ($MissingHashtableKeys -join "`n")
                $MissingHashtableKeys.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

        # Test InvokeAsBuiltReportMicrosoftAzure localization section
        It 'Should have InvokeAsBuiltReportMicrosoftAzure localization section' {
            $LocalizedData.InvokeAsBuiltReportMicrosoftAzure | Should -Not -BeNullOrEmpty
        }

        # Test GetCountryName localization section
        It 'Should have GetCountryName localization section' {
            $LocalizedData.GetCountryName | Should -Not -BeNullOrEmpty
        }

        # Test for specific critical localization strings that are commonly used
        It 'Common localization strings should exist in main Get-AbrAz* sections' {
            $AzFunctions = $PrivateFunctions | Where-Object { $_.BaseName -match '^Get-AbrAz' }
            $CommonKeys = @('InfoLevel', 'Collecting', 'Heading', 'Name', 'ResourceGroup', 'Location')

            # Helper functions are called from main functions and don't have InfoLevel support
            # They typically have patterns like Get-AbrAzLb*, Get-AbrAzSA*, Get-AbrAzFirewallNatRule, etc.
            $HelperFunctionPatterns = @(
                'Get-AbrAzLb',              # Load Balancer sub-functions
                'Get-AbrAzSA',              # Storage Account sub-functions
                'Get-AbrAzFirewallNatRule', # Firewall NAT rules
                'Get-AbrAzFirewallNetworkRule', # Firewall Network rules
                'Get-AbrAzNetworkSecurityGroupRule', # NSG rules
                'Get-AbrAzVirtualNetworkPeering',    # VNet peering
                'Get-AbrAzVirtualNetworkSubnet',     # VNet subnet
                'Get-AbrAsrProtectedItems',          # Site Recovery items
                'Get-AbrAzAsr',                      # ASR sub-functions (policies, plans, mappings)
                'Get-AbrAzPolicy'                    # Policy sub-functions
            )

            # Collect all missing keys instead of failing on first one
            $MissingKeys = @()

            foreach ($Function in $AzFunctions) {
                # Check if this is a helper function
                $IsHelperFunction = $false
                foreach ($Pattern in $HelperFunctionPatterns) {
                    if ($Function.BaseName -match "^$Pattern") {
                        $IsHelperFunction = $true
                        break
                    }
                }

                # Skip helper functions - they don't have InfoLevel, ResourceGroup, Location
                if ($IsHelperFunction) {
                    continue
                }

                $LocalizationKey = $Function.BaseName -replace '^Get-', 'Get'
                $LocalizationKey = $LocalizationKey -replace '-', ''

                $LocalizationSection = $LocalizedData.$LocalizationKey

                if ($LocalizationSection) {
                    foreach ($Key in $CommonKeys) {
                        if ([string]::IsNullOrEmpty($LocalizationSection.$Key)) {
                            $MissingKeys += "Function '$($Function.BaseName)' missing key '$Key' in localization section '$LocalizationKey'"
                        }
                    }
                }
            }

            # Assert all missing keys at once with detailed error message
            if ($MissingKeys.Count -gt 0) {
                $ErrorMessage = "Found $($MissingKeys.Count) missing localization string(s):`n" + ($MissingKeys -join "`n")
                $MissingKeys.Count | Should -Be 0 -Because $ErrorMessage
            }
        }

    }

    # Enforces project conventions that PSScriptAnalyzer does not check.
    Context 'Code Style and Standards' {
        BeforeAll {
            $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
            $PublicFunctions = Get-ChildItem -Path "$ModuleRoot\Src\Public" -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue
            $PrivateFunctions = Get-ChildItem -Path "$ModuleRoot\Src\Private" -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue
        }

        It 'All public functions should have comment-based help' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.SYNOPSIS'
                $Content | Should -Match '\.DESCRIPTION'
            }
        }

        It 'All public functions should have CmdletBinding attribute' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\[CmdletBinding\(\)\]'
            }
        }

        It 'All private Get-AbrAz* functions should use try/catch blocks' {
            $AzFunctions = $PrivateFunctions | Where-Object { $_.BaseName -match '^Get-AbrAz' }
            foreach ($Function in $AzFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\btry\s*\{' -Because "$($Function.Name) should use try/catch for error handling"
                $Content | Should -Match '\}\s*catch\s*\{' -Because "$($Function.Name) should use try/catch for error handling"
            }
        }
    }

    # Runs PSScriptAnalyzer as a test, so its findings also fail a local Pester run.
    Context 'PSScriptAnalyzer Compliance' {
        BeforeAll {
            $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
            $SettingsPath = Join-Path -Path $PSScriptRoot -ChildPath '..\.github\workflows\PSScriptAnalyzerSettings.psd1'
        }

        It 'Should have no critical PSScriptAnalyzer violations' {
            $AnalyzerResults = Invoke-ScriptAnalyzer -Path $ModuleRoot -Recurse -Severity Error -ErrorAction SilentlyContinue

            if ($AnalyzerResults.Count -gt 0) {
                $ErrorMessages = $AnalyzerResults | ForEach-Object { "$($_.ScriptName):$($_.Line) - $($_.Message)" }
                $ErrorMessage = "Found $($AnalyzerResults.Count) critical violation(s):`n" + ($ErrorMessages -join "`n")
                $AnalyzerResults.Count | Should -Be 0 -Because $ErrorMessage
            } else {
                $AnalyzerResults.Count | Should -Be 0
            }
        }

        It 'Should have minimal PSScriptAnalyzer warnings' {
            try {
                $AnalyzerResults = Invoke-ScriptAnalyzer -Path $ModuleRoot -Settings $SettingsPath -Recurse -Severity Warning -ErrorAction SilentlyContinue
            } catch {
                $AnalyzerResults = @()
            }
            @($AnalyzerResults).Count | Should -BeLessThan 20 -Because "Module should have fewer than 20 warnings"
        }

        It 'Should pass PSScriptAnalyzer with settings file if it exists' {
            if (Test-Path $SettingsPath) {
                $AnalyzerResults = Invoke-ScriptAnalyzer -Path $ModuleRoot -Settings $SettingsPath -Recurse -ErrorAction SilentlyContinue
                $CriticalResults = $AnalyzerResults | Where-Object { $_.Severity -eq 'Error' }

                if ($CriticalResults.Count -gt 0) {
                    $ErrorMessages = $CriticalResults | ForEach-Object { "$($_.ScriptName):$($_.Line) - $($_.Message)" }
                    $ErrorMessage = "Found $($CriticalResults.Count) violation(s) with settings file:`n" + ($ErrorMessages -join "`n")
                    $CriticalResults.Count | Should -Be 0 -Because $ErrorMessage
                } else {
                    $CriticalResults.Count | Should -Be 0
                }
            } else {
                Set-ItResult -Skipped -Because "PSScriptAnalyzerSettings.psd1 not found"
            }
        }

        It 'Should not use Write-Host in functions' {
            $PublicPath = Join-Path -Path $ModuleRoot -ChildPath 'Src\Public'
            $PrivatePath = Join-Path -Path $ModuleRoot -ChildPath 'Src\Private'

            $ViolatingFiles = @()
            foreach ($Path in @($PublicPath, $PrivatePath)) {
                $Results = Invoke-ScriptAnalyzer -Path $Path -IncludeRule PSAvoidUsingWriteHost -Recurse -ErrorAction SilentlyContinue
                $ViolatingFiles += $Results
            }

            $ViolatingFiles.Count | Should -Be 0 -Because "Functions should use Write-Verbose, Write-Warning, or Write-Error instead of Write-Host"
        }
    }

    # Checks that the help for the public function is complete, not just present.
    Context 'Function Documentation Quality' {
        BeforeAll {
            $ModuleRoot = Join-Path -Path $PSScriptRoot -ChildPath '..\AsBuiltReport.Microsoft.Azure'
            $PublicFunctions = Get-ChildItem -Path "$ModuleRoot\Src\Public" -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue
        }

        It 'All public functions should have SYNOPSIS' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.SYNOPSIS' -Because "$($Function.Name) should have .SYNOPSIS documentation"
            }
        }

        It 'All public functions should have DESCRIPTION' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.DESCRIPTION' -Because "$($Function.Name) should have .DESCRIPTION documentation"
            }
        }

        It 'All public functions should have at least one EXAMPLE' {
            foreach ($Function in $PublicFunctions) {
                # Check file content directly since Get-Help requires module to be loaded
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.EXAMPLE' -Because "$($Function.Name) should have at least one .EXAMPLE section in comment-based help"
            }
        }

        It 'All public functions should have NOTES section' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.NOTES' -Because "$($Function.Name) should have .NOTES documentation"
            }
        }

        It 'All public functions should have LINK section' {
            foreach ($Function in $PublicFunctions) {
                $Content = Get-Content -Path $Function.FullName -Raw
                $Content | Should -Match '\.LINK' -Because "$($Function.Name) should have .LINK documentation"
            }
        }

        It 'Public function DESCRIPTION should be meaningful' {
            foreach ($Function in $PublicFunctions) {
                # Check file content directly since Get-Help requires module to be loaded
                $Content = Get-Content -Path $Function.FullName -Raw

                # Extract DESCRIPTION section content (allow for whitespace/newlines)
                if ($Content -match '\.DESCRIPTION\s+([\s\S]+?)(?=\s+\.(?:NOTES|PARAMETER|EXAMPLE|LINK|INPUTS|OUTPUTS)|$)') {
                    $DescriptionText = $Matches[1].Trim()
                    # Remove excessive whitespace
                    $DescriptionText = $DescriptionText -replace '\s+', ' '
                    $DescriptionText.Length | Should -BeGreaterThan 50 -Because "$($Function.Name) should have a meaningful description (>50 characters)"
                }
            }
        }
    }
}

AfterAll {
    # Clean up
    Remove-Module -Name 'AsBuiltReport.Microsoft.Azure' -Force -ErrorAction SilentlyContinue
}
