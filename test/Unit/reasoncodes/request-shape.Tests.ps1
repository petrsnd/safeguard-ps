# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

Describe 'Reason code request shape' -ForEach @(@{
    Modules = @('reasoncodes')
    Cases = @(
        @{
            Case = 'New-SafeguardReasonCode posts the name and description'
            Invoke = { New-SafeguardReasonCode 'Emergency Access' -Description 'Unplanned emergency' }
            Requests = @(@{ Route = 'POST ReasonCodes'; Body = @{ Name = 'Emergency Access'; Description = 'Unplanned emergency' } })
        }
        @{
            Case = 'New-SafeguardReasonCode omits an unspecified description'
            Invoke = { New-SafeguardReasonCode -Name 'Maintenance Window' }
            Requests = @(@{ Route = 'POST ReasonCodes'; Body = @{ Name = 'Maintenance Window' } })
        }
        @{
            Case = 'Edit-SafeguardReasonCode puts the object to its own Id'
            Invoke = {
                Edit-SafeguardReasonCode ([pscustomobject]@{ Id = 5; Name = 'Maintenance Window'; Description = 'Updated' })
            }
            Requests = @(@{ Route = 'PUT ReasonCodes/5'; Body = @{ Id = 5; Name = 'Maintenance Window'; Description = 'Updated' } })
        }
        @{
            Case = 'Edit-SafeguardReasonCode accepts pipeline input'
            Invoke = {
                @([pscustomobject]@{ Id = 5; Name = 'A'; Description = 'First' }, [pscustomobject]@{ Id = 6; Name = 'B'; Description = 'Second' }) |
                    Edit-SafeguardReasonCode
            }
            Requests = @(
                @{ Route = 'PUT ReasonCodes/5'; Body = @{ Id = 5; Name = 'A'; Description = 'First' } }
                @{ Route = 'PUT ReasonCodes/6'; Body = @{ Id = 6; Name = 'B'; Description = 'Second' } }
            )
        }
        @{
            Case = 'Remove-SafeguardReasonCode deletes by Id without a lookup'
            Invoke = { Remove-SafeguardReasonCode 5 }
            Requests = @(@{ Route = 'DELETE ReasonCodes/5' })
        }
        @{
            Case = 'Remove-SafeguardReasonCode resolves a name before deleting'
            Invoke = { Remove-SafeguardReasonCode 'Maintenance Window' }
            Requests = @(
                @{ Route = 'GET ReasonCodes'; Query = @{ filter = "Name ieq 'Maintenance Window'" }
                   Response = @(@{ Id = 5; Name = 'Maintenance Window'; Description = 'Scheduled' }) }
                @{ Route = 'DELETE ReasonCodes/5' }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
