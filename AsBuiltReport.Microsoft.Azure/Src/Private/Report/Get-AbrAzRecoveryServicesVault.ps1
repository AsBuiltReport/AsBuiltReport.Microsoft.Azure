function Get-AbrAzRecoveryServicesVault {
    <#
    .SYNOPSIS
        Used by As Built Report to retrieve Azure Recovery Services Vault information
    .DESCRIPTION

    .NOTES
        Version:        0.2.0
        Author:         Tim Carman
        Twitter:        @tpcarman
        Github:         tpcarman
    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    param (
    )

    begin {
        $LocalizedData = $reportTranslate.GetAbrAzRecoveryServicesVault
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.RecoveryServicesVault)
    }

    process {
        Try {
            if ($InfoLevel.RecoveryServicesVault -gt 0) {
                $AzRsvs = Get-AzRecoveryServicesVault | Sort-Object Name
                if ($AzRsvs) {
                    Write-PscriboMessage $LocalizedData.Collecting
                    Section -Style Heading4 $LocalizedData.Heading {
                        if ($Options.ShowSectionInfo) {
                            Paragraph $LocalizedData.SectionInfo
                            BlankLine
                        }
                        $AllLocks = Get-AzResourceLock -ErrorAction SilentlyContinue
                        $LockMap = Resolve-AbrAzResourceLockMap -Lock $AllLocks

                        $AzRsvInfo = @()
                        foreach ($AzRsv in $AzRsvs) {
                            $InObj = [Ordered]@{
                                $LocalizedData.Name                                = $AzRsv.Name
                                $LocalizedData.ResourceGroup                       = $AzRsv.ResourceGroupName
                                $LocalizedData.Location                            = $AzLocationLookup."$($AzRsv.Location)"
                                $LocalizedData.Subscription                        = "$($AzSubscriptionLookup.(($AzRsv.Id).split('/')[2]))"
                                $LocalizedData.SubscriptionID                      = ($AzRsv.Id).split('/')[2]
                                $LocalizedData.ProvisioningState                   = $AzRsv.Properties.ProvisioningState
                                $LocalizedData.StorageRedundancy                   = Switch ($AzRsv.Properties.RedundancySettings.StandardTierStorageRedundancy) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.RedundancySettings.StandardTierStorageRedundancy }
                                }
                                $LocalizedData.CrossRegionRestore                  = Switch ($AzRsv.Properties.RedundancySettings.CrossRegionRestore) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.RedundancySettings.CrossRegionRestore }
                                }
                                $LocalizedData.SoftDeleteState                     = Switch ($AzRsv.Properties.SoftDeleteSettings.SoftDeleteState) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.SoftDeleteSettings.SoftDeleteState }
                                }
                                $LocalizedData.SoftDeleteRetentionDays             = Switch ($AzRsv.Properties.SoftDeleteSettings.SoftDeleteRetentionPeriodInDays) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.SoftDeleteSettings.SoftDeleteRetentionPeriodInDays }
                                }
                                $LocalizedData.ImmutabilityState                   = Switch ($AzRsv.Properties.ImmutabilitySettings.ImmutabilityState) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.ImmutabilitySettings.ImmutabilityState }
                                }
                                $LocalizedData.PublicNetworkAccess                 = Switch ($AzRsv.Properties.PublicNetworkAccess) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.PublicNetworkAccess }
                                }
                                $LocalizedData.PrivateEndpointStateForBackup       = Switch ($AzRsv.Properties.PrivateEndpointStateForBackup) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.PrivateEndpointStateForBackup }
                                }
                                $LocalizedData.PrivateEndpointStateForSiteRecovery = Switch ($AzRsv.Properties.PrivateEndpointStateForSiteRecovery) {
                                    $null   { $LocalizedData.None }
                                    default { $AzRsv.Properties.PrivateEndpointStateForSiteRecovery }
                                }
                            }
                            $InObj[$LocalizedData.Locks] = Resolve-AbrAzResourceLockText -ResourceId $AzRsv.Id -LockMap $LockMap -None $LocalizedData.None
                            $InObj[$LocalizedData.Tags] = $(
                                if ($AzRsv.Tags -and $AzRsv.Tags.Count -gt 0) {
                                    ($AzRsv.Tags.GetEnumerator() | ForEach-Object { "$($_.Key): $($_.Value)" }) -join [Environment]::NewLine
                                } else {
                                    $LocalizedData.None
                                }
                            )

                            $AzRsvInfo += [PSCustomObject]$InObj
                        }

                        if ($Healthcheck.RecoveryServicesVault.ProvisioningState) {
                            $AzRsvInfo | Where-Object { $_.$($LocalizedData.ProvisioningState) -ne 'Succeeded' } | Set-Style -Style Critical -Property $LocalizedData.ProvisioningState
                        }
                        if ($Healthcheck.RecoveryServicesVault.PrivateEndpointStateForBackup) {
                            $AzRsvInfo | Where-Object { $_.$($LocalizedData.PrivateEndpointStateForBackup) -eq $LocalizedData.None } | Set-Style -Style Warning -Property $LocalizedData.PrivateEndpointStateForBackup
                        }
                        if ($Healthcheck.RecoveryServicesVault.SoftDeleteEnabled) {
                            $AzRsvInfo | Where-Object { $_.$($LocalizedData.SoftDeleteState) -eq 'Disabled' } | Set-Style -Style Warning -Property $LocalizedData.SoftDeleteState
                        }
                        if ($Healthcheck.RecoveryServicesVault.ImmutabilityEnabled) {
                            $AzRsvInfo | Where-Object { $_.$($LocalizedData.ImmutabilityState) -eq 'Disabled' } | Set-Style -Style Warning -Property $LocalizedData.ImmutabilityState
                        }
                        if ($Healthcheck.RecoveryServicesVault.PublicNetworkAccess) {
                            $AzRsvInfo | Where-Object { $_.$($LocalizedData.PublicNetworkAccess) -eq 'Enabled' } | Set-Style -Style Warning -Property $LocalizedData.PublicNetworkAccess
                        }

                        if ($InfoLevel.RecoveryServicesVault -ge 2) {
                            Paragraph ($LocalizedData.ParagraphDetail -f $AzSubscription.Name)
                            # Rows stay in the same order as $AzRsvs, so a row's vault is found by position, not by name
                            for ($Index = 0; $Index -lt $AzRsvInfo.Count; $Index++) {
                                $AzRsv = $AzRsvInfo[$Index]
                                $AzRsvVault = $AzRsvs[$Index]
                                Section -Style NOTOCHeading5 -ExcludeFromTOC "$($AzRsv.($LocalizedData.Name))" {
                                    $TableParams = @{
                                        Name         = "$($LocalizedData.Heading) - $($AzRsv.($LocalizedData.Name))"
                                        List         = $true
                                        ColumnWidths = 40, 60
                                    }
                                    if ($Report.ShowTableCaptions) {
                                        $TableParams['Caption'] = "- $($TableParams.Name)"
                                    }
                                    $AzRsv | Table @TableParams

                                    $VaultName = $AzRsv.($LocalizedData.Name)
                                    $AzBackupPolicies = @(Get-AzRecoveryServicesBackupProtectionPolicy -VaultId $AzRsvVault.Id -ErrorAction SilentlyContinue | Where-Object { $_ } | Sort-Object Name)
                                    if ($AzBackupPolicies.Count -gt 0) {
                                        Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.BackupPolicies {
                                            $PolicyInfo = @()
                                            foreach ($AzBackupPolicy in $AzBackupPolicies) {
                                                # Schedule times are held in UTC
                                                $SchedulePolicy = $AzBackupPolicy.SchedulePolicy
                                                $RunDays = @($SchedulePolicy.ScheduleRunDays | Where-Object { $_ }) -join ', '
                                                $RunTimes = @($SchedulePolicy.ScheduleRunTimes | Where-Object { $_ } | ForEach-Object { ([datetime]$_).ToString('HH:mm') }) -join ', '
                                                $Schedule = "$($SchedulePolicy.ScheduleRunFrequency)"
                                                if ($Schedule -and $RunDays) { $Schedule += " ($RunDays)" }
                                                if ($Schedule -and $SchedulePolicy.ScheduleInterval) { $Schedule += ', ' + ($LocalizedData.ScheduleInterval -f $SchedulePolicy.ScheduleInterval) }
                                                if ($Schedule -and $RunTimes) { $Schedule += ", $RunTimes UTC" }

                                                $RetentionPolicy = $AzBackupPolicy.RetentionPolicy
                                                $RetentionLines = @()
                                                if ($RetentionPolicy.IsDailyScheduleEnabled -and $RetentionPolicy.DailySchedule.DurationCountInDays) { $RetentionLines += ($LocalizedData.RetentionDaily -f $RetentionPolicy.DailySchedule.DurationCountInDays) }
                                                if ($RetentionPolicy.IsWeeklyScheduleEnabled -and $RetentionPolicy.WeeklySchedule.DurationCountInWeeks) { $RetentionLines += ($LocalizedData.RetentionWeekly -f $RetentionPolicy.WeeklySchedule.DurationCountInWeeks) }
                                                if ($RetentionPolicy.IsMonthlyScheduleEnabled -and $RetentionPolicy.MonthlySchedule.DurationCountInMonths) { $RetentionLines += ($LocalizedData.RetentionMonthly -f $RetentionPolicy.MonthlySchedule.DurationCountInMonths) }
                                                if ($RetentionPolicy.IsYearlyScheduleEnabled -and $RetentionPolicy.YearlySchedule.DurationCountInYears) { $RetentionLines += ($LocalizedData.RetentionYearly -f $RetentionPolicy.YearlySchedule.DurationCountInYears) }
                                                if ($RetentionLines.Count -eq 0 -and $RetentionPolicy.RetentionCount) { $RetentionLines += ($LocalizedData.RetentionSimple -f $RetentionPolicy.RetentionCount, $RetentionPolicy.RetentionDurationType) }

                                                $PolicyObj = [Ordered]@{
                                                    $LocalizedData.Name         = $AzBackupPolicy.Name
                                                    $LocalizedData.WorkloadType = if ($AzBackupPolicy.WorkloadType) { "$($AzBackupPolicy.WorkloadType)" } else { $LocalizedData.None }
                                                    $LocalizedData.Schedule     = if ($Schedule) { $Schedule } else { $LocalizedData.None }
                                                    $LocalizedData.Retention    = if ($RetentionLines.Count -gt 0) { $RetentionLines -join [Environment]::NewLine } else { $LocalizedData.None }
                                                }
                                                $PolicyInfo += [PSCustomObject]$PolicyObj
                                            }
                                            $TableParams = @{
                                                Name         = "$($LocalizedData.BackupPolicies) - $VaultName"
                                                List         = $false
                                                ColumnWidths = 30, 15, 30, 25
                                            }
                                            if ($Report.ShowTableCaptions) {
                                                $TableParams['Caption'] = "- $($TableParams.Name)"
                                            }
                                            $PolicyInfo | Table @TableParams
                                        }
                                    }

                                    if ($InfoLevel.RecoveryServicesVault -ge 3) {
                                        # Each workload type is read separately, as the cmdlet needs a management type and a workload type
                                        $AzBackupItems = @()
                                        foreach ($ItemType in @(@('AzureVM', 'AzureVM'), @('AzureStorage', 'AzureFiles'), @('AzureWorkload', 'MSSQL'), @('AzureWorkload', 'SAPHanaDatabase'), @('MAB', 'FileFolder'))) {
                                            $AzBackupItems += @(Get-AzRecoveryServicesBackupItem -BackupManagementType $ItemType[0] -WorkloadType $ItemType[1] -VaultId $AzRsvVault.Id -ErrorAction SilentlyContinue | Where-Object { $_ })
                                        }
                                        if ($AzBackupItems.Count -gt 0) {
                                            Section -Style NOTOCHeading6 -ExcludeFromTOC $LocalizedData.ProtectedItems {
                                                $ItemInfo = @()
                                                foreach ($AzBackupItem in $AzBackupItems) {
                                                    # The item name is an internal identifier, so the friendly name is used where there is one
                                                    $ItemName = if ($AzBackupItem.FriendlyName) { $AzBackupItem.FriendlyName } elseif ($AzBackupItem.Name) { $AzBackupItem.Name.split(';')[-1] } else { $LocalizedData.None }
                                                    $ItemObj = [Ordered]@{
                                                        $LocalizedData.Name             = $ItemName
                                                        $LocalizedData.WorkloadType     = if ($AzBackupItem.WorkloadType) { "$($AzBackupItem.WorkloadType)" } else { $LocalizedData.None }
                                                        $LocalizedData.ProtectionState  = if ($AzBackupItem.ProtectionState) { "$($AzBackupItem.ProtectionState)" } else { $LocalizedData.None }
                                                        $LocalizedData.LastBackupStatus = if ($AzBackupItem.LastBackupStatus) { "$($AzBackupItem.LastBackupStatus)" } else { $LocalizedData.None }
                                                        $LocalizedData.LastBackupTime   = if ($AzBackupItem.LastBackupTime) { ([datetime]$AzBackupItem.LastBackupTime).ToUniversalTime().ToString('yyyy-MM-dd HH:mm') + ' UTC' } else { $LocalizedData.None }
                                                        $LocalizedData.Policy           = if ($AzBackupItem.ProtectionPolicyName) { $AzBackupItem.ProtectionPolicyName } else { $LocalizedData.None }
                                                    }
                                                    $ItemInfo += [PSCustomObject]$ItemObj
                                                }
                                                if ($Healthcheck.RecoveryServicesVault.ProtectionState) {
                                                    $ItemInfo | Where-Object { $_.$($LocalizedData.ProtectionState) -eq 'ProtectionError' } | Set-Style -Style Critical -Property $LocalizedData.ProtectionState
                                                }
                                                if ($Healthcheck.RecoveryServicesVault.LastBackupStatus) {
                                                    $ItemInfo | Where-Object { $_.$($LocalizedData.LastBackupStatus) -eq 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LastBackupStatus
                                                }
                                                $TableParams = @{
                                                    Name         = "$($LocalizedData.ProtectedItems) - $VaultName"
                                                    List         = $false
                                                    ColumnWidths = 22, 12, 16, 14, 20, 16
                                                }
                                                if ($Report.ShowTableCaptions) {
                                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                                }
                                                $ItemInfo | Sort-Object { $_.($LocalizedData.Name) } | Table @TableParams
                                            }
                                        }
                                    }
                                }
                            }
                        } else {
                            Paragraph ($LocalizedData.ParagraphSummary -f $AzSubscription.Name)
                            BlankLine
                            $TableParams = @{
                                Name         = "$($LocalizedData.TableHeadings) - $($AzSubscription.Name)"
                                List         = $false
                                Columns      = $LocalizedData.Name, $LocalizedData.ResourceGroup, $LocalizedData.Location
                                ColumnWidths = 33, 34, 33
                            }
                            if ($Report.ShowTableCaptions) {
                                $TableParams['Caption'] = "- $($TableParams.Name)"
                            }
                            $AzRsvinfo | Table @TableParams
                        }
                    }
                }
            }
        } Catch {
            Write-PScriboMessage -IsWarning $($_.Exception.Message)
        }
    }

    end {}
}
