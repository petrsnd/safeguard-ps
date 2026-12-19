# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

Describe 'Running task request shape' -ForEach @(@{
    Modules = @('runningtasks')
    Cases = @(
        @{
            Case = 'Stop-SafeguardRunningTask deletes the task by name and ID'
            Invoke = { Stop-SafeguardRunningTask CheckPassword 'abc-123' }
            Requests = @(@{ Route = 'DELETE RunningTasks/CheckPassword/abc-123' })
        }
        @{
            Case = 'Clear-SafeguardTaskLog deletes all task logs'
            Invoke = { Clear-SafeguardTaskLog }
            Requests = @(@{ Route = 'DELETE TaskLogs' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
