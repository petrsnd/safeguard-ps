# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$deletedAsset = @{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11'; AssetPartitionId = -1; Description = 'Old host' }
$deletedAccount = @{ Id = 21; Name = 'root'; Asset = @{ Id = 11; Name = 'linux1' }; Description = 'Root account' }
$deletedUser = @{ Id = 31; Name = 'jdoe'; DisplayName = 'John Doe'; PrimaryAuthenticationProvider = @{ Id = -1 } }
$purgeSettings = @{
    AutoPurgeAssets = $false; DeletedAssetRetentionInDays = 3650
    AutoPurgeAssetAccounts = $false; DeletedAssetAccountRetentionInDays = 3650
    AutoPurgeUsers = $false; DeletedUserRetentionInDays = 3650
}

Describe 'Deleted object request shape' -ForEach @(@{
    Modules = @('deleted')
    Cases = @(
        @{
            Case = 'Remove-SafeguardDeletedAsset purges a deleted asset by ID'
            Invoke = { Remove-SafeguardDeletedAsset 11 }
            Requests = @(@{ Route = 'DELETE Deleted/Assets/11' })
        }
        @{
            Case = 'Remove-SafeguardDeletedAsset resolves a deleted asset name before purging it'
            Invoke = { Remove-SafeguardDeletedAsset 'linux1' }
            Requests = @(
                @{ Route = 'GET Deleted/Assets'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'linux1'" }
                   Response = @(@{ Id = 11; Name = 'linux1'; NetworkAddress = '10.0.0.11' }) }
                @{ Route = 'DELETE Deleted/Assets/11' }
            )
        }
        @{
            Case = 'Restore-SafeguardDeletedAsset reads the deleted asset by ID and posts it back unchanged'
            Invoke = { Restore-SafeguardDeletedAsset 11 }
            Requests = @(
                @{ Route = 'GET Deleted/Assets/11'; Response = $deletedAsset }
                @{ Route = 'POST Deleted/Assets/11/Restore'; Body = $deletedAsset }
            )
        }
        @{
            Case = 'Restore-SafeguardDeletedAsset sends a modified deleted asset object without reading it'
            Invoke = {
                Restore-SafeguardDeletedAsset ([pscustomobject]@{
                    Id = 11; Name = 'linux1-restored'; NetworkAddress = '10.0.0.11'; AssetPartitionId = -1; Description = 'Old host'
                })
            }
            Requests = @(@{ Route = 'POST Deleted/Assets/11/Restore'; Body = @{
                Id = 11; Name = 'linux1-restored'; NetworkAddress = '10.0.0.11'; AssetPartitionId = -1; Description = 'Old host'
            } })
        }
        @{
            Case = 'Remove-SafeguardDeletedAssetAccount purges a deleted account by ID'
            Invoke = { Remove-SafeguardDeletedAssetAccount 21 }
            Requests = @(@{ Route = 'DELETE Deleted/AssetAccounts/21' })
        }
        @{
            Case = 'Restore-SafeguardDeletedAssetAccount resolves a deleted account name and restores the read object'
            Invoke = { Restore-SafeguardDeletedAssetAccount 'root' }
            Requests = @(
                @{ Route = 'GET Deleted/AssetAccounts'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'root'" }
                   Response = @(@{ Id = 21; Name = 'root' }) }
                @{ Route = 'GET Deleted/AssetAccounts/21'; Response = $deletedAccount }
                @{ Route = 'POST Deleted/AssetAccounts/21/Restore'; Body = $deletedAccount }
            )
        }
        @{
            Case = 'Remove-SafeguardDeletedUser resolves a deleted user name before purging it'
            Invoke = { Remove-SafeguardDeletedUser 'jdoe' }
            Requests = @(
                @{ Route = 'GET Deleted/Users'; Query = @{ fields = 'Id,Name,DisplayName'; filter = "Name ieq 'jdoe'" }
                   Response = @(@{ Id = 31; Name = 'jdoe'; DisplayName = 'John Doe' }) }
                @{ Route = 'DELETE Deleted/Users/31' }
            )
        }
        @{
            Case = 'Restore-SafeguardDeletedUser reads the deleted user by ID and posts it back unchanged'
            Invoke = { Restore-SafeguardDeletedUser 31 }
            Requests = @(
                @{ Route = 'GET Deleted/Users/31'; Response = $deletedUser }
                @{ Route = 'POST Deleted/Users/31/Restore'; Body = $deletedUser }
            )
        }
        @{
            Case = 'Update-SafeguardPurgeSettings reads current settings and changes only the bound fields'
            Invoke = { Update-SafeguardPurgeSettings -AutoPurgeAssets $true -DeletedAssetRetentionInDays 30 -AutoPurgeUsers $false }
            Requests = @(
                @{ Route = 'GET Deleted/PurgeSettings'; Response = $purgeSettings }
                @{ Route = 'PUT Deleted/PurgeSettings'; Body = @{
                       AutoPurgeAssets = $true; DeletedAssetRetentionInDays = 30
                       AutoPurgeAssetAccounts = $false; DeletedAssetAccountRetentionInDays = 3650
                       AutoPurgeUsers = $false; DeletedUserRetentionInDays = 3650
                   } }
            )
        }
        @{
            Case = 'Update-SafeguardPurgeSettings applies overrides to a supplied settings object without reading'
            Invoke = {
                Update-SafeguardPurgeSettings ([pscustomobject]@{
                    AutoPurgeAssets = $true; DeletedAssetRetentionInDays = 90
                    AutoPurgeAssetAccounts = $true; DeletedAssetAccountRetentionInDays = 90
                    AutoPurgeUsers = $true; DeletedUserRetentionInDays = 90
                }) -DeletedUserRetentionInDays 7
            }
            Requests = @(@{ Route = 'PUT Deleted/PurgeSettings'; Body = @{
                AutoPurgeAssets = $true; DeletedAssetRetentionInDays = 90
                AutoPurgeAssetAccounts = $true; DeletedAssetAccountRetentionInDays = 90
                AutoPurgeUsers = $true; DeletedUserRetentionInDays = 7
            } })
        }
        @{
            Case = 'Reset-SafeguardPurgeSettings puts an empty body to the purge settings'
            Invoke = { Reset-SafeguardPurgeSettings }
            Requests = @(@{ Route = 'PUT Deleted/PurgeSettings'; Body = '' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
