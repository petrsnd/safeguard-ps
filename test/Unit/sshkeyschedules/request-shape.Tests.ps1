# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

function Merge-SshKeyScheduleFixture {
    [OutputType([hashtable])]
    param([hashtable]$Base, [hashtable]$Change = @{})

    $copy = @{}
    foreach ($key in $Base.Keys) { $copy[$key] = $Base[$key] }
    foreach ($key in $Change.Keys) { $copy[$key] = $Change[$key] }
    $copy
}

$scheduleFields = @{
    CreatedByUserId = 3; CreatedByUserDisplayName = 'Admin'
    ScheduleType = 'Daily'; TimeZoneId = 'UTC'; TimeZoneDisplayName = '(UTC) Coordinated Universal Time'; RepeatInterval = 1
    RepeatMonthlyScheduleType = $null; RepeatWeekOfMonth = $null; RepeatDayOfWeek = $null; RepeatDayOfMonth = $null
    RepeatDaysOfWeek = @(); TimeOfDayType = 'Instant'; StartHour = 22; StartMinute = 0; TimeOfDayIntervals = @()
}
$checkSchedule = Merge-SshKeyScheduleFixture $scheduleFields @{
    Id = 42; Name = 'Nightly Check'; Description = 'Old'; ResetSshKeyOnMismatch = $false; NotifyOwnersOnMismatch = $true
    AssetPartitionId = 7; AssetPartitionName = 'Unix'
}
$changeSchedule = Merge-SshKeyScheduleFixture $scheduleFields @{
    Id = 43; Name = 'Rotate'; Description = 'Old'; AllowSshKeyChangeWhenReleased = $false; SuspendAccountWhenCheckedIn = $true
    NotifyOwnersOnly = $false; RescheduleForUnscheduledSshKeyUpdate = $true; AssetPartitionId = 7; AssetPartitionName = 'Unix'
    GeneratedKeyLength = 2048; GeneratedKeyType = 'Rsa'; GeneratedKeyComment = 'safeguard'; CustomDependencyCommands = @()
    ScheduleType = 'Weekly'; RepeatDaysOfWeek = @('Sunday')
}
$discoverySchedule = Merge-SshKeyScheduleFixture $scheduleFields @{
    Id = 44; Name = 'Discover'; Description = 'Old'; AssetPartitionId = 7; AssetPartitionName = 'Unix'; ProfilesCount = 1; AccountsCount = 5
}
$partitionByName = @{
    Route = 'GET AssetPartitions'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Unix'" }
    Response = @(@{ Id = 7; Name = 'Unix' })
}

Describe 'SSH key schedule request shape' -ForEach @(@{
    Modules = @('sshkeyschedules', 'assetpartitions', 'schedules')
    Cases = @(
        @{
            Case = 'New-SafeguardSshKeyCheckSchedule posts a daily schedule to the default partition'
            Invoke = {
                New-SafeguardSshKeyCheckSchedule 'Noon Check' -Description 'Daily' -ChangeSshKeyOnMismatch `
                    -Schedule (New-SafeguardScheduleDaily '12:30' -TimeZone 'UTC')
            }
            Requests = @(@{ Route = 'POST AssetPartitions/-1/SshKeyCheckSchedules'; Body = @{
                Name = 'Noon Check'; Description = 'Daily'; ResetSshKeyOnMismatch = $true; NotifyOwnersOnMismatch = $false
                TimeZoneId = 'UTC'; ScheduleType = 'Daily'; RepeatInterval = 1; TimeOfDayType = 'Instant'; StartHour = 12; StartMinute = 30
            } })
        }
        @{
            Case = 'New-SafeguardSshKeyCheckSchedule without a schedule sends only the check options to the named partition'
            Invoke = { New-SafeguardSshKeyCheckSchedule -AssetPartition 'Unix' 'Manual Check' -NotifyOwnersOnMismatch }
            Requests = @(
                $partitionByName
                @{ Route = 'POST AssetPartitions/7/SshKeyCheckSchedules'; Body = @{
                    Name = 'Manual Check'; Description = ''; ResetSshKeyOnMismatch = $false; NotifyOwnersOnMismatch = $true
                } }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyCheckSchedule applies a weekly schedule and options while preserving other fields'
            Invoke = {
                Edit-SafeguardSshKeyCheckSchedule -AssetPartitionId 7 42 -Description 'Weekly' -ChangeSshKeyOnMismatch `
                    -NotifyOwnersOnMismatch:$false -Schedule (New-SafeguardScheduleWeekly -RepeatDaysOfWeek Monday,Friday -StartHour 0 -StartMinute 0 -TimeZone 'UTC')
            }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 42 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 42 }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyCheckSchedules/42'; Body = (Merge-SshKeyScheduleFixture $checkSchedule @{
                    Description = 'Weekly'; ResetSshKeyOnMismatch = $true; NotifyOwnersOnMismatch = $false
                    ScheduleType = 'Weekly'; RepeatDaysOfWeek = @('Monday', 'Friday'); StartHour = 0; StartMinute = 0
                }) }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyCheckSchedule by ID without a partition reads the global collection and puts to the object partition'
            Invoke = { Edit-SafeguardSshKeyCheckSchedule 42 -Description 'Changed' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/SshKeyCheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyCheckSchedules/42'; Body = (Merge-SshKeyScheduleFixture $checkSchedule @{ Description = 'Changed' }) }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyCheckSchedule puts a piped schedule object as-is'
            PipedSchedule = $checkSchedule
            Invoke = { [pscustomobject]$PipedSchedule | Edit-SafeguardSshKeyCheckSchedule }
            Requests = @(@{ Route = 'PUT AssetPartitions/7/SshKeyCheckSchedules/42'; Body = $checkSchedule })
        }
        @{
            Case = 'Remove-SafeguardSshKeyCheckSchedule resolves a name in the default partition and deletes it'
            Invoke = { Remove-SafeguardSshKeyCheckSchedule 'Nightly Check' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/-1/SshKeyCheckSchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Nightly Check'" }
                   Response = @(@{ Id = 42; Name = 'Nightly Check' }) }
                @{ Route = 'DELETE AssetPartitions/-1/SshKeyCheckSchedules/42' }
            )
        }
        @{
            Case = 'Rename-SafeguardSshKeyCheckSchedule puts the fetched schedule with only the name changed'
            Invoke = { Rename-SafeguardSshKeyCheckSchedule -AssetPartition 7 42 'Renamed Check' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 42 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 42 }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyCheckSchedules/42'; Body = (Merge-SshKeyScheduleFixture $checkSchedule @{ Name = 'Renamed Check' }) }
            )
        }
        @{
            Case = 'Copy-SafeguardSshKeyCheckSchedule posts the fetched schedule with a new name and zero ID'
            Invoke = { Copy-SafeguardSshKeyCheckSchedule -AssetPartitionId 7 'Nightly Check' 'Nightly Copy' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Nightly Check'" }
                   Response = @(@{ Id = 42; Name = 'Nightly Check' }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules/42'; Response = $checkSchedule }
                @{ Route = 'POST AssetPartitions/7/SshKeyCheckSchedules'; Body = (Merge-SshKeyScheduleFixture $checkSchedule @{ Id = 0; Name = 'Nightly Copy' }) }
            )
        }
        @{
            Case = 'New-SafeguardSshKeyChangeSchedule posts key generation options and a monthly day-of-week schedule'
            Invoke = {
                New-SafeguardSshKeyChangeSchedule -AssetPartitionId 7 'Monthly Rotate' -Description 'Rotate' -ChangeSshKeyIfInUse `
                    -SuspendAccountWhenCheckedIn -RescheduleForUnscheduledUpdate -GeneratedKeyType Ed25519 -GeneratedKeyLength 256 `
                    -GeneratedKeyComment 'rotated' -Schedule (New-SafeguardScheduleMonthlyByDayOfWeek -WeekOfMonth Last -DayOfWeekOfMonth Saturday `
                        -StartHour 1 -StartMinute 30 -TimeZone 'UTC')
            }
            Requests = @(@{ Route = 'POST AssetPartitions/7/SshKeyChangeSchedules'; Body = @{
                Name = 'Monthly Rotate'; Description = 'Rotate'; AllowSshKeyChangeWhenReleased = $true; SuspendAccountWhenCheckedIn = $true
                NotifyOwnersOnly = $false; RescheduleForUnscheduledSshKeyUpdate = $true
                GeneratedKeyType = 'Ed25519'; GeneratedKeyLength = 256; GeneratedKeyComment = 'rotated'
                TimeZoneId = 'UTC'; ScheduleType = 'Monthly'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                RepeatMonthlyScheduleType = 'DayOfWeekOfMonth'; RepeatWeekOfMonth = 'Last'; RepeatDayOfWeek = 'Saturday'
                StartHour = 1; StartMinute = 30
            } })
        }
        @{
            Case = 'New-SafeguardSshKeyChangeSchedule for manual changes omits unbound key generation options'
            Invoke = { New-SafeguardSshKeyChangeSchedule 'Manual Rotate' -ChangeSshKeysManually }
            Requests = @(@{ Route = 'POST AssetPartitions/-1/SshKeyChangeSchedules'; Body = @{
                Name = 'Manual Rotate'; Description = ''; AllowSshKeyChangeWhenReleased = $false; SuspendAccountWhenCheckedIn = $false
                NotifyOwnersOnly = $true; RescheduleForUnscheduledSshKeyUpdate = $false
            } })
        }
        @{
            Case = 'Edit-SafeguardSshKeyChangeSchedule by name in a named partition applies an hourly schedule and key options'
            Invoke = {
                Edit-SafeguardSshKeyChangeSchedule -AssetPartition 'Unix' 'Rotate' -ChangeSshKeyIfInUse -SuspendAccountWhenCheckedIn:$false `
                    -ChangeSshKeysManually -RescheduleForUnscheduledUpdate:$false -GeneratedKeyType Ecdsa -GeneratedKeyLength 384 `
                    -GeneratedKeyComment 'ecdsa' -Schedule (New-SafeguardSchedule -Hours -ScheduleInterval 8 -StartMinute 15 -TimeZone 'UTC')
            }
            Requests = @(
                $partitionByName
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Rotate'" }
                   Response = @(@{ Id = 43; Name = 'Rotate' }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules/43'; Response = $changeSchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyChangeSchedules/43'; Body = (Merge-SshKeyScheduleFixture $changeSchedule @{
                    AllowSshKeyChangeWhenReleased = $true; SuspendAccountWhenCheckedIn = $false; NotifyOwnersOnly = $true
                    RescheduleForUnscheduledSshKeyUpdate = $false; GeneratedKeyType = 'Ecdsa'; GeneratedKeyLength = 384; GeneratedKeyComment = 'ecdsa'
                    ScheduleType = 'Hourly'; RepeatInterval = 8; StartMinute = 15
                }) }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyChangeSchedule puts a piped schedule object to its own partition'
            PipedSchedule = (Merge-SshKeyScheduleFixture $changeSchedule @{ AssetPartitionId = 9 })
            Invoke = { [pscustomobject]$PipedSchedule | Edit-SafeguardSshKeyChangeSchedule }
            Requests = @(@{ Route = 'PUT AssetPartitions/9/SshKeyChangeSchedules/43'; Body = (Merge-SshKeyScheduleFixture $changeSchedule @{ AssetPartitionId = 9 }) })
        }
        @{
            Case = 'Remove-SafeguardSshKeyChangeSchedule confirms the ID in the selected partition before deleting'
            Invoke = { Remove-SafeguardSshKeyChangeSchedule -AssetPartitionId 7 43 }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 43 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 43 }) }
                @{ Route = 'DELETE AssetPartitions/7/SshKeyChangeSchedules/43' }
            )
        }
        @{
            Case = 'Rename-SafeguardSshKeyChangeSchedule resolves the partition and schedule by name'
            Invoke = { Rename-SafeguardSshKeyChangeSchedule -AssetPartition 'Unix' 'Rotate' 'Rotate Weekly' }
            Requests = @(
                $partitionByName
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Rotate'" }
                   Response = @(@{ Id = 43; Name = 'Rotate' }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules/43'; Response = $changeSchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyChangeSchedules/43'; Body = (Merge-SshKeyScheduleFixture $changeSchedule @{ Name = 'Rotate Weekly' }) }
            )
        }
        @{
            Case = 'Copy-SafeguardSshKeyChangeSchedule posts the fetched schedule including key options'
            Invoke = { Copy-SafeguardSshKeyChangeSchedule -AssetPartitionId 7 43 'Rotate Copy' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 43 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 43 }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyChangeSchedules/43'; Response = $changeSchedule }
                @{ Route = 'POST AssetPartitions/7/SshKeyChangeSchedules'; Body = (Merge-SshKeyScheduleFixture $changeSchedule @{ Id = 0; Name = 'Rotate Copy' }) }
            )
        }
        @{
            Case = 'New-SafeguardSshKeyDiscoverySchedule posts a monthly day-of-month schedule to the session partition'
            Invoke = {
                Set-SgPsUnitSession @{ Appliance = '192.0.2.10'; AccessToken = 'unit-test-token'; Version = 4; AssetPartitionId = 5 }
                New-SafeguardSshKeyDiscoverySchedule 'Month End' -Description 'Discover keys' `
                    -Schedule (New-SafeguardScheduleMonthlyByDay -DayOfMonth 31 -StartHour 23 -StartMinute 45 -TimeZone 'UTC')
            }
            Requests = @(@{ Route = 'POST AssetPartitions/5/SshKeyDiscoverySchedules'; Body = @{
                Name = 'Month End'; Description = 'Discover keys'
                TimeZoneId = 'UTC'; ScheduleType = 'Monthly'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                RepeatMonthlyScheduleType = 'DayOfMonth'; RepeatDayOfMonth = 31; StartHour = 23; StartMinute = 45
            } })
        }
        @{
            Case = 'New-SafeguardSshKeyDiscoverySchedule without a schedule sends only name and description'
            Invoke = { New-SafeguardSshKeyDiscoverySchedule -AssetPartitionId 7 'Manual Discovery' }
            Requests = @(@{ Route = 'POST AssetPartitions/7/SshKeyDiscoverySchedules'; Body = @{ Name = 'Manual Discovery'; Description = '' } })
        }
        @{
            Case = 'Edit-SafeguardSshKeyDiscoverySchedule applies a minute schedule without overwriting the start time'
            Invoke = {
                Edit-SafeguardSshKeyDiscoverySchedule -AssetPartitionId 7 44 -Description 'Frequent' `
                    -Schedule (New-SafeguardSchedule -Minutes -ScheduleInterval 30 -TimeZone 'UTC')
            }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 44 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 44 }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules/44'; Response = $discoverySchedule }
                @{ Route = 'PUT AssetPartitions/7/SshKeyDiscoverySchedules/44'; Body = (Merge-SshKeyScheduleFixture $discoverySchedule @{
                    Description = 'Frequent'; ScheduleType = 'Minute'; RepeatInterval = 30
                }) }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyDiscoverySchedule puts a piped schedule object as-is'
            PipedSchedule = $discoverySchedule
            Invoke = { [pscustomobject]$PipedSchedule | Edit-SafeguardSshKeyDiscoverySchedule }
            Requests = @(@{ Route = 'PUT AssetPartitions/7/SshKeyDiscoverySchedules/44'; Body = $discoverySchedule })
        }
        @{
            Case = 'Remove-SafeguardSshKeyDiscoverySchedule resolves a name in the selected partition'
            Invoke = { Remove-SafeguardSshKeyDiscoverySchedule -AssetPartitionId 7 'Discover' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Discover'" }
                   Response = @(@{ Id = 44; Name = 'Discover' }) }
                @{ Route = 'DELETE AssetPartitions/7/SshKeyDiscoverySchedules/44' }
            )
        }
        @{
            Case = 'Rename-SafeguardSshKeyDiscoverySchedule resolves a name in the default partition'
            Invoke = { Rename-SafeguardSshKeyDiscoverySchedule 'Discover' 'Discover Nightly' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/-1/SshKeyDiscoverySchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Discover'" }
                   Response = @(@{ Id = 44; Name = 'Discover' }) }
                @{ Route = 'GET AssetPartitions/-1/SshKeyDiscoverySchedules/44'; Response = (Merge-SshKeyScheduleFixture $discoverySchedule @{ AssetPartitionId = -1 }) }
                @{ Route = 'PUT AssetPartitions/-1/SshKeyDiscoverySchedules/44'; Body = (Merge-SshKeyScheduleFixture $discoverySchedule @{
                    AssetPartitionId = -1; Name = 'Discover Nightly'
                }) }
            )
        }
        @{
            Case = 'Copy-SafeguardSshKeyDiscoverySchedule posts the fetched schedule to the named partition'
            Invoke = { Copy-SafeguardSshKeyDiscoverySchedule -AssetPartition 'Unix' 44 'Discover Copy' }
            Requests = @(
                $partitionByName
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 44 and AssetPartitionId eq 7' }
                   Response = @(@{ Id = 44 }) }
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules/44'; Response = $discoverySchedule }
                @{ Route = 'POST AssetPartitions/7/SshKeyDiscoverySchedules'; Body = (Merge-SshKeyScheduleFixture $discoverySchedule @{ Id = 0; Name = 'Discover Copy' }) }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
