# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$eventCatalog = @{
    Route = 'GET Events'; Query = @{ fields = 'Name,Category,ObjectType' }
    Response = @(
        @{ Name = 'UserCreated'; Category = 'UserAuthorization'; ObjectType = 'User' }
        @{ Name = 'AssetCreated'; Category = 'AssetManagement'; ObjectType = 'Asset' }
        @{ Name = 'AssetDeleted'; Category = 'AssetManagement'; ObjectType = 'Asset' }
    )
}

Describe 'Event subscription request shape' -ForEach @(@{
    Modules = @('events')
    Cases = @(
        @{
            Case = 'Edit-SafeguardEventSubscription puts a piped subscription with validated event references'
            Invoke = {
                [pscustomobject]@{
                    Id = 6; Type = 'Email'; Description = 'Asset alerts'; UserId = $null; EmailAddress = 'ops@example.com'
                    ObjectType = 'Asset'; ObjectId = 11; SyslogProperties = $null
                    Subscriptions = @(
                        [pscustomobject]@{ Name = 'AssetCreated'; Category = 'AssetManagement'; DisplayName = 'Asset Created' }
                        [pscustomobject]@{ Name = 'AssetDeleted'; Category = 'AssetManagement'; DisplayName = 'Asset Deleted' }
                    )
                } | Edit-SafeguardEventSubscription
            }
            Requests = @(
                $eventCatalog
                @{ Route = 'PUT EventSubscribers/6'; Body = @{
                       Id = 6; Type = 'Email'; Description = 'Asset alerts'; UserId = $null; EmailAddress = 'ops@example.com'
                       ObjectType = 'Asset'; ObjectId = 11; SyslogProperties = $null
                       Subscriptions = @(@{ Name = 'AssetCreated' }, @{ Name = 'AssetDeleted' })
                   } }
            )
        }
        @{
            Case = 'Edit-SafeguardEventSubscription rejects piped events that do not match the object type'
            Invoke = {
                [pscustomobject]@{ Id = 6; Type = 'Signalr'; ObjectType = 'Asset'; Subscriptions = @([pscustomobject]@{ Name = 'UserCreated' }) } |
                    Edit-SafeguardEventSubscription
            }
            Throws = 'The following are not valid Asset events: UserCreated.'
            Requests = @($eventCatalog)
        }
        @{
            Case = 'Edit-SafeguardEventSubscription switches a subscription to syslog and keeps its other fields'
            Invoke = {
                Edit-SafeguardEventSubscription -SubscriptionId 5 -IsSyslogEvent -SyslogNetworkAddress '10.0.0.9' -SyslogPort 1514 -SyslogFacility Local0
            }
            Requests = @(
                @{ Route = 'GET EventSubscribers/5'; Response = @{
                       Id = 5; Type = 'Signalr'; Description = 'Ops'; UserId = 17; EmailAddress = $null; ObjectType = $null; ObjectId = $null
                       SyslogProperties = $null; Subscriptions = @(@{ Name = 'UserCreated'; Category = 'UserAuthorization' })
                   } }
                $eventCatalog
                @{ Route = 'PUT EventSubscribers/5'; Body = @{
                       Id = 5; Type = 'Syslog'; Description = 'Ops'; UserId = 17; EmailAddress = $null; ObjectType = $null; ObjectId = $null
                       SyslogProperties = @{ NetworkAddress = '10.0.0.9'; Port = 1514; Facility = 'Local0' }
                       Subscriptions = @(@{ Name = 'UserCreated' })
                   } }
            )
        }
        @{
            Case = 'Remove-SafeguardEventSubscription deletes the subscription by Id'
            Invoke = { Remove-SafeguardEventSubscription 5 }
            Requests = @(@{ Route = 'DELETE EventSubscribers/5' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
