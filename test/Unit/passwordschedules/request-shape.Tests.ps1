# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$partitionLookup = @{ Route = 'GET AssetPartitions'; Query = @{ filter = "Name ieq 'Unix Servers'"; fields = 'Id,Name' }; Response = @(@{ Id = 3; Name = 'Unix Servers' }) }

$rule = @{
    Id = 5; IsSystemOwned = $false; AssetPartitionId = 3; AssetPartitionName = 'Unix Servers'
    CreatedDate = '2026-01-05T10:00:00Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
    Name = 'Strong Rule'; Description = 'Strong passwords'; MaxCharacters = 16; MinCharacters = 10
    AllowUppercaseCharacters = $true; MinUppercaseCharacters = 1; InvalidUppercaseCharacters = @('O'); MaxConsecutiveUppercaseCharacters = 0
    AllowLowercaseCharacters = $true; MinLowercaseCharacters = 1; InvalidLowercaseCharacters = @(); MaxConsecutiveLowercaseCharacters = 0
    AllowNumericCharacters = $true; MinNumericCharacters = 1; InvalidNumericCharacters = @('0'); MaxConsecutiveNumericCharacters = 0
    AllowNonAlphaNumericCharacters = $true; MinNonAlphaNumericCharacters = 1; NonAlphaNumericRestrictionType = 'Exclude'
    AllowedNonAlphaNumericCharacters = @(); InvalidNonAlphaNumericCharacters = @('"'); MaxConsecutiveNonAlphaNumericCharacters = 0
    AllowedFirstCharacterType = 'All'; AllowedLastCharacterType = 'All'; MaxConsecutiveAlphabeticCharacters = 0
    MaxConsecutiveAlphaNumericCharacters = 0; RepeatedCharacterRestriction = 'NoConsecutiveRepeatedCharacters'
}
$ruleEdited = $rule.Clone()
$ruleEdited.Description = 'Longer passwords'
$ruleEdited.MinCharacters = 12
$ruleEdited.AllowNonAlphaNumericCharacters = $false
$ruleEdited.MaxConsecutiveNumericCharacters = 2
$ruleEdited.InvalidLowercaseCharacters = @('l')
$ruleEdited.AllowedLastCharacterType = 'Alphabetic'
$ruleInclude = $rule.Clone()
$ruleInclude.AllowedNonAlphaNumericCharacters = @('@', '#', '$')
$ruleInclude.NonAlphaNumericRestrictionType = 'Include'
$ruleInclude.RepeatedCharacterRestriction = 'NoRepeatedCharacters'
$ruleRenamed = $rule.Clone()
$ruleRenamed.Name = 'Renamed Rule'
$ruleCopied = $rule.Clone()
$ruleCopied.Id = 0
$ruleCopied.Name = 'Copy of Rule'

$scheduleFields = @{
    CreatedDate = '2026-01-05T10:00:00Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
    ScheduleType = 'Daily'; TimeZoneId = 'UTC'; TimeZoneDisplayName = '(UTC) Coordinated Universal Time'; RepeatInterval = 1
    RepeatMonthlyScheduleType = $null; RepeatWeekOfMonth = $null; RepeatDayOfWeek = $null; RepeatDayOfMonth = $null
    RepeatDaysOfWeek = @(); TimeOfDayType = 'Instant'; StartHour = 22; StartMinute = 30; TimeOfDayIntervals = @()
}
$checkSchedule = $scheduleFields.Clone()
$checkSchedule.Id = 42
$checkSchedule.Name = 'Nightly Check'
$checkSchedule.Description = 'Checks every night'
$checkSchedule.AssetPartitionId = 3
$checkSchedule.AssetPartitionName = 'Unix Servers'
$checkSchedule.ResetPasswordOnMismatch = $false
$checkSchedule.NotifyOwnersOnMismatch = $true
$checkWeekly = $checkSchedule.Clone()
$checkWeekly.ResetPasswordOnMismatch = $true
$checkWeekly.ScheduleType = 'Weekly'
$checkWeekly.TimeZoneId = 'Pacific Standard Time'
$checkWeekly.RepeatDaysOfWeek = @('Tuesday', 'Saturday')
$checkWeekly.StartHour = 23
$checkWeekly.StartMinute = 15
$checkDescribed = $checkSchedule.Clone()
$checkDescribed.Description = 'Quiet check'
$checkDescribed.NotifyOwnersOnMismatch = $false
$checkRenamed = $checkSchedule.Clone()
$checkRenamed.Name = 'Renamed Check'
$checkCopied = $checkSchedule.Clone()
$checkCopied.Id = 0
$checkCopied.Name = 'Copy of Check'

$changeSchedule = $scheduleFields.Clone()
$changeSchedule.Id = 61
$changeSchedule.Name = 'Windows Nightly'
$changeSchedule.Description = 'Changes every night'
$changeSchedule.AssetPartitionId = 3
$changeSchedule.AssetPartitionName = 'Unix Servers'
$changeSchedule.AllowPasswordChangeWhenReleased = $false
$changeSchedule.SuspendAccountWhenCheckedIn = $false
$changeSchedule.NotifyOwnersOnly = $true
$changeSchedule.RequireCurrentPassword = $false
$changeSchedule.RestartWindowsServiceOnPasswordChange = $false
$changeSchedule.UpdateWindowsServiceOnPasswordChange = $true
$changeSchedule.UpdateWindowsTasksOnPasswordChange = $false
$changeSchedule.UpdateComPlusOnPasswordChange = $false
$changeSchedule.UpdateIisPoolsOnPasswordChange = $false
$changeSchedule.RescheduleForUnscheduledPasswordUpdate = $true
$changeSchedule.CustomDependencyCommands = @()
$changeHourly = $changeSchedule.Clone()
$changeHourly.Description = 'Every eight hours'
$changeHourly.AllowPasswordChangeWhenReleased = $true
$changeHourly.NotifyOwnersOnly = $false
$changeHourly.RestartWindowsServiceOnPasswordChange = $true
$changeHourly.UpdateIisPoolsOnPasswordChange = $true
$changeHourly.ScheduleType = 'Hourly'
$changeHourly.TimeZoneId = 'Pacific Standard Time'
$changeHourly.RepeatInterval = 8
$changeHourly.StartMinute = 15
$changeMonthly = $changeSchedule.Clone()
$changeMonthly.ScheduleType = 'Monthly'
$changeMonthly.RepeatMonthlyScheduleType = 'DayOfMonth'
$changeMonthly.RepeatDayOfMonth = 15
$changeMonthly.TimeZoneId = 'Pacific Standard Time'
$changeMonthly.StartHour = 1
$changeMonthly.StartMinute = 45
$changeRenamed = $changeSchedule.Clone()
$changeRenamed.Name = 'Renamed Change'
$changeCopied = $changeSchedule.Clone()
$changeCopied.Id = 0
$changeCopied.Name = 'Copy of Change'

$newChangeDefaults = @{
    Name = 'Windows Daily'; Description = ''; AllowPasswordChangeWhenReleased = $false; RequireCurrentPassword = $false
    SuspendAccountWhenCheckedIn = $false; NotifyOwnersOnly = $false; UpdateWindowsServiceOnPasswordChange = $false
    RestartWindowsServiceOnPasswordChange = $false; UpdateIisPoolsOnPasswordChange = $false; UpdateComPlusOnPasswordChange = $false
    UpdateWindowsTasksOnPasswordChange = $false; ManagePassword = $true
}

Describe 'Password rule and schedule request shape' -ForEach @(@{
    Modules = @('passwordschedules', 'assetpartitions', 'schedules')
    Cases = @(
        @{
            Case = 'New-SafeguardAccountPasswordRule posts the default rule settings to the default partition'
            Invoke = { New-SafeguardAccountPasswordRule 'Basic Rule' }
            Requests = @(
                @{ Route = 'POST AssetPartitions/-1/PasswordRules'; Response = $rule; Body = @{
                       Name = 'Basic Rule'; Description = ''; MinCharacters = 8; MaxCharacters = 12
                       AllowUppercaseCharacters = $true; MinUppercaseCharacters = 1; AllowLowercaseCharacters = $true; MinLowercaseCharacters = 1
                       AllowNumericCharacters = $true; MinNumericCharacters = 1; AllowNonAlphaNumericCharacters = $false; MinNonAlphaNumericCharacters = 0
                       RepeatedCharacterRestriction = 'NoConsecutiveRepeatedCharacters'
                   } }
            )
        }
        @{
            Case = 'New-SafeguardAccountPasswordRule splits excluded character strings and sets the optional limits'
            Invoke = {
                New-SafeguardAccountPasswordRule -AssetPartitionId 3 'Strong Rule' -Description 'Strong passwords' -MinCharacters 10 -MaxCharacters 16 `
                    -MaxConsecutiveUppercase 2 -InvalidUppercaseChars 'O','I' -MaxConsecutiveLowercase 3 -InvalidLowercaseChars 'lo' `
                    -MaxConsecutiveNumeric 4 -InvalidNumericChars '01' -AllowSymbols $true -MinSymbols 1 -MaxConsecutiveSymbols 1 `
                    -InvalidSymbolChars '"\' -AllowedFirstCharType Alphabetic -AllowedLastCharType AlphaNumeric -MaxConsecutiveAlpha 5 `
                    -MaxConsecutiveAlphanumeric 6 -RepeatedCharRestriction AllowRepeatedCharacters
            }
            Requests = @(
                @{ Route = 'POST AssetPartitions/3/PasswordRules'; Response = $rule; Body = @{
                       Name = 'Strong Rule'; Description = 'Strong passwords'; MinCharacters = 10; MaxCharacters = 16
                       AllowUppercaseCharacters = $true; MinUppercaseCharacters = 1; MaxConsecutiveUppercaseCharacters = 2; InvalidUppercaseCharacters = @('O', 'I')
                       AllowLowercaseCharacters = $true; MinLowercaseCharacters = 1; MaxConsecutiveLowercaseCharacters = 3; InvalidLowercaseCharacters = @('l', 'o')
                       AllowNumericCharacters = $true; MinNumericCharacters = 1; MaxConsecutiveNumericCharacters = 4; InvalidNumericCharacters = @('0', '1')
                       AllowNonAlphaNumericCharacters = $true; MinNonAlphaNumericCharacters = 1; MaxConsecutiveNonAlphaNumericCharacters = 1
                       InvalidNonAlphaNumericCharacters = @('"', '\'); NonAlphaNumericRestrictionType = 'Exclude'
                       AllowedFirstCharacterType = 'Alphabetic'; AllowedLastCharacterType = 'AlphaNumeric'
                       MaxConsecutiveAlphabeticCharacters = 5; MaxConsecutiveAlphaNumericCharacters = 6; RepeatedCharacterRestriction = 'AllowRepeatedCharacters'
                   } }
            )
        }
        @{
            Case = 'New-SafeguardAccountPasswordRule resolves a partition name and includes only the allowed symbols'
            Invoke = { New-SafeguardAccountPasswordRule -AssetPartition 'Unix Servers' 'Symbol Rule' -AllowSymbols $true -MinSymbols 2 -AllowedSymbolChars '@#$' }
            Requests = @(
                $partitionLookup
                @{ Route = 'POST AssetPartitions/3/PasswordRules'; Response = $rule; Body = @{
                       Name = 'Symbol Rule'; Description = ''; MinCharacters = 8; MaxCharacters = 12
                       AllowUppercaseCharacters = $true; MinUppercaseCharacters = 1; AllowLowercaseCharacters = $true; MinLowercaseCharacters = 1
                       AllowNumericCharacters = $true; MinNumericCharacters = 1; AllowNonAlphaNumericCharacters = $true; MinNonAlphaNumericCharacters = 2
                       AllowedNonAlphaNumericCharacters = @('@', '#', '$'); NonAlphaNumericRestrictionType = 'Include'
                       RepeatedCharacterRestriction = 'NoConsecutiveRepeatedCharacters'
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardAccountPasswordRule changes only the bound settings of a rule read by ID'
            Invoke = {
                Edit-SafeguardAccountPasswordRule 5 -Description 'Longer passwords' -MinCharacters 12 -AllowSymbols $false `
                    -MaxConsecutiveNumeric 2 -InvalidLowercaseChars 'l' -AllowedLastCharType Alphabetic
            }
            Requests = @(
                @{ Route = 'GET AssetPartitions/PasswordRules/5'; Response = $rule }
                @{ Route = 'PUT AssetPartitions/3/PasswordRules/5'; Body = $ruleEdited; Response = $ruleEdited }
            )
        }
        @{
            Case = 'Edit-SafeguardAccountPasswordRule resolves a rule name in a partition and switches to included symbols'
            Invoke = { Edit-SafeguardAccountPasswordRule -AssetPartitionId 3 'Strong Rule' -AllowedSymbolChars '@#$' -RepeatedCharRestriction NoRepeatedCharacters }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/PasswordRules'; Query = @{ filter = "Name ieq 'Strong Rule'"; fields = 'Id,Name' }; Response = @(@{ Id = 5; Name = 'Strong Rule' }) }
                @{ Route = 'GET AssetPartitions/3/PasswordRules/5'; Response = $rule }
                @{ Route = 'PUT AssetPartitions/3/PasswordRules/5'; Body = $ruleInclude; Response = $ruleInclude }
            )
        }
        @{
            Case = 'Edit-SafeguardAccountPasswordRule puts a piped rule object as-is'
            Piped = $ruleEdited
            Invoke = { [pscustomobject]$Piped | Edit-SafeguardAccountPasswordRule }
            Requests = @(
                @{ Route = 'PUT AssetPartitions/3/PasswordRules/5'; Body = $ruleEdited; Response = $ruleEdited }
            )
        }
        @{
            Case = 'Remove-SafeguardAccountPasswordRule resolves a rule name in the default partition before deleting'
            Invoke = { Remove-SafeguardAccountPasswordRule 'Strong Rule' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/-1/PasswordRules'; Query = @{ filter = "Name ieq 'Strong Rule'"; fields = 'Id,Name' }; Response = @(@{ Id = 5; Name = 'Strong Rule' }) }
                @{ Route = 'DELETE AssetPartitions/-1/PasswordRules/5' }
            )
        }
        @{
            Case = 'Remove-SafeguardAccountPasswordRule confirms a rule ID in a named partition before deleting'
            Invoke = { Remove-SafeguardAccountPasswordRule -AssetPartition 'Unix Servers' 5 }
            Requests = @(
                $partitionLookup
                @{ Route = 'GET AssetPartitions/3/PasswordRules'; Query = @{ filter = 'Id eq 5 and AssetPartitionId eq 3'; fields = 'Id' }; Response = @(@{ Id = 5 }) }
                @{ Route = 'DELETE AssetPartitions/3/PasswordRules/5' }
            )
        }
        @{
            Case = 'Rename-SafeguardAccountPasswordRule puts the fetched rule with only the name changed'
            Invoke = { Rename-SafeguardAccountPasswordRule -AssetPartitionId 3 5 'Renamed Rule' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/PasswordRules'; Query = @{ filter = 'Id eq 5 and AssetPartitionId eq 3'; fields = 'Id' }; Response = @(@{ Id = 5 }) }
                @{ Route = 'GET AssetPartitions/3/PasswordRules/5'; Response = $rule }
                @{ Route = 'PUT AssetPartitions/3/PasswordRules/5'; Body = $ruleRenamed; Response = $ruleRenamed }
            )
        }
        @{
            Case = 'Copy-SafeguardAccountPasswordRule posts the fetched rule under the copy name into a named partition'
            Invoke = { Copy-SafeguardAccountPasswordRule -AssetPartition 'Unix Servers' 'Strong Rule' -CopyName 'Copy of Rule' }
            Requests = @(
                $partitionLookup
                @{ Route = 'GET AssetPartitions/3/PasswordRules'; Query = @{ filter = "Name ieq 'Strong Rule'"; fields = 'Id,Name' }; Response = @(@{ Id = 5; Name = 'Strong Rule' }) }
                @{ Route = 'GET AssetPartitions/3/PasswordRules/5'; Response = $rule }
                @{ Route = 'POST AssetPartitions/3/PasswordRules'; Body = $ruleCopied; Response = $ruleCopied }
            )
        }
        @{
            Case = 'New-SafeguardPasswordCheckSchedule without a schedule posts only the check settings to the default partition'
            Invoke = { New-SafeguardPasswordCheckSchedule 'Manual Check' }
            Requests = @(
                @{ Route = 'POST AssetPartitions/-1/CheckSchedules'; Response = $checkSchedule; Body = @{
                       Name = 'Manual Check'; Description = ''; ResetPasswordOnMismatch = $false; NotifyOwnersOnMismatch = $false
                   } }
            )
        }
        @{
            Case = 'New-SafeguardPasswordCheckSchedule with a never schedule leaves the schedule fields unset'
            Invoke = { New-SafeguardPasswordCheckSchedule -AssetPartitionId 3 'Never Check' -Schedule (New-SafeguardSchedule -Never $true) }
            Requests = @(
                @{ Route = 'POST AssetPartitions/3/CheckSchedules'; Response = $checkSchedule; Body = @{
                       Name = 'Never Check'; Description = ''; ResetPasswordOnMismatch = $false; NotifyOwnersOnMismatch = $false
                   } }
            )
        }
        @{
            Case = 'New-SafeguardPasswordCheckSchedule posts a daily schedule with the mismatch settings'
            Invoke = {
                New-SafeguardPasswordCheckSchedule -AssetPartitionId 3 'Daily Check' -Description 'Noon' -ChangePasswordOnMismatch -NotifyOwnersOnMismatch `
                    -Schedule (New-SafeguardScheduleDaily -StartTime '12:05' -TimeZone 'Pacific Standard Time')
            }
            Requests = @(
                @{ Route = 'POST AssetPartitions/3/CheckSchedules'; Response = $checkSchedule; Body = @{
                       Name = 'Daily Check'; Description = 'Noon'; ResetPasswordOnMismatch = $true; NotifyOwnersOnMismatch = $true
                       ScheduleType = 'Daily'; TimeZoneId = 'Pacific Standard Time'; RepeatInterval = 1; TimeOfDayType = 'Instant'; StartHour = 12; StartMinute = 5
                   } }
            )
        }
        @{
            Case = 'New-SafeguardPasswordCheckSchedule posts a monthly day-of-week schedule into a named partition'
            Invoke = {
                New-SafeguardPasswordCheckSchedule -AssetPartition 'Unix Servers' 'Monthly Check' `
                    -Schedule (New-SafeguardScheduleMonthlyByDayOfWeek -WeekOfMonth Last -DayOfWeekOfMonth Saturday -StartHour 1 -StartMinute 30 -TimeZone 'UTC')
            }
            Requests = @(
                $partitionLookup
                @{ Route = 'POST AssetPartitions/3/CheckSchedules'; Response = $checkSchedule; Body = @{
                       Name = 'Monthly Check'; Description = ''; ResetPasswordOnMismatch = $false; NotifyOwnersOnMismatch = $false
                       ScheduleType = 'Monthly'; TimeZoneId = 'UTC'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                       RepeatMonthlyScheduleType = 'DayOfWeekOfMonth'; RepeatWeekOfMonth = 'Last'; RepeatDayOfWeek = 'Saturday'; StartHour = 1; StartMinute = 30
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordCheckSchedule applies a weekly schedule to a schedule read by ID'
            Invoke = {
                Edit-SafeguardPasswordCheckSchedule 42 -ChangePasswordOnMismatch `
                    -Schedule (New-SafeguardScheduleWeekly -RepeatDaysOfWeek Tuesday,Saturday -StartTime '23:15' -TimeZone 'Pacific Standard Time')
            }
            Requests = @(
                @{ Route = 'GET AssetPartitions/CheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/3/CheckSchedules/42'; Body = $checkWeekly; Response = $checkWeekly }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordCheckSchedule resolves a schedule name and clears owner notification'
            Invoke = { Edit-SafeguardPasswordCheckSchedule -AssetPartitionId 3 'Nightly Check' -Description 'Quiet check' -NotifyOwnersOnMismatch:$false }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/CheckSchedules'; Query = @{ filter = "Name ieq 'Nightly Check'"; fields = 'Id,Name' }; Response = @(@{ Id = 42; Name = 'Nightly Check' }) }
                @{ Route = 'GET AssetPartitions/3/CheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/3/CheckSchedules/42'; Body = $checkDescribed; Response = $checkDescribed }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordCheckSchedule puts a piped schedule object as-is'
            Piped = $checkWeekly
            Invoke = { [pscustomobject]$Piped | Edit-SafeguardPasswordCheckSchedule }
            Requests = @(
                @{ Route = 'PUT AssetPartitions/3/CheckSchedules/42'; Body = $checkWeekly; Response = $checkWeekly }
            )
        }
        @{
            Case = 'Remove-SafeguardPasswordCheckSchedule confirms a schedule ID in the partition before deleting'
            Invoke = { Remove-SafeguardPasswordCheckSchedule -AssetPartitionId 3 42 }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/CheckSchedules'; Query = @{ filter = 'Id eq 42 and AssetPartitionId eq 3'; fields = 'Id' }; Response = @(@{ Id = 42 }) }
                @{ Route = 'DELETE AssetPartitions/3/CheckSchedules/42' }
            )
        }
        @{
            Case = 'Rename-SafeguardPasswordCheckSchedule puts the fetched schedule with only the name changed'
            Invoke = { Rename-SafeguardPasswordCheckSchedule -AssetPartitionId 3 'Nightly Check' -NewName 'Renamed Check' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/CheckSchedules'; Query = @{ filter = "Name ieq 'Nightly Check'"; fields = 'Id,Name' }; Response = @(@{ Id = 42; Name = 'Nightly Check' }) }
                @{ Route = 'GET AssetPartitions/3/CheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/3/CheckSchedules/42'; Body = $checkRenamed; Response = $checkRenamed }
            )
        }
        @{
            Case = 'Copy-SafeguardPasswordCheckSchedule posts the fetched schedule under the copy name in the default partition'
            Invoke = { Copy-SafeguardPasswordCheckSchedule 'Nightly Check' -CopyName 'Copy of Check' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/-1/CheckSchedules'; Query = @{ filter = "Name ieq 'Nightly Check'"; fields = 'Id,Name' }; Response = @(@{ Id = 42; Name = 'Nightly Check' }) }
                @{ Route = 'GET AssetPartitions/-1/CheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'POST AssetPartitions/-1/CheckSchedules'; Body = $checkCopied; Response = $checkCopied }
            )
        }
        @{
            Case = 'New-SafeguardPasswordChangeSchedule posts the default change settings to the default partition'
            Invoke = { New-SafeguardPasswordChangeSchedule 'Windows Daily' }
            Requests = @(
                @{ Route = 'POST AssetPartitions/-1/ChangeSchedules'; Body = $newChangeDefaults; Response = $changeSchedule }
            )
        }
        @{
            Case = 'New-SafeguardPasswordChangeSchedule maps every switch and a weekly schedule'
            Invoke = {
                New-SafeguardPasswordChangeSchedule -AssetPartitionId 3 'Windows Weekly' -Description 'Services too' -ChangePasswordIfInUse -RequireCurrentPassword `
                    -SuspendAccountWhenCheckedIn -ChangePasswordsManually -UpdateServices -RestartServices -UpdateIisAppPools -UpdateComPlus -UpdateTasks `
                    -Schedule (New-SafeguardScheduleWeekly -RepeatDaysOfWeek Sunday -StartHour 19 -StartMinute 0 -TimeZone 'UTC')
            }
            Requests = @(
                @{ Route = 'POST AssetPartitions/3/ChangeSchedules'; Response = $changeSchedule; Body = @{
                       Name = 'Windows Weekly'; Description = 'Services too'; AllowPasswordChangeWhenReleased = $true; RequireCurrentPassword = $true
                       SuspendAccountWhenCheckedIn = $true; NotifyOwnersOnly = $true; UpdateWindowsServiceOnPasswordChange = $true
                       RestartWindowsServiceOnPasswordChange = $true; UpdateIisPoolsOnPasswordChange = $true; UpdateComPlusOnPasswordChange = $true
                       UpdateWindowsTasksOnPasswordChange = $true; ManagePassword = $true
                       ScheduleType = 'Weekly'; TimeZoneId = 'UTC'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                       RepeatDaysOfWeek = @('Sunday'); StartHour = 19; StartMinute = 0
                   } }
            )
        }
        @{
            Case = 'New-SafeguardPasswordChangeSchedule posts a monthly day-of-month schedule into a named partition'
            Invoke = {
                New-SafeguardPasswordChangeSchedule -AssetPartition 'Unix Servers' 'Windows Daily' `
                    -Schedule (New-SafeguardScheduleMonthlyByDay -DayOfMonth 15 -StartTime '01:45' -TimeZone 'Pacific Standard Time')
            }
            Requests = @(
                $partitionLookup
                @{ Route = 'POST AssetPartitions/3/ChangeSchedules'; Response = $changeSchedule; Body = $newChangeDefaults + @{
                       ScheduleType = 'Monthly'; TimeZoneId = 'Pacific Standard Time'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                       RepeatMonthlyScheduleType = 'DayOfMonth'; RepeatDayOfMonth = 15; StartHour = 1; StartMinute = 45
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordChangeSchedule toggles the bound switches and applies an hourly schedule to a schedule read by ID'
            Invoke = {
                Edit-SafeguardPasswordChangeSchedule 61 -Description 'Every eight hours' -ChangePasswordIfInUse -ChangePasswordsManually:$false `
                    -RestartServices -UpdateIisAppPools -Schedule (New-SafeguardSchedule -Hours -ScheduleInterval 8 -StartMinute 15 -TimeZone 'Pacific Standard Time')
            }
            Requests = @(
                @{ Route = 'GET AssetPartitions/ChangeSchedules/61'; Response = $changeSchedule }
                @{ Route = 'PUT AssetPartitions/3/ChangeSchedules/61'; Body = $changeHourly; Response = $changeHourly }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordChangeSchedule resolves a schedule name in a named partition and applies a monthly schedule'
            Invoke = {
                Edit-SafeguardPasswordChangeSchedule -AssetPartition 'Unix Servers' 'Windows Nightly' `
                    -Schedule (New-SafeguardScheduleMonthlyByDay -DayOfMonth 15 -StartHour 1 -StartMinute 45 -TimeZone 'Pacific Standard Time')
            }
            Requests = @(
                $partitionLookup
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules'; Query = @{ filter = "Name ieq 'Windows Nightly'"; fields = 'Id,Name' }; Response = @(@{ Id = 61; Name = 'Windows Nightly' }) }
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules/61'; Response = $changeSchedule }
                @{ Route = 'PUT AssetPartitions/3/ChangeSchedules/61'; Body = $changeMonthly; Response = $changeMonthly }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordChangeSchedule puts a piped schedule object as-is'
            Piped = $changeHourly
            Invoke = { [pscustomobject]$Piped | Edit-SafeguardPasswordChangeSchedule }
            Requests = @(
                @{ Route = 'PUT AssetPartitions/3/ChangeSchedules/61'; Body = $changeHourly; Response = $changeHourly }
            )
        }
        @{
            Case = 'Remove-SafeguardPasswordChangeSchedule resolves a schedule name in a named partition before deleting'
            Invoke = { Remove-SafeguardPasswordChangeSchedule -AssetPartition 'Unix Servers' 'Windows Nightly' }
            Requests = @(
                $partitionLookup
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules'; Query = @{ filter = "Name ieq 'Windows Nightly'"; fields = 'Id,Name' }; Response = @(@{ Id = 61; Name = 'Windows Nightly' }) }
                @{ Route = 'DELETE AssetPartitions/3/ChangeSchedules/61' }
            )
        }
        @{
            Case = 'Rename-SafeguardPasswordChangeSchedule puts the fetched schedule with only the name changed'
            Invoke = { Rename-SafeguardPasswordChangeSchedule -AssetPartitionId 3 61 -NewName 'Renamed Change' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules'; Query = @{ filter = 'Id eq 61 and AssetPartitionId eq 3'; fields = 'Id' }; Response = @(@{ Id = 61 }) }
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules/61'; Response = $changeSchedule }
                @{ Route = 'PUT AssetPartitions/3/ChangeSchedules/61'; Body = $changeRenamed; Response = $changeRenamed }
            )
        }
        @{
            Case = 'Copy-SafeguardPasswordChangeSchedule posts the fetched schedule under the copy name'
            Invoke = { Copy-SafeguardPasswordChangeSchedule -AssetPartitionId 3 61 -CopyName 'Copy of Change' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules'; Query = @{ filter = 'Id eq 61 and AssetPartitionId eq 3'; fields = 'Id' }; Response = @(@{ Id = 61 }) }
                @{ Route = 'GET AssetPartitions/3/ChangeSchedules/61'; Response = $changeSchedule }
                @{ Route = 'POST AssetPartitions/3/ChangeSchedules'; Body = $changeCopied; Response = $changeCopied }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
