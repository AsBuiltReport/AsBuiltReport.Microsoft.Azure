# :arrows_clockwise: Microsoft Azure As Built Report Changelog

## [Unreleased]

### Added
* Add `Options.ShowIdentities`, with one true/false key for each section that can report the identities of users, groups and service principals: `AutomationAccount`, `DesktopVirtualization`, `NetAppFiles` and `UserAssignedManagedIdentity`. All are `false` by default

### Changed
* **Breaking:** Hide identities by default. With its `ShowIdentities` key `false` or missing, a section leaves out Automation Account credential usernames, the users of active Azure Virtual Desktop sessions, the NetApp Files Active Directory username, and the client and principal IDs of user assigned managed identities. Personal Azure Virtual Desktop session hosts show Assigned or Unassigned instead of the user. These sections now report only the exception type in warnings, as exception messages can quote identities. Set a section's key to `true` to show them as before

## [0.4.0] - 2026-12-04

### Added
* Add support for Virtual Network hub-spoke topology information and diagrams. The Network Topology diagram is experimental, and its layout and settings may change in a future release
* Add support for Azure Policy exemptions (`Policy.Exemptions`), including those on resource groups and resources, with a summary table at InfoLevel 1 and per-exemption detail at InfoLevel 2; `ExpiredExemptions` health check highlights exemptions that have expired
* Add `RoleAssignment` section to report role assignments and custom roles. Users, groups and service principals are never named, so assignments are shown as counts by role, principal type and scope
* Add a governance summary and tag coverage to `Subscription` at InfoLevel 2, and a list of management locks at a new InfoLevel 3; `TagCoverageLimit` option sets how many tag names are shown, or `*` for all of them
* Add support for Azure Databricks workspaces (`Databricks`), with a summary table at InfoLevel 1, per-workspace network, encryption and security settings at InfoLevel 2, and VNet peerings, private endpoint connections and the access connector at InfoLevel 3; `ProvisioningState`, `PublicNetworkAccess`, `NoPublicIp` and `VNetInjection` health checks highlight failed or less secure workspaces. Creators and identities are never reported
* Add support for Azure Container Registries (`ContainerRegistry`), with a summary table at InfoLevel 1, per-registry SKU, network access, authentication, encryption and content policy settings at InfoLevel 2, and IP rules, private endpoint connections and geo-replications at InfoLevel 3; `ProvisioningState`, `PublicNetworkAccess`, `AdminUser` and `AnonymousPull` health checks highlight failed or less secure registries. Creators and identities are never reported
* Add support for Azure NAT Gateways (`NatGateway`), with a summary table at InfoLevel 1, per-gateway SKU, idle timeout, zones and counts of public IP addresses, prefixes and subnets at InfoLevel 2, and the public IP addresses (with their values), prefixes and subnets at InfoLevel 3; `ProvisioningState`, `NoPublicIp` and `NoSubnet` health checks highlight failed or unused gateways
* Add backup policies (with schedule and retention) to `RecoveryServicesVault` at InfoLevel 2, and protected backup items (with protection state, last backup status and time, and policy) at a new InfoLevel 3; `ProtectionState` and `LastBackupStatus` health checks highlight items with a protection error or a failed last backup

### Changed
* Raise the minimum required versions to AsBuiltReport.Core 1.6.5 and AsBuiltReport.Diagram 1.0.13
* Change `Options.NvaPublishers` in the report configuration file from `["fortinet"]` to an empty list, so a new configuration file uses the built-in list of Network Virtual Appliance publishers rather than only Fortinet. An existing configuration file keeps its own list
* Apply the AsBuiltReport brand to the README, with section icons and GitHub alerts for its notes, and update the list of supported resources
* Replace the lists of one-line `Should have X function` and `InfoLevel/HealthCheck should include X` checks in `AsBuiltReport.Microsoft.Azure.Tests.ps1` with tests that loop over `$SectionFunctionMap` and the settings the code reads, and remove tests that duplicated others or could not fail because of the module
* Report policy assignments made on management groups once, in the Management Groups section (a table for each group), and show each subscription only a count of the assignments it inherits from each group, rather than repeating them under every subscription. A management group that cannot be read keeps its assignments listed under each subscription
* Include policy assignments on resource groups and resources in `Policy.Assignments`, as a count at InfoLevel 1, a compact table at InfoLevel 2, and in full at a new InfoLevel 3
* Show the name of the management group in policy assignment scopes, rather than its full path
* Extract NVA detection logic shared by `Get-AbrAzNetworkVirtualAppliance` and `Get-AbrAzNetworkTopology` into `Test-AbrAzNvaVm`
* **Breaking:** Mark the Management Group and Network Topology diagrams as experimental, and disable both by default (`Diagram.ManagementGroup.Enabled` and `Diagram.NetworkTopology.Enabled` are now `false`). The Management Group diagram was enabled by default in 0.3.0, so set `Diagram.ManagementGroup.Enabled` to `true` to keep it. Their layout and settings may change in a future release
* **Breaking:** Replace global `Options.EnableDiagrams`/`DiagramTheme`/`DiagramDpi`/`DiagramColumnSize` with a per-diagram `Diagram` JSON section (`Diagram.ManagementGroup.*`, `Diagram.NetworkTopology.*`), allowing each diagram to be independently enabled, themed, and sized
* Replace `PublicIpAddress` column with `Tier` in the Bastion summary table
* Update `actions/checkout` to v7 and `actions/upload-artifact` to v7 in `Pester.yml`, `DraftRelease.yml`, and `Release.yml` pipelines to run on Node.js 24
* Retry PowerShell module installs in `Pester.yml`, so an intermittent PowerShell Gallery download failure does not fail the pipeline
* Retry the `AsBuiltReport.Core` and `AsBuiltReport.Diagram` installs in `Release.yml`, so an intermittent PowerShell Gallery download failure does not interrupt a release
* Exclude `PSUseSingularNouns` from `PSScriptAnalyzerSettings.psd1`; `Get-AbrAsrProtectedItems` is intentionally plural
* Align the "Should have minimal PSScriptAnalyzer warnings" Pester test with `PSScriptAnalyzerSettings.psd1` so it evaluates the same rule set as the PSScriptAnalyzer workflow

### Fixed
* Fix the `Tenant` InfoLevel in the report configuration file being 0, so a new configuration file did not report the Tenant section although the README documents the default as 1. An existing configuration file keeps its own value
* Fix `NetworkVirtualAppliance` being left out of the default section order, so it was only reported when `Options.SectionOrder` was set, and treat it as having resources only in subscriptions with virtual machines
* Fix Côte d'Ivoire (`CI`) showing as a blank country name in every language, as the country was missing from the language files
* Fix `Resolve-AbrVNetIdFromSubnetId` returning a wrong ID when the resource group is named `virtualNetworks`, and not finding the virtual network in an ID with different casing
* Fix `Test-AbrAzNvaVm` failing on a VM with no tags when `Options.NvaTag` is set
* Fix the `Locks` column never showing a lock in the DDoS Protection Plan, Databricks, Firewall, Key Vault, Log Analytics Workspace, Private DNS Zone, Recovery Services Vault, Route Table, Storage Account, Virtual Network and Virtual Network Gateway sections. Locks were looked up by the locked resource's ID, but `Get-AzResourceLock` returns the lock's own ID, so they are now matched through the new `Resolve-AbrAzResourceLockMap`. Locks on a resource group or subscription are shown against the resources inside them, marked as inherited, through the new `Resolve-AbrAzResourceLockText`
* Fix `Get-AbrAzLbFrontendIpConfig` - Resolve `PublicIPAddress` to the associated public IP resource name
* Fix per-subscription sections not being reported when `Policy` or `DiagnosticSetting` were the only sections enabled
* Fix ExpressRoute, Firewall, IP Group, Key Vault, Load Balancer, Network Security Group and Virtual Machine sections being lost at InfoLevel 2 in the es-ES and fr-FR languages
* Fix `Get-AbrAzDnsPrivateResolver` - Every resolver showed the last resolver's endpoints, multiple endpoints shared one table row, and outbound endpoints showed blank IP columns, which now show the subnet
* Fix `Get-AbrAzDnsPrivateResolver` - Inbound and outbound endpoint table captions were missing the resolver name in the es-ES and fr-FR languages
* Fix `Get-AbrAzPolicyAssignment` - Policy Assignments section was missing at InfoLevel 2 in the es-ES and fr-FR languages
* Fix `Get-AbrAzPolicyAssignment` - Excluded Scopes was blank for resource groups and resources, repeated when there was more than one exclusion, and blank instead of `--` when there were none

### Removed
* Remove X/Tweet post action in `Release.yml` pipeline

## [0.3.0] - 2026-07-13

### Added
* Add InfoLevel 2 detail view for ASR protected items, showing per-VM sections with replication provider, health, state, active/target locations, test failover status, and A2A-specific RPO, last heartbeat, recovery VM size, and availability zone properties
* Add support for ASR Replication Policies (`AsrPolicy`) with summary table at InfoLevel 1 and per-policy detail at InfoLevel 2; `AppConsistentSnapshot` health check warns when app-consistent snapshot frequency is disabled
* Add support for ASR Recovery Plans (`AsrRecoveryPlan`) with summary table at InfoLevel 1 and per-plan detail at InfoLevel 2
* Add support for ASR Network Mappings (`AsrNetworkMapping`) with summary table at InfoLevel 1; `MappingState` health check warns on non-Paired mappings
* Add `StorageRedundancy`, `CrossRegionRestore`, `SoftDeleteState`, `SoftDeleteRetentionDays`, `ImmutabilityState`, and `PublicNetworkAccess` properties to Recovery Services Vault detail view
* Add `SoftDeleteEnabled`, `ImmutabilityEnabled`, and `PublicNetworkAccess` health checks to Recovery Services Vault
* Add support for Azure NetApp Files (NetApp Accounts, Capacity Pools, Volumes, Snapshot Policies, Backup Policies) with per-volume detail, Active Directory and encryption configuration, mount targets, export policy rules, and 5 health checks (pool allocation, AD join status, snapshot policy attachment, backup policy attachment, customer-managed key usage)
* Add support for Management Groups, displaying the full hierarchy with parent/child relationships and direct subscription counts
* Add optional Management Group hierarchy diagram (`Options.EnableDiagrams: true`) using the AsBuiltReport.Diagram module, showing management group nodes with subscription collections sized to fit a portrait page
* Add `Options.DiagramDpi` setting to control the raster output resolution of generated diagrams
* Add support for Private DNS Zones, including record set and virtual network link counts with per-zone detail and virtual network link sub-sections at InfoLevel 2
* Add support for Virtual Network Gateways, including gateway type, SKU, BGP settings, active-active mode, generation, and VPN connection detail at InfoLevel 2
* Add support for DDoS Protection Plans, including protected virtual network count and per-plan protected VNet detail at InfoLevel 2
* Add support for Application Gateways, including SKU, WAF mode, HTTP/2, and per-gateway HTTP listener, backend pool, and request routing rule detail at InfoLevel 2
* Add support for Data Collection Rules, including data source types, Log Analytics destination count, and per-rule destination and data flow detail at InfoLevel 2
* Add support for Public IP Addresses, including SKU, allocation method, IP version, DNS settings, availability zones, and associated resource, with unattached IP health check
* Add support for Network Watchers and NSG Flow Logs, including retention policy, traffic analytics enablement, and storage account, with health checks for watcher provisioning state and disabled flow logs
* Add support for VM Scale Sets, including VM size, instance count, orchestration mode, upgrade policy, availability zones, overprovision, single placement group, and identity
* Add support for Maintenance Configurations, including scope, visibility, maintenance window start time, expiration, duration, recurrence, and timezone
* Add support for DNS Forwarding Rulesets, including outbound endpoint associations, per-ruleset forwarding rules with target DNS servers, and virtual network links at InfoLevel 2
* Add Resource Locks reporting to Virtual Networks, Key Vaults, Recovery Services Vaults, Storage Accounts, Firewalls, Private DNS Zones, Route Tables, Virtual Network Gateways, Log Analytics Workspaces, and DDoS Protection Plans; lock name and level (CanNotDelete/ReadOnly) displayed at InfoLevel 2 and above
* Add support for User Assigned Managed Identities, displaying Client ID, Principal ID, and Tenant ID with per-identity detail at InfoLevel 2
* Add support for Automation Accounts, including account state health check and per-account Runbooks, Variables, Schedules, and Credentials sub-sections at InfoLevel 2
* Add support for Diagnostic Settings via cross-resource sweep, displaying Log Analytics workspace, storage account, and Event Hub destinations alongside enabled log category count and metrics status; settings with no log categories enabled flagged as a health check
* Add support for Network Virtual Appliances (`Get-AbrAzNetworkVirtualAppliance`)
  — identifies third-party NVAs (Palo Alto, Fortinet, Cisco, Check Point, F5, Barracuda,
  SonicWall, Juniper, Riverbed) via Marketplace image publisher with optional tag-based
  fallback (`Options.NvaTag`). InfoLevel 3 cross-references associated UDR route tables,
  matching against all NIC private IPs on the appliance as well as the frontend private
  IP of any Load Balancer fronting an NVA HA pair. Configurable publisher list via
  `Options.NvaPublishers`.

### Changed
* Update minimum Az module version requirement from 15.3.0 to 16.0.0

### Fixed
* Fix `Get-AbrAsrProtectedItems` - Remove A2A-only filter so all replication providers (HyperV2Azure, InMageAzureV2, etc.) are included in the report
* Fix `Get-AbrAsrProtectedItems` - Correct `FailoverHealth` health check direction: now highlights items where test failover has failed (Critical); new `NoTestFailover` health check warns on items with no test failover performed
* Fix empty per-subscription sections appearing in the report when all enabled resource types have no matching resources in a given subscription
* Fix `Get-AbrAsrProtectedItems` - Correct `ParagraghSummary` typo to `ParagraphSummary` in all language files, which caused the introductory paragraph to render empty
* Fix `Get-AbrAzSAShare` and `Get-AbrAzSAContainer` - Switch from data plane API (`Get-AzStorageShare`, `Get-AzStorageContainer`) to ARM management plane (`Get-AzRmStorageShare`, `Get-AzRmStorageContainer`) to resolve 403 Forbidden errors when storage account shared key access is disabled
* Fix `Get-AbrAzSAQueue` and `Get-AbrAzSATable` - Use `New-AzStorageContext -UseConnectedAccount` for OAuth-based data plane access to resolve 403 Forbidden errors when storage account shared key access is disabled
* Fix unhandled `Error while copying content to a stream` exception in `Invoke-AsBuiltReport.Microsoft.Azure` caused by `Get-AzTenant`, `Get-AzLocation`, and `Get-AzSubscription` being called without error handling after authentication; failures are now caught and reported as warnings
* Fix `Get-AbrAzLoadBalancer` - Correct `LoadBalancerImage` to `Image` in all language files; the mismatched localization key caused the Load Balancer architecture diagram to fail rendering and fall back to the `ImageError` message
* Fix `Release.yml` - Install `AsBuiltReport.Diagram` module prior to module manifest validation and publish steps; the missing required module caused the release pipeline to fail

## [0.2.0] - 2026-02-11

### Added
* Add report section order customisation
* Add language support for English (US), English (GB), French, German and Spanish
* Add support for Desktop Virtualization
* Add support for Firewall Policies
* Add support for Log Analytics Workspaces
* Add support for Private Endpoints
* Add support for token authentication methods
* Add documentation for supported authentication methods in `README.md`
* Add comprehensive Pester tests for module validation
* Add Pester workflow for automated testing across Windows, Linux, and macOS platforms
* Add Codecov integration for code coverage reporting
* Add Tests/Invoke-Tests.ps1 script for running Pester tests with code coverage support
* Add Pester tests to validate localization string consistency across all languages

### Changed
* Update minimum AsBuiltReport.Core module version from 1.5.0 to 1.6.1
* Update minimum Az module version requirement from 12.0.0 to 15.3.0
* Reorganize module structure - moved module files to AsBuiltReport.Microsoft.Azure/ subdirectory
* Update Release workflow to use windows-latest runner instead of windows-2019
* Update Bluesky post action from v0.1.0 to v0.2.0
* Update module paths in Release workflow to reflect new directory structure
* Increase stale GitHub actions workflow to 90 days
* Update broken links in `change_request.yml` and `bug_report.yml` GitHub templates

### Fixed
* Fix `Get-AbrAzDesktopVirtualization` - Add explicit `-SubscriptionId` to `Get-AzWvd*` cmdlets to resolve `SharedTokenCacheCredential` authentication errors
* Fix `Get-AbrAzDnsPrivateResolver` - Replace `Get-AzResource` call with resource group name parsed from resource ID to resolve incorrect resource group assignment with multiple DNS Private Resolvers
* Fix [#22](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/22) - Add customizable report section ordering via `SectionOrder` configuration option
* Fix [#23](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/23) - Resolve unexpected executable reference warnings during report generation
* Fix [#24](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/24) - Fix token-based authentication requiring `AccountId` via `TokenParameters`
* Fix [#24](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/24) - Fix interactive authentication (`-UseInteractiveAuth`) failing with null credential error when switch not properly passed from Core module
* Fix [#25](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/25) - Replace deprecated `Get-AzVMSize` with `Get-AzComputeResourceSku` for Az.Compute 8.x+ compatibility
* Fix [#26](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/26) - Add reporting for Azure Virtual Desktop

## [0.1.8.2] - 2024-11-15

### Fixed
* Fix issue where a report would not be generated if `Subscription` InfoLevel was set to 0

### Changed
* Change Storage Account `Minimum TLS Version` healthcheck to highlight Critical

## [0.1.8.1] - 2024-11-13

### Added
* Add support for DNS Private Resolver
* Add Tenant and Subscription InfoLevels to toggle on/off

### Changed
* Update GitHub release workflow to add post to Bluesky social platform

## [0.1.7] - 2024-10-13

### Added
* Add support for Azure Policy definitions
* Add Try/Catch blocks for improved error handling

### Fixed
* Fix issue with Azure Subscription Lookup Hashtable
* Fix issue with Azure Policy assignments (Fix [#16](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/16))

### Changed
* Performance improvements
* Update GitHub Action release workflow
* Improve reporting for Azure Tenant
* Improve reporting for Azure Policy assignments
* Improve reporting for Key Vaults
* Improve reporting for Storage Accounts
* Improve reporting for Network Security Groups

## [0.1.6] - 2023-11-14

### Added
* Add initial support for Route Tables (@howardhaooooo)

## [0.1.5] - 2023-05-24

### Added
* Add initial support for Storage Account (@rebelinux)

### Fixed
* Fix issue with Az module version check (Fix [#10](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/10))

## [0.1.4] - 2023-03-19

### Added
* Add function to check for Microsoft Azure PowerShell module
* Add `ShowSectionInfo` option to provide information about Azure resources

## [0.1.3] - 2023-03-17

### Added
* Add examples to `README.md`
* Add module information and version checks to verbose messaging
### Changed
* Further improvements to section headings & TOC structure
* Update Required Privileges information in `README.md`

### Fixed
* Fix [#4](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/4)
* Fix [#5](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/5)
* Fix [#6](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/6)

## [0.1.2] - 2023-02-23

### Changed
* Improve section heading & TOC structure
* Remove Microsoft logo from default report style due to [licensing requirements](https://www.microsoft.com/en-us/legal/intellectualproperty/trademarks)
* Change default report style font to 'Segoe Ui' to align with [Microsoft guidelines](https://learn.microsoft.com/en-us/style-guide/a-z-word-list-term-collections/f/font-font-style)
* Improve bug and feature request templates

### Fixed
* Fix [#1](https://github.com/AsBuiltReport/AsBuiltReport.Microsoft.Azure/issues/1)

## [0.1.1] - 2022-02-14

### Changed
* Performance improvements

## [0.1.0] - 2022-02-11

### Added
* Initial report release. Support for;
    * Availabity Sets
    * Bastion Hosts
    * Express Route Circuits
    * Firewalls
    * IP Groups
    * Key Vaults
    * Load Balancers
    * Policies
    * Subscriptions
    * Virtual Machines
    * Virtual Networks


