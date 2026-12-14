<!-- ********** DO NOT EDIT THESE LINKS ********** -->
<p align="center">
    <a href="https://www.asbuiltreport.com/">
        <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/repo-banners/AsBuiltReport.Microsoft.Azure.png" alt="AsBuiltReport.Microsoft.Azure" width="880"></a>
</p>
<p align="center">
    <a href="https://www.powershellgallery.com/packages/AsBuiltReport.Microsoft.Azure/" alt="PowerShell Gallery Version">
        <img src="https://img.shields.io/powershellgallery/v/AsBuiltReport.Microsoft.Azure.svg?color=1F5FD0" /></a>
    <a href="https://www.powershellgallery.com/packages/AsBuiltReport.Microsoft.Azure/" alt="PS Gallery Downloads">
        <img src="https://img.shields.io/powershellgallery/dt/AsBuiltReport.Microsoft.Azure.svg?color=012456" /></a>
    <a href="https://www.powershellgallery.com/packages/AsBuiltReport.Microsoft.Azure/" alt="PS Platform">
        <img src="https://img.shields.io/powershellgallery/p/AsBuiltReport.Microsoft.Azure.svg?color=FFD02B" /></a>
</p>
<p align="center">
    <a href="https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/graphs/commit-activity" alt="GitHub Last Commit">
        <img src="https://img.shields.io/github/last-commit/AsBuiltReport/AsBuiltReport.Microsoft.Azure/master.svg" /></a>
    <a href="https://raw.githubusercontent.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/master/LICENSE" alt="GitHub License">
        <img src="https://img.shields.io/github/license/AsBuiltReport/AsBuiltReport.Microsoft.Azure.svg" /></a>
    <a href="https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/graphs/contributors" alt="GitHub Contributors">
        <img src="https://img.shields.io/github/contributors/AsBuiltReport/AsBuiltReport.Microsoft.Azure.svg?color=012456"/></a>
</p>
<p align="center">
    <a href="https://codecov.io/gh/AsBuiltReport/AsBuiltReport.Microsoft.Azure" >
    <img src="https://codecov.io/gh/AsBuiltReport/AsBuiltReport.Microsoft.Azure/graph/badge.svg?token=VGABX486CM"/>
    </a>
    <a href="https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/actions/workflows/Pester.yml" alt="Pester Tests">
        <img src="https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/workflows/Pester%20Tests/badge.svg" /></a>
</p>

<p align="center">
    <a href='https://ko-fi.com/B0B7DDGZ7' target='_blank'><img height='36' style='border:0px;height:36px;' src='https://ko-fi.com/img/githubbutton_sm.svg' border='0' alt='Want to keep alive this project? Support me on Ko-fi' /></a>
</p>
<!-- ********** DO NOT EDIT THESE LINKS ********** -->

Microsoft Azure As Built Report is a PowerShell module which works in conjunction with [AsBuiltReport.Core](https://github.com/AsBuiltReport/AsBuiltReport.Core).

[AsBuiltReport](https://github.com/AsBuiltReport/AsBuiltReport) is an open-sourced community project which utilises PowerShell to produce as-built documentation in multiple document formats for multiple vendors and technologies.

Please refer to the AsBuiltReport [website](https://www.asbuiltreport.com) for more detailed information about this project.

The Microsoft Azure As Built Report currently supports reporting for the following Azure resources;

* Application Gateways
* Automation Accounts
* Availability Sets
* Bastion Hosts
* Container Registries
* Data Collection Rules
* Databricks Workspaces
* DDoS Protection Plans
* Desktop Virtualization
* Diagnostic Settings
* DNS Forwarding Rulesets
* ExpressRoute Circuits
* Firewall Policies
* Firewalls
* IP Groups
* Key Vaults
* Load Balancers
* Log Analytics Workspaces
* Maintenance Configurations
* Management Groups
* NAT Gateways
* NetApp Files
* Network Security Groups
* Network Topology (hub-spoke diagram, experimental)
* Network Virtual Appliances
* Network Watchers
* Policies
* Private DNS Resolvers
* Private DNS Zones
* Private Endpoints
* Public IP Addresses
* Recovery Services Vaults
* Role Assignments and Custom Roles
* Route Tables
* Site Recovery
* Storage Accounts
* Subscriptions
* Tenants
* User Assigned Managed Identities
* Virtual Machine Scale Sets
* Virtual Machines
* Virtual Network Gateways
* Virtual Networks

# <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/getting-started.svg" alt="" width="28" height="28" align="top"> Getting Started
Below are the instructions on how to install, configure and generate a Microsoft Azure As Built report.

### PowerShell
This report is compatible with the following PowerShell versions;

<!-- ********** Update supported PowerShell versions ********** -->
| Windows PowerShell 5.1 |    PowerShell 7    |
|:----------------------:|:------------------:|
|   :white_check_mark:   | :white_check_mark: |

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/language-support.svg" alt="" width="24" height="24" align="top"> Language Support
<!-- ********** Update supported languages ********** -->
The Microsoft Azure As Built Report supports the following languages;

| Language     | Culture Code    |
|--------------|-----------------|
| English (US) | en-US (Default) |
| English (GB) | en-GB           |
| French       | fr-FR           |
| German       | de-DE           |
| Spanish      | es-ES           |

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/system-requirements.svg" alt="" width="24" height="24" align="top"> System Requirements
<!-- ********** Update system requirements ********** -->
PowerShell 5.1 or PowerShell 7, and the following PowerShell modules are required for generating a Microsoft Azure As Built Report.

- [Microsoft Azure PowerShell Module](https://docs.microsoft.com/en-us/powershell/azure)
- [AsBuiltReport.Microsoft.Azure Module](https://www.powershellgallery.com/packages/AsBuiltReport.Microsoft.Azure/)

### <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/required-privileges.svg" alt="" width="20" height="20" align="top"> Required Privileges
<!-- ********** Define required privileges ********** -->
<!-- ********** Try to follow best practices to define least privileges ********** -->

The Microsoft Azure As Built Report requires an Azure AD account. This report will not work with personal Azure accounts.

The least privileged roles required to generate a Microsoft Azure As Built Report are;
* Reader
* Backup Reader

> [!NOTE]
> The `RoleAssignment` section shows the type of each principal, which Azure can only return if the account can read the directory. Without this access, for example without the `Directory Readers` role, principals are counted as `Other` and a warning is logged.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/authentication.svg" alt="" width="24" height="24" align="top"> Authentication Methods

The Microsoft Azure As Built Report supports the following authentication methods to connect to Azure tenants. Choose the method that best suits your environment and security requirements.

### 1. Organizational ID (Username/Password)

Authenticate using an Azure AD organizational account with username and password credentials.

**Example:**
```powershell
$TenantId = '555fff88-777d-1234-987a-23bc67890z5'
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -Username 'admin@contoso.com' -Password 'YourPassword' `
    -Format HTML -OutputFolderPath 'C:\Reports'
```

**Using stored credentials:**
```powershell
$Creds = Get-Credential
$TenantId = '555fff88-777d-1234-987a-23bc67890z5'
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -Credential $Creds -Format HTML -OutputFolderPath 'C:\Reports'
```

### 2. Interactive Authentication (MFA/Browser-based)

Authenticate interactively via web browser, supporting Multi-Factor Authentication (MFA) and modern authentication flows.

**Example:**
```powershell
$TenantId = '555fff88-777d-1234-987a-23bc67890z5'
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -UseInteractiveAuth -Format HTML,Word -OutputFolderPath 'C:\Reports'
```

> [!NOTE]
> The `-UseInteractiveAuth` parameter has an alias `-MFA` for backwards compatibility.

### 3. Token Authentication

Authenticate using an access token obtained from Azure AD. This method requires additional parameters to be passed via the `-TokenParameters` hashtable.

**Required Parameters:**
- `AccountId`: The Azure account/UPN associated with the access token

**Example using Azure CLI:**
```powershell
# Get access token from Azure CLI
$Token = (az account get-access-token --resource https://management.azure.com --query accessToken -o tsv)
$AccountId = (az account show --query user.name -o tsv)

# Generate report using token
$TenantId = '555fff88-777d-1234-987a-23bc67890z5'
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -Token $Token -TokenParameters @{AccountId=$AccountId} `
    -Format HTML -OutputFolderPath 'C:\Reports'
```

**Example using Az PowerShell:**
```powershell
# Connect to Azure and get access token
Connect-AzAccount
$Token = (Get-AzAccessToken -ResourceUrl "https://management.azure.com").Token
$AccountId = (Get-AzContext).Account.Id

# Generate report using token
$TenantId = '555fff88-777d-1234-987a-23bc67890z5'
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -Token $Token -TokenParameters @{AccountId=$AccountId} `
    -Format HTML,Word -OutputFolderPath 'C:\Reports'
```

**Example with Managed Identity (Azure Automation/VM):**
```powershell
# Get token using managed identity
Connect-AzAccount -Identity
$Token = (Get-AzAccessToken -ResourceUrl "https://management.azure.com").Token
$TenantId = (Get-AzContext).Tenant.Id

# Generate report
New-AsBuiltReport -Report Microsoft.Azure -Target $TenantId `
    -Token $Token -TokenParameters @{AccountId='managed-identity@system'} `
    -Format HTML -OutputFolderPath 'C:\Reports'
```

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/module-installation.svg" alt="" width="24" height="24" align="top"> Module Installation

### PowerShell
<!-- ********** Add installation for any additional PowerShell module(s) ********** -->
Open a PowerShell terminal window and install each of the required modules.

> [!NOTE]
> Microsoft Az 16.0.0 or higher is required. Please ensure older Az modules have been uninstalled.

```powershell
# Install
install-module Az -Repository PSGallery -MinimumVersion 16.0.0 -Force
install-module AsBuiltReport.Microsoft.Azure -Repository PSGallery -Force

# Update
update-module Az -Force
update-module AsBuiltReport.Microsoft.Azure -Force
```

### GitHub
If you are unable to use the PowerShell Gallery, you can still install the module manually. Ensure you repeat the following steps for the [system requirements](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure#wrench-system-requirements) also.

1. Download the code package / [latest release](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/releases/latest) zip from GitHub
2. Extract the zip file
3. Copy the folder `AsBuiltReport.Microsoft.Azure` to a path that is set in `$env:PSModulePath`.
4. Open a PowerShell terminal window and unblock the downloaded files with
    ```powershell
    $path = (Get-Module -Name AsBuiltReport.Microsoft.Azure -ListAvailable).ModuleBase; Unblock-File -Path $path\*.psd1; Unblock-File -Path $path\Src\Public\*.ps1; Unblock-File -Path $path\Src\Private\*.ps1
    ```
5. Close and reopen the PowerShell terminal window.

> [!NOTE]
> You are not limited to installing the module to those example paths, you can add a new entry to the environment variable PSModulePath if you want to use another path.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/configuration.svg" alt="" width="24" height="24" align="top"> Configuration

The Microsoft Azure As Built Report utilises a JSON file to allow configuration of report information, options, detail and healthchecks.

> [!IMPORTANT]
> Please remember to generate a new report JSON configuration file after each module update to ensure the report functions correctly.

A Microsoft Azure report configuration file can be generated by executing the following command;
```powershell
New-AsBuiltReportConfig -Report Microsoft.Azure -FolderPath <User specified folder> -Filename <Optional>
```

Executing this command will copy the default Microsoft Azure report JSON configuration to a user specified folder.

All report settings can then be configured via the JSON file.

The following provides information of how to configure each schema within the report's JSON file.

<!-- ********** DO NOT CHANGE THE REPORT SCHEMA SETTINGS ********** -->
### Report
The **Report** schema provides configuration of the Microsoft Azure report information.

| Sub-Schema          | Setting      | Default                         | Description                                                                                            |
|---------------------|--------------|---------------------------------|--------------------------------------------------------------------------------------------------------|
| Name                | User defined | Microsoft Azure As Built Report | The name of the As Built Report                                                                        |
| Version             | User defined | 1.0                             | The report version                                                                                     |
| Status              | User defined | Released                        | The report release status                                                                              |
| Language            | User defined | en-US                           | The default report language. This can be customised if the report module provides multilingual support |
| ShowCoverPageImage  | true / false | true                            | Toggle to enable/disable the display of the cover page image                                           |
| ShowTableOfContents | true / false | true                            | Toggle to enable/disable table of contents                                                             |
| ShowHeaderFooter    | true / false | true                            | Toggle to enable/disable document headers & footers                                                    |
| ShowTableCaptions   | true / false | true                            | Toggle to enable/disable table captions/numbering                                                      |

### Options
The **Options** schema allows certain options within the report to be toggled on or off.

| Sub-Schema      | Setting                       | Default       | Description                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
|-----------------|-------------------------------|---------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| ShowSectionInfo | true / false                  | true          | Toggle to enable/disable information relating to Azure resources within each section.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ShowTags        | true / false                  | true          | Toggle to enable/disable the display of Azure resource tags.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| TagCoverageLimit | Whole number above 0, or `"*"` | 10 | Sets how many of the most used tag names are shown in the `Subscription` tag coverage table, which is reported when the `Subscription` [InfoLevel](#infolevel) is configured to 2 or higher. Use `"*"` to show all tag names. Omit the setting to use the default.  |
| NvaPublishers   | Array of Marketplace publisher ID strings | Built-in list of 10 vendors | Overrides the list of Azure Marketplace VM image publisher IDs used to identify Network Virtual Appliances (NVAs). Omit or provide an empty array to use the default list: `paloaltonetworks`, `fortinet`, `cisco`, `checkpoint`, `f5-networks`, `barracudanetworks`, `sonicwall-inc`, `juniper-networks`, `viptela`, `riverbed`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| NvaTag          | `key` or `key=value`          | (none)        | Identifies additional NVAs by resource tag as a fallback to Marketplace publisher detection. Specifying `key` alone matches any VM with that tag present; specifying `key=value` requires an exact value match.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| ShowIdentities  | Object of section names, each true / false | All false | Shows or hides the identities of users, groups and service principals, one key per section: `AutomationAccount` (credential usernames), `DesktopVirtualization` (assigned users of personal session hosts, and users of active sessions), `NetAppFiles` (the Active Directory connection's username) and `UserAssignedManagedIdentity` (client and principal IDs). Identities are hidden for a section unless its key is `true`, including when the key or the whole setting is missing. Reports are often shared widely, so turn on only the sections that need them. |
| SectionOrder    | Array of section name strings | Default order | Controls the order in which per-subscription resource sections appear in the report. Omit the setting or provide an empty array to use the default order. Any section name omitted from the array will not be rendered, regardless of its [InfoLevel](#infolevel) setting. Valid section names: `ApplicationGateway`, `AsrNetworkMapping`, `AsrPolicy`, `AsrRecoveryPlan`, `AutomationAccount`, `AvailabilitySet`, `Bastion`, `ContainerRegistry`, `DataCollectionRule`, `Databricks`, `DdosProtectionPlan`, `DesktopVirtualization`, `DiagnosticSetting`, `DnsForwardingRuleset`, `DnsPrivateResolver`, `ExpressRoute`, `Firewall`, `FirewallPolicy`, `IpGroup`, `KeyVault`, `LoadBalancer`, `LogAnalyticsWorkspace`, `MaintenanceConfiguration`, `NatGateway`, `NetAppFiles`, `NetworkSecurityGroup`, `NetworkVirtualAppliance`, `NetworkWatcher`, `Policy`, `PrivateDnsZone`, `PrivateEndpoint`, `PublicIpAddress`, `RecoveryServicesVault`, `RoleAssignment`, `RouteTable`, `SiteRecovery`, `StorageAccount`, `UserAssignedManagedIdentity`, `VirtualMachine`, `VirtualNetwork`, `VirtualNetworkGateway`, `VmScaleSet`. |

> [!NOTE]
> Reporting of tags is not currently available on all Azure resources. Tags will only be displayed for Azure resources when the relevant section [InfoLevel](#infolevel) is configured to 2 or higher.

### Filter
The **Filter** schema allows report content to be filtered to specific Azure subscriptions within a tenant.

| Sub-Schema   | Setting      | Default | Description                                                                                                                                                                   |
|--------------|--------------|---------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Subscription | User defined | *       | Filters report content to specific Azure subscription IDs within a tenant. <br>Specifying an asterisk (*) will generate a report for all Azure subscriptions within a tenant. |

#### Example 1: Generate a report for all Azure subscriptions within a tenant.
```json
"Filter": {
    "Subscription": ["*"]
},
```

#### Example 2: Filter report content to specific Azure subscription IDs within a tenant.
```json
"Filter": {
    "Subscription": ["555fff88-777d-1234-987a-23bc67890z5","666dfg67-654h-1234-984f-08kb67834y8"]
},
```

<!-- ********** Add/Remove the number of InfoLevels as required ********** -->
### InfoLevel
The **InfoLevel** schema allows configuration of each section of the report at a granular level. The following sections can be set.

There are 5 levels (0-4) of detail granularity for each section as follows;

| Setting | InfoLevel         | Description                                                                                         |
|:-------:|-------------------|-----------------------------------------------------------------------------------------------------|
|    0    | Disabled          | Does not collect or display any information                                                         |
|    1    | Enabled / Summary | Provides summarised information for a collection of objects                                         |
|    2    | Detailed          | Provides detailed information for individual objects                                                |
|    3    | Adv Detailed      | Provides detailed information for individual objects, as well as information for associated objects |
|    4    | Comprehensive     | Provides comprehensive information for individual objects, such as advanced configuration settings  |

The table below outlines the default and maximum **InfoLevel** settings for each section.

| Sub-Schema                  | Default Setting | Maximum Setting |
|-----------------------------|:---------------:|:---------------:|
| ApplicationGateway          |        1        |        2        |
| AsrNetworkMapping           |        1        |        2        |
| AsrPolicy                   |        1        |        2        |
| AsrRecoveryPlan             |        1        |        2        |
| AutomationAccount           |        1        |        2        |
| AvailabilitySet             |        1        |        1        |
| Bastion                     |        1        |        2        |
| ContainerRegistry           |        1        |        3        |
| DataCollectionRule          |        1        |        2        |
| Databricks                  |        1        |        3        |
| DdosProtectionPlan          |        1        |        2        |
| DesktopVirtualization       |        1        |        4        |
| DiagnosticSetting           |        1        |        2        |
| DnsForwardingRuleset        |        1        |        2        |
| DnsPrivateResolver          |        1        |        2        |
| ExpressRoute                |        1        |        2        |
| Firewall                    |        1        |        3        |
| FirewallPolicy              |        1        |        4        |
| IpGroup                     |        1        |        2        |
| KeyVault                    |        1        |        2        |
| LoadBalancer                |        1        |        2        |
| LogAnalyticsWorkspace       |        1        |        2        |
| MaintenanceConfiguration    |        1        |        2        |
| ManagementGroup             |        1        |        1        |
| NatGateway                  |        1        |        3        |
| NetAppFiles                 |        1        |        4        |
| NetworkSecurityGroup        |        1        |        2        |
| NetworkTopology             |        1        |        1        |
| NetworkVirtualAppliance     |        1        |        3        |
| NetworkWatcher              |        1        |        2        |
| Policy > Assignments        |        1        |        3        |
| Policy > Definitions        |        0        |        1        |
| Policy > Exemptions         |        1        |        2        |
| PrivateDnsZone              |        1        |        2        |
| PrivateEndpoint             |        2        |        2        |
| PublicIpAddress             |        1        |        2        |
| RecoveryServicesVault       |        1        |        3        |
| RoleAssignment > Assignments |       1        |        3        |
| RoleAssignment > CustomRoles |       1        |        2        |
| RouteTable                  |        1        |        3        |
| SiteRecovery                |        1        |        2        |
| StorageAccount              |        1        |        2        |
| Subscription                |        1        |        3        |
| Tenant                      |        1        |        1        |
| UserAssignedManagedIdentity |        1        |        2        |
| VirtualMachine              |        1        |        2        |
| VirtualNetwork              |        1        |        2        |
| VirtualNetworkGateway       |        1        |        2        |
| VmScaleSet                  |        1        |        2        |

> [!NOTE]
> Policy assignments on resource groups and resources can be numerous, so `Policy > Assignments` reports them as a count at InfoLevel 1, as a compact table at InfoLevel 2, and in full at InfoLevel 3. Assignments made on a management group are inherited by every subscription below it, so they are reported once under Management Groups (when `ManagementGroup` and `Policy > Assignments` are enabled), and each subscription shows only a count of what it inherits from each group. If a management group cannot be read, its assignments stay listed under each subscription. `Policy > Exemptions` lists exemptions at every scope from InfoLevel 1. Exemptions are not reported if the `Exemptions` key is missing from an existing report configuration file, so add it to include them.

> [!NOTE]
> `Subscription` lists the subscriptions at InfoLevel 1. InfoLevel 2 adds a governance summary for each subscription (resource groups, resources, percentage of resources tagged, and locks) and the most used tag names across the reported subscriptions (10 by default, set by `TagCoverageLimit` in [Options](#options)). InfoLevel 3 adds a list of management locks. InfoLevel 2 and above list every resource in every subscription, which can take longer in large environments.

> [!NOTE]
> `RoleAssignment` never names users, groups or service principals, so assignments are shown as counts. `RoleAssignment > Assignments` reports the number of assignments by role and principal type at InfoLevel 1. InfoLevel 2 adds a table by role, principal type and scope for root, management group and subscription scopes, with a count of the assignments on resource groups and resources. InfoLevel 3 includes those assignments in the table. Each subscription includes the assignments it inherits, so an assignment on a management group is shown for every subscription beneath it. `RoleAssignment > CustomRoles` summarizes custom roles at InfoLevel 1, and lists their permissions at InfoLevel 2. An existing report configuration file needs the `RoleAssignment` key under `InfoLevel`, and in `SectionOrder` if it sets one, to include this section.

> [!NOTE]
> A subscription's section is only reported if the subscription contains a resource for at least one enabled section. `Policy`, `RoleAssignment` and `DiagnosticSetting` have no resource to check, so if they are the only sections enabled, every subscription is reported. If they are enabled alongside other sections, a subscription with no resources for those other sections is not reported, even if policies apply to it.

> [!NOTE]
> `NetworkTopology` collects its own Virtual Network, peering, Gateway, Firewall, and Network Virtual Appliance data independently of the `VirtualNetwork`, `VirtualNetworkGateway`, `Firewall`, and `NetworkVirtualAppliance` `InfoLevel` settings — only `NetworkTopology` itself controls whether the diagram is collected and rendered, so a hub is never misclassified as a spoke, or the diagram omitted entirely, just because another section is disabled or set to a lower level elsewhere in the report.

### Diagram
The **Diagram** schema allows each generated diagram to be independently enabled and configured. Requires the [AsBuiltReport.Diagram](https://github.com/AsBuiltReport/AsBuiltReport.Diagram) module.

> [!WARNING]
> The Management Group and Network Topology diagrams are experimental. Their layout, appearance and settings may change in a future release. Both are disabled by default, so set `Diagram.ManagementGroup.Enabled` or `Diagram.NetworkTopology.Enabled` to `true` to try them. An existing report configuration file that has these settings keeps its own values.

| Sub-Schema     | Setting       | Default | Description                                                                                                                                              |
|----------------|---------------|---------|-------------------------------------------------------------------------------------------------------------------------------------------------------------|
| ManagementGroup.Enabled  | true / false  | false   | Toggle to enable/disable the Management Group hierarchy diagram.                                                                                          |
| ManagementGroup.Theme    | White / Black | White   | Sets the colour theme for the Management Group diagram.                                                                                                   |
| ManagementGroup.Dpi      | 72 - 600      | 600     | Sets the raster output resolution (dots per inch) for the Management Group diagram. Requires [AsBuiltReport.Diagram](https://github.com/AsBuiltReport/AsBuiltReport.Diagram) 1.0.8 or later. |
| NetworkTopology.Enabled  | true / false  | false   | Toggle to enable/disable the Network Topology diagram.                                                                                                    |
| NetworkTopology.Theme    | White / Black | White   | Sets the colour theme for the Network Topology diagram.                                                                                                   |
| NetworkTopology.Dpi      | 72 - 600      | 600     | Sets the raster output resolution (dots per inch) for the Network Topology diagram. Requires [AsBuiltReport.Diagram](https://github.com/AsBuiltReport/AsBuiltReport.Diagram) 1.0.8 or later. |
| NetworkTopology.Columns  | Integer, 1 or higher | 4 | Sets the number of columns used to wrap the spoke grid, keeping the diagram compact when a hub has many spokes.                                          |

### Healthcheck
The **Healthcheck** schema is used to toggle health checks on or off.

#### ApplicationGateway
The **ApplicationGateway** schema is used to configure health checks for Azure Application Gateways.

| Sub-Schema        | Setting      | Default | Description                                                     | Highlight                                                                                 |
|-------------------|--------------|---------|-----------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Application Gateways in a failed provisioning state  | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| OperationalState  | true / false | true    | Highlights Application Gateways that are not in a Running state | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Gateway is not in Running state      |

#### AsrNetworkMapping
The **AsrNetworkMapping** schema is used to configure health checks for Azure Site Recovery Network Mappings.

| Sub-Schema   | Setting      | Default | Description                                                    | Highlight                                                                          |
|--------------|--------------|---------|----------------------------------------------------------------|------------------------------------------------------------------------------------|
| MappingState | true / false | true    | Highlights ASR network mappings that are not in a Paired state | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Network mapping is not Paired |

#### AsrPolicy
The **AsrPolicy** schema is used to configure health checks for Azure Site Recovery Replication Policies.

| Sub-Schema            | Setting      | Default | Description                                                                                    | Highlight                                                                                  |
|-----------------------|--------------|---------|------------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------|
| AppConsistentSnapshot | true / false | true    | Highlights replication policies where app-consistent snapshot frequency is disabled (set to 0) | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) App-consistent snapshots are disabled |

#### AutomationAccount
The **AutomationAccount** schema is used to configure health checks for Azure Automation Accounts.

| Sub-Schema | Setting      | Default | Description                                                   | Highlight                                                                                 |
|------------|--------------|---------|---------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| State      | true / false | true    | Highlights Automation Accounts not in an Ok operational state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### Bastion
The **Bastion** schema is used to configure health checks for Azure Bastion.

| Sub-Schema        | Setting      | Default | Description                                                 | Highlight                                                                                 |
|-------------------|--------------|---------|-------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Bastion instances in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### ContainerRegistry
The **ContainerRegistry** schema is used to configure health checks for Azure Container Registries.

| Sub-Schema          | Setting      | Default | Description                                                    | Highlight                                                                                                                                                      |
|---------------------|--------------|---------|----------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| ProvisioningState   | true / false | true    | Highlights registries which are in a critical state            | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state             |
| PublicNetworkAccess | true / false | true    | Highlights registries which have public network access enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access is enabled                 |
| AdminUser           | true / false | true    | Highlights registries which have the admin user enabled        | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Admin user is enabled, which allows shared-password access |
| AnonymousPull       | true / false | true    | Highlights registries which allow anonymous pull               | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Anonymous pull is enabled                        |

#### DataCollectionRule
The **DataCollectionRule** schema is used to configure health checks for Azure Data Collection Rules.

| Sub-Schema        | Setting      | Default | Description                                                     | Highlight                                                                                 |
|-------------------|--------------|---------|-----------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Data Collection Rules in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### Databricks
The **Databricks** schema is used to configure health checks for Azure Databricks workspaces.

| Sub-Schema          | Setting      | Default | Description                                                                 | Highlight |
|---------------------|--------------|---------|-----------------------------------------------------------------------------|-----------|
| ProvisioningState   | true / false | true    | Highlights workspaces that are not in a succeeded provisioning state        | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| PublicNetworkAccess | true / false | true    | Highlights workspaces that allow public network access                      | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access is enabled |
| NoPublicIp          | true / false | true    | Highlights workspaces where secure cluster connectivity (no public IP) is disabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Cluster nodes have public IP addresses |
| VNetInjection       | true / false | true    | Highlights workspaces that are not deployed into a customer-managed virtual network | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Workspace is not VNet injected |

#### DdosProtectionPlan
The **DdosProtectionPlan** schema is used to configure health checks for Azure DDoS Protection Plans.

| Sub-Schema        | Setting      | Default | Description                                                     | Highlight                                                                                 |
|-------------------|--------------|---------|-----------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights DDoS Protection Plans in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### DesktopVirtualization
The **DesktopVirtualization** schema is used to configure health checks for Azure Virtual Desktop.

| Sub-Schema         | Setting      | Default | Description                                                                   | Highlight                                                                                     |
|--------------------|--------------|---------|-------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------|
| SessionHostHealth  | true / false | true    | Highlights session hosts not in Available status or with failed health checks | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Session host is unavailable or unhealthy |
| DrainMode          | true / false | true    | Highlights session hosts with drain mode enabled (not accepting new sessions) | ![Info](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/E3F5FC.svg) Session host is in drain mode               |
| RegistrationExpiry | true / false | true    | Highlights host pools with expired registration tokens                        | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Registration token has expired           |
| NoSessionHosts     | true / false | true    | Warns when a host pool has no session hosts configured                        | Displays warning message in report                                                            |
| HostPoolCapacity   | true / false | true    | Warns when a host pool is at maximum session capacity                         | Displays warning message in report                                                            |

#### DiagnosticSetting
The **DiagnosticSetting** schema is used to configure health checks for Azure Diagnostic Settings.

| Sub-Schema    | Setting      | Default | Description                                                   | Highlight                                                                          |
|---------------|--------------|---------|---------------------------------------------------------------|------------------------------------------------------------------------------------|
| NoLogsEnabled | true / false | true    | Highlights Diagnostic Settings with no log categories enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) No log categories are enabled |

#### DnsForwardingRuleset
The **DnsForwardingRuleset** schema is used to configure health checks for Azure DNS Forwarding Rulesets.

| Sub-Schema          | Setting      | Default | Description                                                       | Highlight                                                                                 |
|---------------------|--------------|---------|-------------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState   | true / false | true    | Highlights DNS Forwarding Rulesets in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| ForwardingRuleState | true / false | true    | Highlights forwarding rules that are not in an Enabled state      | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Forwarding rule is not enabled       |

#### DnsPrivateResolver
The **DnsPrivateResolver** schema is used to configure health checks for Azure DNS Private Resolver.

| Sub-Schema        | Setting      | Default | Description                                                     | Highlight                                                                                  |
|-------------------|--------------|---------|-----------------------------------------------------------------|--------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights DNS Private Resolvers in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state  |
| CurrentState      | true / false | true    | Highlights DNS Private Resolvers not in a Connected state       | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) DNS Private Resolver is not Connected |

#### ExpressRoute
The **ExpressRoute** schema is used to configure health checks for Azure ExpressRoute.

| Sub-Schema    | Setting      | Default | Description                                         | Highlight                                                                              |
|---------------|--------------|---------|-----------------------------------------------------|----------------------------------------------------------------------------------------|
| CircuitStatus | true / false | true    | Highlights ExpressRoute circuits which are disabled | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) ExpressRoute circuit is disabled |

#### Firewall
The **Firewall** schema is used to configure health checks for Azure Firewall.

| Sub-Schema        | Setting      | Default | Description                                         | Highlight                                                                                 |
|-------------------|--------------|---------|-----------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Firewalls in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### FirewallPolicy
The **FirewallPolicy** schema is used to configure health checks for Azure Firewall Policy.

| Sub-Schema        | Setting      | Default | Description                                                    | Highlight                                                                                 |
|-------------------|--------------|---------|----------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Firewall Policies in a failed provisioning state    | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| ThreatIntelMode   | true / false | true    | Highlights Firewall Policies with Threat Intelligence disabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Threat Intelligence is disabled      |

#### IpGroup
The **IpGroup** schema is used to configure health checks for Azure IP Groups.

| Sub-Schema        | Setting      | Default | Description                                         | Highlight                                                                                 |
|-------------------|--------------|---------|-----------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights IP Groups in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### KeyVault
The **KeyVault** schema is used to configure health checks for Azure Key Vault.

| Sub-Schema          | Setting      | Default | Description                                              | Highlight                                                                             |
|---------------------|--------------|---------|----------------------------------------------------------|---------------------------------------------------------------------------------------|
| SoftDelete          | true / false | true    | Highlights Key Vaults without soft delete enabled        | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Soft delete is disabled         |
| PurgeProtection     | true / false | true    | Highlights Key Vaults without purge protection enabled   | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Purge protection is disabled     |
| PublicNetworkAccess | true / false | true    | Highlights Key Vaults with public network access enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access is enabled |
| RBACAuthorization   | true / false | true    | Highlights Key Vaults without RBAC authorization enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) RBAC authorization is disabled   |

#### LoadBalancer
The **LoadBalancer** schema is used to configure health checks for Azure Load Balancer.

| Sub-Schema        | Setting      | Default | Description                                              | Highlight                                                                                 |
|-------------------|--------------|---------|----------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Load Balancers in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### LogAnalyticsWorkspace
The **LogAnalyticsWorkspace** schema is used to configure health checks for Azure Log Analytics Workspace.

| Sub-Schema                      | Setting      | Default | Description                                                                  | Highlight                                                                                           |
|---------------------------------|--------------|---------|------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------|
| ProvisioningState               | true / false | true    | Highlights workspaces which are in a critical state                          | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state           |
| PublicNetworkAccessForIngestion | true / false | true    | Highlights workspaces which have public network access enabled for ingestion | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access for ingestion is enabled |
| PublicNetworkAccessForQuery     | true / false | true    | Highlights workspaces which have public network access enabled for query     | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access for query is enabled     |

#### NatGateway
The **NatGateway** schema is used to configure health checks for Azure NAT Gateways.

| Sub-Schema        | Setting      | Default | Description                                                    | Highlight                                                                                                                                         |
|-------------------|--------------|---------|----------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights NAT Gateways which are in a critical state          | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| NoPublicIp        | true / false | true    | Highlights NAT Gateways with no public IP address or prefix    | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) NAT Gateway has no public IP address or prefix |
| NoSubnet          | true / false | true    | Highlights NAT Gateways that are not associated with a subnet  | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) NAT Gateway is not associated with a subnet |

#### NetAppFiles
The **NetAppFiles** schema is used to configure health checks for Azure NetApp Files.

| Sub-Schema         | Setting      | Default | Description                                                                        | Highlight                                                                                    |
|--------------------|--------------|---------|------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------|
| PoolCapacity       | true / false | true    | Highlights capacity pools where the sum of volume quotas exceeds 85% of pool size  | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Capacity pool is nearly fully allocated |
| AdHealth           | true / false | true    | Highlights NetApp Accounts with Active Directory configurations not in InUse state | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Active Directory join is unhealthy      |
| SnapshotPolicy     | true / false | true    | Highlights volumes with no snapshot policy attached                                | ![Info](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/E3F5FC.svg) Volume has no snapshot policy              |
| BackupProtection   | true / false | true    | Highlights volumes with no backup policy attached                                  | ![Info](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/E3F5FC.svg) Volume has no backup protection            |
| CustomerManagedKey | true / false | true    | Highlights NetApp Accounts using platform-managed encryption keys                  | ![Info](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/E3F5FC.svg) Account is not using customer-managed keys |

#### NetworkSecurityGroup
The **NetworkSecurityGroup** schema is used to configure health checks for Azure Network Security Groups.

| Sub-Schema            | Setting      | Default | Description                                                                           | Highlight                                                                                      |
|-----------------------|--------------|---------|---------------------------------------------------------------------------------------|------------------------------------------------------------------------------------------------|
| ProvisioningState     | true / false | true    | Highlights NSGs in a failed provisioning state                                        | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state      |
| OverlyPermissiveRules | true / false | true    | Highlights NSG rules with overly permissive source addresses (*, 0.0.0.0/0, Internet) | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Rule has overly permissive source address |

#### NetworkVirtualAppliance
The **NetworkVirtualAppliance** schema is used to configure health checks for Azure Network Virtual Appliances.

| Sub-Schema | Setting      | Default | Description                                | Highlight                                                                             |
|------------|--------------|---------|---------------------------------------------|----------------------------------------------------------------------------------------|
| Status     | true / false | true    | Highlights Network Virtual Appliances that are deallocated | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) NVA is in a deallocated state |

#### NetworkWatcher
The **NetworkWatcher** schema is used to configure health checks for Azure Network Watchers.

| Sub-Schema        | Setting      | Default | Description                                                | Highlight                                                                                 |
|-------------------|--------------|---------|------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Network Watchers in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| FlowLogEnabled    | true / false | true    | Highlights NSG Flow Logs that are not enabled              | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Flow log is not enabled              |

#### Policy
The **Policy** schema is used to configure health checks for Azure Policy.

| Sub-Schema        | Setting      | Default | Description                                    | Highlight                                                                       |
|-------------------|--------------|---------|------------------------------------------------|---------------------------------------------------------------------------------|
| ExpiredExemptions | true / false | true    | Highlights policy exemptions that have expired | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Policy exemption has expired |

#### PrivateDnsZone
The **PrivateDnsZone** schema is used to configure health checks for Azure Private DNS Zones.

| Sub-Schema          | Setting      | Default | Description                                                           | Highlight                                                                                 |
|---------------------|--------------|---------|-----------------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState   | true / false | true    | Highlights Private DNS Zones in a failed provisioning state           | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| VirtualNetworkLinks | true / false | true    | Highlights Private DNS Zones with no virtual network links configured | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) No virtual network links configured  |

#### PrivateEndpoint
The **PrivateEndpoint** schema is used to configure health checks for Azure Private Endpoints.

| Sub-Schema        | Setting      | Default | Description                                                      | Highlight                                                                                 |
|-------------------|--------------|---------|------------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Private Endpoints in a failed provisioning state      | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| ConnectionStatus  | true / false | true    | Highlights Private Endpoints with connection status not Approved | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Connection is not Approved          |

#### PublicIpAddress
The **PublicIpAddress** schema is used to configure health checks for Azure Public IP Addresses.

| Sub-Schema        | Setting      | Default | Description                                                                       | Highlight                                                                                           |
|-------------------|--------------|---------|-----------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Public IP Addresses in a failed provisioning state                     | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state           |
| Unattached        | true / false | true    | Highlights Public IP Addresses not associated with any resource (potential waste) | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) IP address is not associated with any resource |

#### RecoveryServicesVault
The **RecoveryServicesVault** schema is used to configure health checks for Azure Recovery Services Vault.

| Sub-Schema                    | Setting      | Default | Description                                                        | Highlight                                                                                          |
|-------------------------------|--------------|---------|--------------------------------------------------------------------|----------------------------------------------------------------------------------------------------|
| ProvisioningState             | true / false | true    | Highlights Recovery Services Vaults in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state          |
| PrivateEndpointStateForBackup | true / false | true    | Highlights vaults without private endpoints configured for backup  | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Private endpoint for backup is not configured |
| SoftDeleteEnabled             | true / false | true    | Highlights vaults where soft delete is disabled                    | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Soft delete is disabled                       |
| ImmutabilityEnabled           | true / false | true    | Highlights vaults where immutability is not enabled                | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Vault immutability is not enabled             |
| PublicNetworkAccess           | true / false | true    | Highlights vaults with public network access enabled               | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access is enabled              |
| ProtectionState               | true / false | true    | Highlights protected items with a protection error (InfoLevel 3)   | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Item has a protection error                  |
| LastBackupStatus              | true / false | true    | Highlights protected items whose last backup failed (InfoLevel 3)  | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Last backup failed                           |

#### RouteTable
The **RouteTable** schema is used to configure health checks for Azure Route Tables.

| Sub-Schema        | Setting      | Default | Description                                            | Highlight                                                                                 |
|-------------------|--------------|---------|--------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Route Tables in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

#### SiteRecovery
The **SiteRecovery** schema is used to configure health checks for Azure Site Recovery protected items.

| Sub-Schema        | Setting      | Default | Description                                                                  | Highlight                                                                                                       |
|-------------------|--------------|---------|------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------------------------|
| ReplicationHealth | true / false | true    | Highlights replicated items which are in a critical replication health state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Replication health is in a critical state                 |
| FailoverHealth    | true / false | true    | Highlights replicated items where the last test failover has failed          | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Test failover has failed                                  |
| NoTestFailover    | true / false | true    | Highlights replicated items where no test failover has ever been performed   | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) No test failover has been performed on the replicated item |

#### StorageAccount
The **StorageAccount** schema is used to configure health checks for Azure Storage Account.

| Sub-Schema              | Setting      | Default | Description                                                               | Highlight                                                                                  |
|-------------------------|--------------|---------|---------------------------------------------------------------------------|--------------------------------------------------------------------------------------------|
| ProvisioningState       | true / false | true    | Highlights storage accounts which are in a critical state                 | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state  |
| StorageAccountKeyAccess | true / false | true    | Highlights storage accounts which have storage account key access enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Storage account key access is enabled |
| SecureTransfer          | true / false | true    | Highlights storage accounts which do not have secure transfer enabled     | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Secure transfer is disabled           |
| BlobAnonymousAccess     | true / false | true    | Highlights storage accounts which have Blob anonymous read access enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Anonymous read access is enabled      |
| PublicNetworkAccess     | true / false | true    | Highlights storage accounts which have public network access enabled      | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Public network access is enabled      |
| MinimumTlsVersion       | true / false | true    | Highlights storage accounts which have TLS 1.0 or TLS 1.1 configured      | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) TLS version 1.0 or 1.1 configured     |

#### VirtualMachine
The **VirtualMachine** schema is used to configure health checks for Azure Virtual Machines.

| Sub-Schema      | Setting      | Default | Description                                                                             | Highlight                                                                                                                                                                                               |
|-----------------|--------------|---------|-----------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| Status          | true / false | true    | Highlights VMs which are not in a running state                                         | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) VM is in a deallocated state                                                                                                                       |
| DiskEncryption  | true / false | true    | Highlights VMs which do not have disk encryption enabled                                | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Disk encryption is disabled                                                                                                                        |
| BootDiagnostics | true / false | true    | Highlights VMs which do not have boot diagnostics enabled with a custom storage account | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Boot diagnostics is disabled <br> ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Boot diagnostics is enabled with a managed storage account |
| BackupEnabled   | true / false | true    | Highlights VMs which do not have Azure Backup enabled                                   | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Backup is disabled                                                                                                                                 |

#### VirtualNetwork
The **VirtualNetwork** schema is used to configure health checks for Azure Virtual Networks.

| Sub-Schema        | Setting      | Default | Description                                                  | Highlight                                                                                 |
|-------------------|--------------|---------|--------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Virtual Networks in a failed provisioning state   | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| DnsServers        | true / false | true    | Highlights Virtual Networks using default Azure-provided DNS | ![Info](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/E3F5FC.svg) Using default Azure-provided DNS        |

#### VirtualNetworkGateway
The **VirtualNetworkGateway** schema is used to configure health checks for Azure Virtual Network Gateways.

| Sub-Schema        | Setting      | Default | Description                                                        | Highlight                                                                                 |
|-------------------|--------------|---------|--------------------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights Virtual Network Gateways in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |
| ConnectionStatus  | true / false | true    | Highlights VPN connections that are not Connected (InfoLevel 2+)   | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Connection is not in Connected state |

#### VmScaleSet
The **VmScaleSet** schema is used to configure health checks for Azure Virtual Machine Scale Sets.

| Sub-Schema        | Setting      | Default | Description                                             | Highlight                                                                                 |
|-------------------|--------------|---------|---------------------------------------------------------|-------------------------------------------------------------------------------------------|
| ProvisioningState | true / false | true    | Highlights VM Scale Sets in a failed provisioning state | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Provisioning is in a critical state |

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/examples.svg" alt="" width="24" height="24" align="top"> Examples
<!-- ********** Add some examples. Use other AsBuiltReport modules as a guide. ********** -->

```powershell
# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using 3rd party authentication. Export report to HTML & DOCX formats. Use default report style. Append timestamp to report filename. Save reports to 'C:\Users\Tim\Documents'
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -UseInteractiveAuth -Format Html,Word -OutputFolderPath 'C:\Users\Tim\Documents' -Timestamp

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using specified credentials and report configuration file. Export report to Text, HTML & DOCX formats. Use default report style. Save reports to 'C:\Users\Tim\Documents'. Display verbose messages to the console.
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Username 'tim@acme.com' -Password 'MyP@ssw0rd!' -Format Text,Html,Word -OutputFolderPath 'C:\Users\Tim\Documents' -ReportConfigFilePath 'C:\Users\Tim\AsBuiltReport\AsBuiltReport.Microsoft.Azure.json' -Verbose

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using stored credentials. Export report to HTML & Text formats. Use default report style. Highlight environment issues within the report. Save reports to 'C:\Users\Tim\Documents'.
PS C:\> $Creds = Get-Credential
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Credential $Creds -Format Html,Text -OutputFolderPath 'C:\Users\Tim\Documents' -EnableHealthCheck

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using specified credentials. Report exports to WORD format by default. Apply custom style to the report. Reports are saved to the user profile folder by default.
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Username 'joe@acme.com' -Password 'MyP@ssw0rd!' -StyleFilePath 'C:\Scripts\Styles\MyCustomStyle.ps1'

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using specified credentials. Report exports to WORD format by default. Generate report in Spanish. Reports are saved to the user profile folder by default.
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Username 'joe@acme.com' -Password 'MyP@ssw0rd!' -ReportLanguage es-ES

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using Entra ID authentication. Export report to HTML & DOCX formats. Use default report style. Reports are saved to the user profile folder by default. Attach and send reports via e-mail.
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -UseInteractiveAuth -Format Html,Word -OutputFolderPath 'C:\Users\Tim\Documents' -SendEmail

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using token authentication. Obtain token from Azure CLI and pass AccountId via TokenParameters. Export report to HTML format. Reports are saved to 'C:\Users\Tim\Documents'.
PS C:\> $Token = (az account get-access-token --resource https://management.azure.com --query accessToken -o tsv)
PS C:\> $AccountId = (az account show --query user.name -o tsv)
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Token $Token -TokenParameters @{AccountId=$AccountId} -Format Html -OutputFolderPath 'C:\Users\Tim\Documents'

# Generate a Microsoft Azure As Built Report for Tenant ID '555fff88-777d-1234-987a-23bc67890z5' using token authentication with Az PowerShell. Enable health checks and append timestamp to filename. Export to Word & HTML formats.
PS C:\> Connect-AzAccount
PS C:\> $Token = (Get-AzAccessToken -ResourceUrl "https://management.azure.com").Token
PS C:\> $AccountId = (Get-AzContext).Account.Id
PS C:\> New-AsBuiltReport -Report Microsoft.Azure -Target '555fff88-777d-1234-987a-23bc67890z5' -Token $Token -TokenParameters @{AccountId=$AccountId} -Format Html,Word -OutputFolderPath 'C:\Users\Tim\Documents' -Timestamp -EnableHealthCheck
```
