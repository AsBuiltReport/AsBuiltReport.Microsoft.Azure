# AsBuiltReport.Microsoft.Azure Tests

This directory contains Pester tests for the AsBuiltReport.Microsoft.Azure module.

## Prerequisites

Before running the tests, ensure you have the following installed:

- **PowerShell 5.1** or later (PowerShell 7+ recommended)
- **Pester 5.0** or later
- **AsBuiltReport.Core** module (version 1.6.5 or later)

### Installing Pester

```powershell
# Install the latest Pester, version 5.0 or later
Install-Module -Name Pester -MinimumVersion 5.0.0 -Force -SkipPublisherCheck
```

## Running the Tests

### Run All Tests

To run all tests in this directory:

```powershell
# From the repository root
Invoke-Pester -Path .\Tests\

# Or from within the Tests directory
Invoke-Pester
```

### Run Tests with Code Coverage

To run tests with code coverage analysis:

```powershell
$configuration = [PesterConfiguration]::Default
$configuration.Run.Path = '.\Tests\'
$configuration.CodeCoverage.Enabled = $true
$configuration.CodeCoverage.Path = '.\AsBuiltReport.Microsoft.Azure\*.ps*1', '.\AsBuiltReport.Microsoft.Azure\Src\**\*.ps1'
$configuration.Output.Verbosity = 'Detailed'

Invoke-Pester -Configuration $configuration
```

### Run Specific Test Contexts

To run specific test contexts:

```powershell
# Run only Module Manifest tests
Invoke-Pester -Path .\Tests\ -TagFilter 'Manifest'

# Run only Syntax tests
Invoke-Pester -Path .\Tests\ -FullNameFilter '*Syntax*'
```

## Test Structure

The test suite is organized into the following sections:

### AsBuiltReport.Microsoft.Azure Module Tests

1. **Module Manifest**
   - Validates module metadata (name, GUID, version, author)
   - Checks required modules and dependencies
   - Verifies exported functions
   - Validates URIs and tags

2. **Module Structure**
   - Verifies folder hierarchy (Src, Public, Private, Language)
   - Checks for required files (psm1, psd1, json)
   - Validates presence of private functions

3. **Public Functions**
   - Confirms exported functions are accessible
   - Validates that the manifest exports only `Invoke-AsBuiltReport.Microsoft.Azure`

4. **Function Parameter Validation**
   - Checks required parameters
   - Validates parameter types
   - Confirms parameter attributes

5. **Help Content**
   - Ensures comment-based help exists
   - Validates synopsis and description
   - Checks for related links

6. **Private Functions**
   - Checks that every section in `$SectionFunctionMap` has its function
   - Checks that every module function the code calls is defined, which covers the helpers

7. **JSON Configuration**
   - Validates JSON structure
   - Checks for required sections (Report, Options, Filter, InfoLevel, HealthCheck)
   - Checks that every section the code can report is in `SectionOrder` and `InfoLevel`
   - Checks that every `InfoLevel` and `HealthCheck` setting the code reads is in the configuration, and that every `HealthCheck` setting in the configuration is read by the code

   These checks loop over what the code declares, so a new report section is covered without adding a test. They stop at the configuration: they do not show that a section works.

### Module File Syntax and Quality

1. **PowerShell Script Files**
   - Validates PowerShell syntax in all .ps1 and .psm1 files
   - Uses PSParser to detect syntax errors

2. **Language Files** (Comprehensive Localization Testing)
   - Validates all localization .psd1 files are loadable
   - **Automatically tests ALL Get-AbrAz* functions have localization sections**
   - **Dynamically parses each function to find ALL $LocalizedData.* references**
   - **Verifies every referenced property exists in the localization file**
   - Tests hashtable keys using $LocalizedData are defined
   - Validates common required strings (InfoLevel, Collecting, Heading, Name, ResourceGroup, Location)
   - Checks module-wide localization sections (InvokeAsBuiltReportMicrosoftAzure, GetCountryName)

   **This comprehensive approach automatically catches missing localization strings without needing to manually add tests for each function.**

3. **Code Style and Standards**
   - Ensures comment-based help in public functions
   - Validates CmdletBinding attributes
   - Confirms try/catch error handling in private functions

### Behaviour Tests

These tests run report functions against stubbed PScribo and Az commands, so they need no Azure connection. Stubs are simple functions that return test data. They are used rather than Pester's `Mock` because `Mock` needs the command to exist, and the Az modules are not installed in CI.

Stubs only reflect what we expect Azure to return, so these tests do not replace a run against a live tenant. Each test file starts with a comment explaining what it covers.

1. **Get-AbrAzPolicyAssignment.Tests.ps1**
   - Validates the content reported at each `Policy.Assignments` InfoLevel
   - Runs in every supported language, to catch labels that break when translated
   - Validates scope and excluded scope names
   - Validates that assignments inherited from a reported management group are counted rather than listed, and stay listed for a group that was not reported

2. **Get-AbrAzPolicyManagementGroupAssignment.Tests.ps1**
   - Validates that management group assignments are reported once per group, keeping only those made directly on the group
   - Validates that each reported group is recorded for the subscription report, and that a group that cannot be read is not
   - Runs in every supported language, to catch labels that break when translated

3. **Invoke-AsBuiltReport.Microsoft.Azure.Tests.ps1**
   - Validates which subscriptions are reported for different combinations of enabled sections
   - Validates that `NetworkVirtualAppliance` is reported with the default section order, and only for subscriptions with virtual machines

4. **Get-AbrAzDnsPrivateResolver.Tests.ps1**
   - Validates that each resolver reports its own inbound and outbound endpoints, with one row per endpoint

5. **Get-AbrAzSubscription.Tests.ps1**
   - Validates the content reported at each `Subscription` InfoLevel, including the governance summary, tag coverage and lock list
   - Validates the `TagCoverageLimit` option, including `*`, missing and invalid values
   - Validates that a subscription that cannot be read shows `--` rather than counts of 0
   - Runs in every supported language, to catch labels that break when translated

6. **Get-AbrAzRoleAssignment.Tests.ps1**
   - Validates that no user, group or service principal identity appears anywhere in the output, including warnings
   - Validates the content reported at each `RoleAssignment` InfoLevel
   - Runs in every supported language, to catch labels that break when translated

7. **Get-AbrAzDatabricks.Tests.ps1**
   - Validates the content reported at each `Databricks` InfoLevel, including null optional settings
   - Validates that peerings, private endpoint connections and access connectors stay with their own workspace, including same-named workspaces in different resource groups
   - Validates that creator and principal identities appear nowhere in the output, including warnings
   - Validates the health check highlights, and tags from the Az model's `Tag` property
   - Runs in every supported language, to catch labels that break when translated

8. **Resolve-AbrAzResourceLockMap.Tests.ps1**
   - Validates that locks are mapped to the resource they are applied to, using the lock's own path as `Get-AzResourceLock` returns it
   - Validates that resource group and subscription locks are not copied to the resources inside them
   - Scans the report functions so none key locks on `$Lock.ResourceId` again

9. **Resolve-AbrAzResourceLockText.Tests.ps1**
   - Validates the Locks column text: locks on the resource, then locks inherited from its resource group and subscription, marked as inherited
   - Validates that locks on other resource groups, subscriptions and sibling resources are not shown
   - Runs in every supported language, to catch labels that break when translated

10. **Get-AbrAzNatGateway.Tests.ps1**
   - Validates the content reported at each `NatGateway` InfoLevel, including gateways with no addresses, prefixes or zones
   - Validates that subnets are matched to a gateway by its ID, including same-named gateways in different resource groups
   - Validates the health check highlights, tags and locks
   - Runs in every supported language, to catch labels that break when translated

11. **Get-AbrAzContainerRegistry.Tests.ps1**
    - Validates the content reported at each `ContainerRegistry` InfoLevel, including null optional settings and tags from the Az model's `Tag` property
    - Validates that replications are read for Premium registries only, and stay with their own registry, including same-named registries in different resource groups
    - Validates that creator and identity principals appear nowhere in the output, including warnings
    - Validates the health check highlights and locks
    - Runs in every supported language, to catch labels that break when translated

12. **HelperFunctions.Tests.ps1**
    - Validates the helpers that take an input and return an output: `Convert-DataSize`, `Get-CountryName`, `Resolve-AbrAzPolicyScopeName`, `Resolve-AbrAzRoleScopeName`, `Resolve-AbrVNetIdFromSubnetId`, `Test-AbrAzInfoLevelEnabled` and `Test-AbrAzNvaVm`
    - Needs no stubs, as the helpers make no Azure or PScribo calls. The ones that read `$reportTranslate`, `$LocalizedData` or `$AzSubscriptionLookup` from the caller have them set up in the test
    - Validates that every country code in `Get-CountryName` has a name, and the label text of `Resolve-AbrAzRoleScopeName`, in every supported language

13. **Get-AbrAzRecoveryServicesVault.Tests.ps1**
    - Validates the backup policies (InfoLevel 2) and protected items (InfoLevel 3) added to the vault section, including the schedule and retention text and missing optional properties
    - Validates that policies and items stay with their own vault, and that items are read for every workload type and only at InfoLevel 3
    - Validates the `ProtectionState` and `LastBackupStatus` health check highlights
    - Runs in every supported language, to catch labels that break when translated

### Code Scans

1. **TranslatedReportRows.Tests.ps1**
   - Scans all report functions for hardcoded property names read from translated table rows, such as `$Row.Name`, which only exist in some languages

## Continuous Integration

These tests are designed to run in CI/CD pipelines. They can be integrated with:

- **GitHub Actions**
- **Azure DevOps Pipelines**
- **AppVeyor**
- **Jenkins**

### Example GitHub Actions Workflow

```yaml
name: Pester Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v2

      - name: Install Pester
        shell: pwsh
        run: Install-Module -Name Pester -MinimumVersion 5.0.0 -Force -SkipPublisherCheck

      - name: Install AsBuiltReport.Core
        shell: pwsh
        run: Install-Module -Name AsBuiltReport.Core -MinimumVersion 1.6.5 -Force

      - name: Run Pester Tests
        shell: pwsh
        run: |
          $config = [PesterConfiguration]::Default
          $config.Run.Path = '.\Tests\'
          $config.Output.Verbosity = 'Detailed'
          Invoke-Pester -Configuration $config
```

## Troubleshooting

### Module Not Found

If you receive errors about the module not being found:

```powershell
# Ensure you're running from the correct directory
# The tests expect to be in the Tests folder with the module folder at ..\AsBuiltReport.Microsoft.Azure\
```

### Localization Tests Failing

The localization tests automatically scan ALL private functions and verify that every `$LocalizedData.*` reference has a corresponding entry in the localization file. If these tests fail:

**Example Error:**
```
Function Get-AbrAzLoadBalancer references $LocalizedData.ProvisioningState which should exist in 'GetAbrAzLoadBalancer' localization section
```

**How to Fix:**

1. **Identify the function and property**: The error message tells you which function (e.g., `Get-AbrAzLoadBalancer`) and which property (e.g., `ProvisioningState`)

2. **Open the localization file**: `Language\en-US\MicrosoftAzure.psd1`

3. **Find the corresponding section**: Convert the function name from `Get-AbrAzLoadBalancer` to `GetAbrAzLoadBalancer` (remove hyphens)

4. **Add the missing property**:
   ```powershell
   GetAbrAzLoadBalancer = ConvertFrom-StringData @'
       Name = Name
       ResourceGroup = Resource Group
       ProvisioningState = Provisioning State  # Add this line
   '@
   ```

5. **Re-run the tests** to verify the fix

**Common Issues:**
- Typo in the property name in the function code
- Forgot to add the localization string after adding a new property
- Section name doesn't match the function name (remember to remove hyphens)

### Syntax Errors

If syntax tests fail:

```powershell
# Review the specific file mentioned in the error
# Use a PowerShell-aware editor (VS Code with PowerShell extension) to identify syntax issues
```

## Contributing

When adding new features or functions to the module:

1. **Add your new Get-AbrAz* function** to `Src/Private/Report/`
2. **Add localization strings** to `Language/en-US/MicrosoftAzure.psd1`
   - Create a new section named after your function (e.g., `GetAbrAzLogAnalyticsWorkspace`)
   - Add all required properties (InfoLevel, Collecting, Heading, Name, ResourceGroup, Location, etc.)
3. **Run the tests** - The comprehensive localization tests will automatically:
   - Detect your new function
   - Parse all `$LocalizedData.*` references in your code
   - Verify all referenced properties exist in the localization file
   - **No need to manually add tests for each localization string!**
4. **Fix any failures** - If the tests fail, add the missing localization strings
5. Ensure all existing tests still pass
6. Follow the existing code patterns and naming conventions
7. Run tests locally before submitting a pull request

### Why Comprehensive Testing Matters

The comprehensive localization tests would have **automatically caught** the `ProvisioningState` and `Tier` issue in `Get-AbrAzLoadBalancer` before it reached production. This saves debugging time and ensures all localization strings are present.

## Additional Resources

- [Pester Documentation](https://pester.dev/)
- [AsBuiltReport.Core Repository](https://github.com/AsBuiltReport/AsBuiltReport.Core)
- [PowerShell Testing Best Practices](https://pester.dev/docs/usage/test-file-structure)
