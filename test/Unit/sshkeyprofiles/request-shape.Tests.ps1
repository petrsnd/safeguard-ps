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
$profileScope = & $scopeRead 'SshKeyProfiles' 6
$profileByName = @{
    Route = 'GET AssetPartitions/7/SshKeyProfiles'; Query = @{ filter = "Name ieq 'Key Rotation'"; fields = 'Id,Name' }
    Response = @(@{ Id = 6; Name = 'Key Rotation' })
}
$profileFixture = @{
    Id = 6; Name = 'Key Rotation'; Description = 'Rotate keys'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
    CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
    CheckScheduleId = 3; CheckScheduleName = 'Daily Key Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Monthly Key Change'
    DiscoveryScheduleId = 8; DiscoveryScheduleName = 'Weekly Key Discovery'; Owners = @()
}
$asset = @{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11'; PlatformId = 188; AssetPartitionId = 7; Disabled = $false }
$asset2 = @{ Id = 12; Name = 'linux2'; NetworkAddress = '10.0.0.12'; PlatformId = 188; AssetPartitionId = 7; Disabled = $false }
$account = @{ Id = 21; Name = 'root'; Asset = @{ Id = 11; Name = 'linux1'; AssetPartitionId = 7 }; Disabled = $false; HasSshKey = $true }
$account2 = @{ Id = 22; Name = 'deploy'; Asset = @{ Id = 11; Name = 'linux1'; AssetPartitionId = 7 }; Disabled = $false; HasSshKey = $true }

Describe 'SSH key profile request shape' -ForEach @(@{
    Modules = @('sshkeyprofiles', 'sshkeyschedules', 'assetpartitions', 'assets')
    Cases = @(
        @{
            Case = 'New-SafeguardSshKeyProfile resolves the partition name and posts schedule IDs'
            Invoke = {
                New-SafeguardSshKeyProfile -AssetPartition 'Unix Servers' 'Key Rotation' 'Rotate keys' `
                    -CheckScheduleToSet 'Daily Key Check' -ChangeScheduleToSet 4 -DiscoveryScheduleToSet 8
            }
            Requests = @(
                $partitionByName
                @{ Route = 'GET AssetPartitions/7/SshKeyCheckSchedules'; Query = @{ filter = "Name ieq 'Daily Key Check'"; fields = 'Id,Name' }
                   Response = @(@{ Id = 3; Name = 'Daily Key Check' }) }
                (& $scopeRead 'SshKeyChangeSchedules' 4)
                (& $scopeRead 'SshKeyDiscoverySchedules' 8)
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles'; Body = @{
                       Name = 'Key Rotation'; Description = 'Rotate keys'; CheckScheduleId = 3; ChangeScheduleId = 4; DiscoveryScheduleId = 8
                   }; Response = $profileFixture }
            )
        }
        @{
            Case = 'New-SafeguardSshKeyProfile defaults to the macrocosm partition'
            Invoke = { New-SafeguardSshKeyProfile 'Key Rotation' -CheckScheduleToSet 3 -ChangeScheduleToSet 4 -DiscoveryScheduleToSet 8 }
            Requests = @(
                (& $scopeRead 'SshKeyCheckSchedules' 3 -1)
                (& $scopeRead 'SshKeyChangeSchedules' 4 -1)
                (& $scopeRead 'SshKeyDiscoverySchedules' 8 -1)
                @{ Route = 'POST AssetPartitions/-1/SshKeyProfiles'; Body = @{
                       Name = 'Key Rotation'; Description = ''; CheckScheduleId = 3; ChangeScheduleId = 4; DiscoveryScheduleId = 8
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyProfile updates selected IDs and preserves the fetched profile'
            Invoke = {
                Edit-SafeguardSshKeyProfile -AssetPartitionId 7 'Key Rotation' 'Updated' -CheckScheduleToSet 30 -DiscoveryScheduleToSet 'Nightly Discovery'
            }
            Requests = @(
                $profileByName
                @{ Route = 'GET AssetPartitions/7/SshKeyProfiles/6'; Response = $profileFixture }
                (& $scopeRead 'SshKeyCheckSchedules' 30)
                @{ Route = 'GET AssetPartitions/7/SshKeyDiscoverySchedules'; Query = @{ filter = "Name ieq 'Nightly Discovery'"; fields = 'Id,Name' }
                   Response = @(@{ Id = 80; Name = 'Nightly Discovery' }) }
                @{ Route = 'PUT AssetPartitions/7/SshKeyProfiles/6'; Body = @{
                       Id = 6; Name = 'Key Rotation'; Description = 'Updated'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       CheckScheduleId = 30; CheckScheduleName = 'Daily Key Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Monthly Key Change'
                       DiscoveryScheduleId = 80; DiscoveryScheduleName = 'Weekly Key Discovery'; Owners = @()
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardSshKeyProfile puts a piped profile object to its own partition'
            Invoke = {
                [pscustomobject]@{ Id = 6; Name = 'Key Rotation'; Description = 'Piped'; AssetPartitionId = 7
                    CheckScheduleId = 3; ChangeScheduleId = 4; DiscoveryScheduleId = 8 } | Edit-SafeguardSshKeyProfile
            }
            Requests = @(@{ Route = 'PUT AssetPartitions/7/SshKeyProfiles/6'; Body = @{
                Id = 6; Name = 'Key Rotation'; Description = 'Piped'; AssetPartitionId = 7; CheckScheduleId = 3; ChangeScheduleId = 4; DiscoveryScheduleId = 8
            } })
        }
        @{
            Case = 'Remove-SafeguardSshKeyProfile deletes a profile by name from the selected partition'
            Invoke = { Remove-SafeguardSshKeyProfile -AssetPartitionId 7 'Key Rotation' }
            Requests = @($profileByName, @{ Route = 'DELETE AssetPartitions/7/SshKeyProfiles/6' })
        }
        @{
            Case = 'Remove-SafeguardSshKeyProfile deletes by ID from the macrocosm partition by default'
            Invoke = { Remove-SafeguardSshKeyProfile 6 }
            Requests = @((& $scopeRead 'SshKeyProfiles' 6 -1), @{ Route = 'DELETE AssetPartitions/-1/SshKeyProfiles/6' })
        }
        @{
            Case = 'Rename-SafeguardSshKeyProfile changes only the name of the fetched profile'
            Invoke = { Rename-SafeguardSshKeyProfile -AssetPartitionId 7 6 'Renamed' }
            Requests = @(
                $profileScope
                @{ Route = 'GET AssetPartitions/7/SshKeyProfiles/6'; Response = $profileFixture }
                @{ Route = 'PUT AssetPartitions/7/SshKeyProfiles/6'; Body = @{
                       Id = 6; Name = 'Renamed'; Description = 'Rotate keys'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       CheckScheduleId = 3; CheckScheduleName = 'Daily Key Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Monthly Key Change'
                       DiscoveryScheduleId = 8; DiscoveryScheduleName = 'Weekly Key Discovery'; Owners = @()
                   } }
            )
        }
        @{
            Case = 'Copy-SafeguardSshKeyProfile posts the fetched profile under the new name'
            Invoke = { Copy-SafeguardSshKeyProfile -AssetPartition 'Unix Servers' 'Key Rotation' 'Key Rotation Copy' }
            Requests = @(
                $partitionByName
                $profileByName
                @{ Route = 'GET AssetPartitions/7/SshKeyProfiles/6'; Response = $profileFixture }
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles'; Body = @{
                       Id = 0; Name = 'Key Rotation Copy'; Description = 'Rotate keys'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
                       CreatedDate = '2026-01-02T03:04:05Z'; CreatedByUserId = 1; CreatedByUserDisplayName = 'admin'
                       CheckScheduleId = 3; CheckScheduleName = 'Daily Key Check'; ChangeScheduleId = 4; ChangeScheduleName = 'Monthly Key Change'
                       DiscoveryScheduleId = 8; DiscoveryScheduleName = 'Weekly Key Discovery'; Owners = @()
                   }; Response = @{ Id = 60; Name = 'Key Rotation Copy'; AssetPartitionId = 7 } }
            )
        }
        @{
            Case = 'Add-SafeguardSshKeyProfileAsset posts each resolved asset to the add action'
            Invoke = { Add-SafeguardSshKeyProfileAsset -AssetPartitionId 7 'Key Rotation' 'linux1', 12 }
            Requests = @(
                $profileByName
                @{ Route = 'GET Assets'; Query = @{ filter = "Name ieq 'linux1'"; fields = 'Id,Name,NetworkAddress' }
                   Response = @(@{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11' }) }
                @{ Route = 'GET Assets/11'; Response = $asset }
                @{ Route = 'GET Assets/12'; Response = $asset2 }
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles/6/Assets/Add'; Body = @($asset, $asset2) }
            )
        }
        @{
            Case = 'Remove-SafeguardSshKeyProfileAsset sends a one-asset array to the remove action'
            Invoke = { Remove-SafeguardSshKeyProfileAsset -AssetPartitionId 7 6 11 }
            Requests = @(
                $profileScope
                @{ Route = 'GET Assets/11'; Response = $asset }
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles/6/Assets/Remove'; Body = @(, $asset) }
            )
        }
        @{
            Case = 'Add-SafeguardSshKeyProfileAccount posts each resolved account to the add action'
            Invoke = { Add-SafeguardSshKeyProfileAccount -AssetPartitionId 7 'Key Rotation' 'root', 22 }
            Requests = @(
                $profileByName
                @{ Route = 'GET AssetAccounts'; Query = @{ filter = "Name ieq 'root'"; fields = 'Id,Name' }; Response = @(@{ Id = 21; Name = 'root' }) }
                @{ Route = 'GET AssetAccounts/21'; Response = $account }
                @{ Route = 'GET AssetAccounts/22'; Response = $account2 }
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles/6/Accounts/Add'; Body = @($account, $account2) }
            )
        }
        @{
            Case = 'Remove-SafeguardSshKeyProfileAccount sends a one-account array to the remove action'
            Invoke = { Remove-SafeguardSshKeyProfileAccount -AssetPartitionId 7 6 21 }
            Requests = @(
                $profileScope
                @{ Route = 'GET AssetAccounts/21'; Response = $account }
                @{ Route = 'POST AssetPartitions/7/SshKeyProfiles/6/Accounts/Remove'; Body = @(, $account) }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
