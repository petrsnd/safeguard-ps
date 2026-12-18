# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

# Partition membership check made when an item ID is resolved within a partition.
$scopeRead = {
    param([string]$Collection, [int]$Id, [int]$PartitionId = 7)
    @{
        Route = "GET AssetPartitions/$PartitionId/$Collection"
        Query = @{ filter = "Id eq $Id and AssetPartitionId eq $PartitionId"; fields = 'Id' }
        Response = @(@{ Id = $Id })
    }
}

$partitionByName = @{
    Route = 'GET AssetPartitions'; Query = @{ filter = "Name ieq 'Unix Servers'"; fields = 'Id,Name' }
    Response = @(@{ Id = 7; Name = 'Unix Servers' })
}
$profileScope = & $scopeRead 'Profiles' 5
$profileByName = @{
    Route = 'GET AssetPartitions/7/Profiles'; Query = @{ filter = "Name ieq 'Nightly'"; fields = 'Id,Name' }
    Response = @(@{ Id = 5; Name = 'Nightly' })
}
$profileFixture = @{
    Id = 5; Name = 'Nightly'; Description = 'Nightly rotation'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
    CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
    AccountPasswordRuleId = 2; AccountPasswordRuleName = 'Default Rule'
    CheckScheduleId = 3; CheckScheduleName = 'Daily Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Weekly Change'
}
$deepProfile = @{
    Id = 5; Name = 'Nightly'; AssetPartitionId = 7; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
    AccountPasswordRule = @{ Id = 2; Name = 'Default Rule' }; CheckSchedule = @{ Id = 3; Name = 'Daily Check' }
    ChangeSchedule = @{ Id = 4; Name = 'Weekly Change' }
}
$asset = @{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11'; PlatformId = 188; AssetPartitionId = 7; Disabled = $false }
$asset2 = @{ Id = 12; Name = 'linux2'; NetworkAddress = '10.0.0.12'; PlatformId = 188; AssetPartitionId = 7; Disabled = $false }
$account = @{ Id = 21; Name = 'root'; Asset = @{ Id = 11; Name = 'linux1'; AssetPartitionId = 7 }; Disabled = $false; HasPassword = $true }
$account2 = @{ Id = 22; Name = 'oracle'; Asset = @{ Id = 11; Name = 'linux1'; AssetPartitionId = 7 }; Disabled = $false; HasPassword = $true }

Describe 'Password profile request shape' -ForEach @(@{
    Modules = @('passwordprofiles', 'passwordschedules', 'assetpartitions', 'assets')
    Cases = @(
        @{
            Case = 'New-SafeguardPasswordProfile resolves the partition name and posts rule and schedule IDs'
            Invoke = {
                New-SafeguardPasswordProfile -AssetPartition 'Unix Servers' 'Nightly' 'Nightly rotation' `
                    -PasswordRuleToSet 'Default Rule' -CheckScheduleToSet 3 -ChangeScheduleToSet 4
            }
            Requests = @(
                $partitionByName
                @{ Route = 'GET AssetPartitions/7/PasswordRules'; Query = @{ filter = "Name ieq 'Default Rule'"; fields = 'Id,Name' }
                   Response = @(@{ Id = 2; Name = 'Default Rule' }) }
                (& $scopeRead 'CheckSchedules' 3)
                (& $scopeRead 'ChangeSchedules' 4)
                @{ Route = 'POST AssetPartitions/7/Profiles'; Body = @{
                       Name = 'Nightly'; Description = 'Nightly rotation'; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
                   }; Response = $profileFixture }
            )
        }
        @{
            Case = 'New-SafeguardPasswordProfile defaults to the macrocosm partition'
            Invoke = { New-SafeguardPasswordProfile 'Nightly' -PasswordRuleToSet 2 -CheckScheduleToSet 3 -ChangeScheduleToSet 4 }
            Requests = @(
                (& $scopeRead 'PasswordRules' 2 -1)
                (& $scopeRead 'CheckSchedules' 3 -1)
                (& $scopeRead 'ChangeSchedules' 4 -1)
                @{ Route = 'POST AssetPartitions/-1/Profiles'; Body = @{
                       Name = 'Nightly'; Description = ''; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordProfile updates selected IDs and preserves the fetched profile'
            Invoke = { Edit-SafeguardPasswordProfile -AssetPartitionId 7 'Nightly' 'Updated' -PasswordRuleToSet 'Strong Rule' -ChangeScheduleToSet 40 }
            Requests = @(
                $profileByName
                @{ Route = 'GET AssetPartitions/7/Profiles/5'; Response = $profileFixture }
                @{ Route = 'GET AssetPartitions/7/PasswordRules'; Query = @{ filter = "Name ieq 'Strong Rule'"; fields = 'Id,Name' }
                   Response = @(@{ Id = 20; Name = 'Strong Rule' }) }
                (& $scopeRead 'ChangeSchedules' 40)
                @{ Route = 'PUT AssetPartitions/7/Profiles/5'; Body = @{
                       Id = 5; Name = 'Nightly'; Description = 'Updated'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       AccountPasswordRuleId = 20; AccountPasswordRuleName = 'Default Rule'
                       CheckScheduleId = 3; CheckScheduleName = 'Daily Check'; ChangeScheduleId = 40; ChangeScheduleName = 'Weekly Change'
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardPasswordProfile puts a piped profile object to its own partition'
            Invoke = {
                [pscustomobject]@{ Id = 5; Name = 'Nightly'; Description = 'Piped'; AssetPartitionId = 7; AccountPasswordRuleId = 2
                    CheckScheduleId = 3; ChangeScheduleId = 4 } | Edit-SafeguardPasswordProfile
            }
            Requests = @(@{ Route = 'PUT AssetPartitions/7/Profiles/5'; Body = @{
                Id = 5; Name = 'Nightly'; Description = 'Piped'; AssetPartitionId = 7; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
            } })
        }
        @{
            Case = 'Remove-SafeguardPasswordProfile deletes a profile by name from the selected partition'
            Invoke = { Remove-SafeguardPasswordProfile -AssetPartitionId 7 'Nightly' }
            Requests = @($profileByName, @{ Route = 'DELETE AssetPartitions/7/Profiles/5' })
        }
        @{
            Case = 'Remove-SafeguardPasswordProfile deletes by ID from the macrocosm partition by default'
            Invoke = { Remove-SafeguardPasswordProfile 5 }
            Requests = @((& $scopeRead 'Profiles' 5 -1), @{ Route = 'DELETE AssetPartitions/-1/Profiles/5' })
        }
        @{
            Case = 'Rename-SafeguardPasswordProfile changes only the name of the fetched profile'
            Invoke = { Rename-SafeguardPasswordProfile -AssetPartitionId 7 5 'Renamed' }
            Requests = @(
                $profileScope
                @{ Route = 'GET AssetPartitions/7/Profiles/5'; Response = $profileFixture }
                @{ Route = 'PUT AssetPartitions/7/Profiles/5'; Body = @{
                       Id = 5; Name = 'Renamed'; Description = 'Nightly rotation'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       AccountPasswordRuleId = 2; AccountPasswordRuleName = 'Default Rule'
                       CheckScheduleId = 3; CheckScheduleName = 'Daily Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Weekly Change'
                   } }
            )
        }
        @{
            Case = 'Copy-SafeguardPasswordProfile posts the fetched profile under the new name'
            Invoke = { Copy-SafeguardPasswordProfile -AssetPartitionId 7 'Nightly' 'Nightly Copy' }
            Requests = @(
                $profileByName
                @{ Route = 'GET AssetPartitions/7/Profiles/5'; Response = $profileFixture }
                @{ Route = 'POST AssetPartitions/7/Profiles'; Body = @{
                       Id = 0; Name = 'Nightly Copy'; Description = 'Nightly rotation'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       AccountPasswordRuleId = 2; AccountPasswordRuleName = 'Default Rule'
                       CheckScheduleId = 3; CheckScheduleName = 'Daily Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Weekly Change'
                   }; Response = @{ Id = 50; Name = 'Nightly Copy'; AssetPartitionId = 7 } }
            )
        }
        @{
            Case = 'Copy-SafeguardPasswordProfile -DeepCopy copies the rule and schedules and points the copy at them'
            Invoke = { Copy-SafeguardPasswordProfile -AssetPartitionId 7 5 'Deep' -DeepCopy }
            Requests = @(
                $profileScope
                @{ Route = 'GET AssetPartitions/7/Profiles/5'; Response = $deepProfile }
                @{ Route = 'POST AssetPartitions/7/Profiles'; Body = @{
                       Id = 0; Name = 'Deep'; AssetPartitionId = 7; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
                       AccountPasswordRule = @{ Id = 2; Name = 'Default Rule' }; CheckSchedule = @{ Id = 3; Name = 'Daily Check' }
                       ChangeSchedule = @{ Id = 4; Name = 'Weekly Change' }
                   }; Response = @{
                       Id = 50; Name = 'Deep'; AssetPartitionId = 7; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
                       AccountPasswordRule = @{ Id = 2; Name = 'Default Rule' }; CheckSchedule = @{ Id = 3; Name = 'Daily Check' }
                       ChangeSchedule = @{ Id = 4; Name = 'Weekly Change' }
                   } }
                (& $scopeRead 'PasswordRules' 2)
                @{ Route = 'GET AssetPartitions/7/PasswordRules/2'; Response = @{ Id = 2; Name = 'Default Rule'; AssetPartitionId = 7; MinCharacters = 8; MaxCharacters = 64 } }
                @{ Route = 'POST AssetPartitions/7/PasswordRules'; Body = @{ Id = 0; Name = 'Deep Password Rule'; AssetPartitionId = 7; MinCharacters = 8; MaxCharacters = 64 }
                   Response = @{ Id = 20; Name = 'Deep Password Rule'; AssetPartitionId = 7 } }
                (& $scopeRead 'CheckSchedules' 3)
                @{ Route = 'GET AssetPartitions/7/CheckSchedules/3'; Response = @{ Id = 3; Name = 'Daily Check'; AssetPartitionId = 7; ScheduleType = 'Daily'; StartHour = 1 } }
                @{ Route = 'POST AssetPartitions/7/CheckSchedules'; Body = @{ Id = 0; Name = 'Deep Check Schedule'; AssetPartitionId = 7; ScheduleType = 'Daily'; StartHour = 1 }
                   Response = @{ Id = 30; Name = 'Deep Check Schedule'; AssetPartitionId = 7 } }
                (& $scopeRead 'ChangeSchedules' 4)
                @{ Route = 'GET AssetPartitions/7/ChangeSchedules/4'; Response = @{ Id = 4; Name = 'Weekly Change'; AssetPartitionId = 7; ScheduleType = 'Weekly'; StartHour = 2 } }
                @{ Route = 'POST AssetPartitions/7/ChangeSchedules'; Body = @{ Id = 0; Name = 'Deep Change Schedule'; AssetPartitionId = 7; ScheduleType = 'Weekly'; StartHour = 2 }
                   Response = @{ Id = 40; Name = 'Deep Change Schedule'; AssetPartitionId = 7 } }
                (& $scopeRead 'Profiles' 50)
                @{ Route = 'GET AssetPartitions/7/Profiles/50'; Response = @{
                       Id = 50; Name = 'Deep'; AssetPartitionId = 7; AccountPasswordRuleId = 2; CheckScheduleId = 3; ChangeScheduleId = 4
                   } }
                (& $scopeRead 'PasswordRules' 20)
                (& $scopeRead 'CheckSchedules' 30)
                (& $scopeRead 'ChangeSchedules' 40)
                @{ Route = 'PUT AssetPartitions/7/Profiles/50'; Body = @{
                       Id = 50; Name = 'Deep'; AssetPartitionId = 7; AccountPasswordRuleId = 20; CheckScheduleId = 30; ChangeScheduleId = 40
                   } }
            )
        }
        @{
            Case = 'Add-SafeguardPasswordProfileAsset posts each resolved asset to the add action'
            Invoke = { Add-SafeguardPasswordProfileAsset -AssetPartitionId 7 'Nightly' 'linux1', 12 }
            Requests = @(
                $profileByName
                @{ Route = 'GET Assets'; Query = @{ filter = "Name ieq 'linux1'"; fields = 'Id,Name,NetworkAddress' }
                   Response = @(@{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11' }) }
                @{ Route = 'GET Assets/11'; Response = $asset }
                @{ Route = 'GET Assets/12'; Response = $asset2 }
                @{ Route = 'POST AssetPartitions/7/Profiles/5/Assets/Add'; Body = @($asset, $asset2) }
            )
        }
        @{
            Case = 'Remove-SafeguardPasswordProfileAsset sends a one-asset array to the remove action'
            Invoke = { Remove-SafeguardPasswordProfileAsset -AssetPartitionId 7 5 11 }
            Requests = @(
                $profileScope
                @{ Route = 'GET Assets/11'; Response = $asset }
                @{ Route = 'POST AssetPartitions/7/Profiles/5/Assets/Remove'; Body = @(, $asset) }
            )
        }
        @{
            Case = 'Add-SafeguardPasswordProfileAccount posts each resolved account to the add action'
            Invoke = { Add-SafeguardPasswordProfileAccount -AssetPartition 'Unix Servers' 'Nightly' 'root', 22 }
            Requests = @(
                $partitionByName
                $profileByName
                @{ Route = 'GET AssetAccounts'; Query = @{ filter = "Name ieq 'root'"; fields = 'Id,Name' }; Response = @(@{ Id = 21; Name = 'root' }) }
                @{ Route = 'GET AssetAccounts/21'; Response = $account }
                @{ Route = 'GET AssetAccounts/22'; Response = $account2 }
                @{ Route = 'POST AssetPartitions/7/Profiles/5/Accounts/Add'; Body = @($account, $account2) }
            )
        }
        @{
            Case = 'Remove-SafeguardPasswordProfileAccount sends a one-account array to the remove action'
            Invoke = { Remove-SafeguardPasswordProfileAccount -AssetPartitionId 7 5 21 }
            Requests = @(
                $profileScope
                @{ Route = 'GET AssetAccounts/21'; Response = $account }
                @{ Route = 'POST AssetPartitions/7/Profiles/5/Accounts/Remove'; Body = @(, $account) }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
