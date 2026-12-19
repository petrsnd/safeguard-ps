# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

# Report fixtures avoid timestamp values because PowerShell 7 converts ISO date strings in JSON responses to local DateTime.
$report = @{
    Id = 42; Name = 'Weekly Logins'; Description = 'Old'; CreatedByUserId = 3
    ScheduleType = 'Weekly'; TimeZoneId = 'UTC'; RepeatInterval = 1; RepeatDaysOfWeek = @('Monday', 'Friday')
    TimeOfDayType = 'Instant'; StartHour = 6; StartMinute = 30; SerializationFormat = 'Csv'; CategoryOption = 'Login'
    DateRangeType = 'LastWeek'; IncludeDetailsOption = $false; FilterOption = $null
}

Describe 'Audit log request shape' -ForEach @(@{
    Modules = @('auditlog')
    Report = $report
    Cases = @(
        @{
            Case = 'Set-SafeguardAuditLogMaintenanceConfig puts the supplied configuration object'
            Invoke = {
                Set-SafeguardAuditLogMaintenanceConfig ([pscustomobject]@{
                    TimeZoneId = 'UTC'; DayOfWeek = 'Sunday'; StartHour = 3; DaysToRetainLogs = 365; PurgeArchiveAuditLogs = $true
                    ArchiveServerId = 5; NextScheduledMaintenance = '2026-12-20T03:00:00Z'
                })
            }
            Requests = @(@{ Route = 'PUT AuditLog/Maintenance'; Body = @{
                TimeZoneId = 'UTC'; DayOfWeek = 'Sunday'; StartHour = 3; DaysToRetainLogs = 365; PurgeArchiveAuditLogs = $true
                ArchiveServerId = 5; NextScheduledMaintenance = '2026-12-20T03:00:00Z'
            } })
        }
        @{
            Case = 'Set-SafeguardAuditLogMaintenanceConfig puts a hashtable configuration'
            Invoke = { Set-SafeguardAuditLogMaintenanceConfig -MaintenanceObject @{ DaysToRetainLogs = 180; DayOfWeek = 'Saturday'; StartHour = 1 } }
            Requests = @(@{ Route = 'PUT AuditLog/Maintenance'; Body = @{ DaysToRetainLogs = 180; DayOfWeek = 'Saturday'; StartHour = 1 } })
        }
        @{
            Case = 'Invoke-SafeguardAuditLogMaintenance posts the run-now action without options'
            Invoke = { Invoke-SafeguardAuditLogMaintenance }
            Requests = @(@{ Route = 'POST AuditLog/Maintenance/RunNow' })
        }
        @{
            Case = 'New-SafeguardScheduledAuditLogReport posts only the name by default'
            Invoke = { New-SafeguardScheduledAuditLogReport 'Weekly Logins' }
            Requests = @(@{ Route = 'POST Me/ScheduledAuditLogReports'; Body = @{ Name = 'Weekly Logins' } })
        }
        @{
            Case = 'New-SafeguardScheduledAuditLogReport posts the supplied attributes'
            Invoke = { New-SafeguardScheduledAuditLogReport 'Weekly Logins' -Description 'Logins' -CategoryOption Login -SerializationFormat Csv }
            Requests = @(@{ Route = 'POST Me/ScheduledAuditLogReports'; Body = @{
                Name = 'Weekly Logins'; Description = 'Logins'; CategoryOption = 'Login'; SerializationFormat = 'Csv'
            } })
        }
        @{
            Case = 'New-SafeguardScheduledAuditLogReport posts a full body with a schedule unchanged'
            Invoke = {
                New-SafeguardScheduledAuditLogReport -Body @{
                    Name = 'Password Report'; CategoryOption = 'Password'; ScheduleType = 'Weekly'; TimeZoneId = 'UTC'
                    RepeatInterval = 1; RepeatDaysOfWeek = @('Monday'); StartHour = 6; StartMinute = 0; SerializationFormat = 'Json'
                }
            }
            Requests = @(@{ Route = 'POST Me/ScheduledAuditLogReports'; Body = @{
                Name = 'Password Report'; CategoryOption = 'Password'; ScheduleType = 'Weekly'; TimeZoneId = 'UTC'
                RepeatInterval = 1; RepeatDaysOfWeek = @('Monday'); StartHour = 6; StartMinute = 0; SerializationFormat = 'Json'
            } })
        }
        @{
            Case = 'Edit-SafeguardScheduledAuditLogReport reads a report by ID and puts it back unchanged'
            Invoke = { Edit-SafeguardScheduledAuditLogReport 42 }
            Requests = @(
                @{ Route = 'GET Me/ScheduledAuditLogReports/42'; Response = $report }
                @{ Route = 'PUT Me/ScheduledAuditLogReports/42'; Body = $report }
            )
        }
        @{
            Case = 'Edit-SafeguardScheduledAuditLogReport puts a piped report to its own ID'
            Invoke = {
                $edited = [pscustomobject]$Report
                $edited.Description = 'Updated'
                $edited | Edit-SafeguardScheduledAuditLogReport
            }
            Requests = @(@{ Route = 'PUT Me/ScheduledAuditLogReports/42'; Body = @{
                Id = 42; Name = 'Weekly Logins'; Description = 'Updated'; CreatedByUserId = 3
                ScheduleType = 'Weekly'; TimeZoneId = 'UTC'; RepeatInterval = 1; RepeatDaysOfWeek = @('Monday', 'Friday')
                TimeOfDayType = 'Instant'; StartHour = 6; StartMinute = 30; SerializationFormat = 'Csv'; CategoryOption = 'Login'
                DateRangeType = 'LastWeek'; IncludeDetailsOption = $false; FilterOption = $null
            } })
        }
        @{
            Case = 'Edit-SafeguardScheduledAuditLogReport requires a report ID or object without a request'
            Invoke = { Edit-SafeguardScheduledAuditLogReport }
            Requests = @()
            Throws = 'You must specify a ReportId or pipe a report object'
        }
        @{
            Case = 'Remove-SafeguardScheduledAuditLogReport deletes the report by ID'
            Invoke = { Remove-SafeguardScheduledAuditLogReport 42 }
            Requests = @(@{ Route = 'DELETE Me/ScheduledAuditLogReports/42' })
        }
        @{
            Case = 'Invoke-SafeguardScheduledAuditLogReport posts the execute action'
            Invoke = { Invoke-SafeguardScheduledAuditLogReport -ReportId 42 }
            Requests = @(@{ Route = 'POST Me/ScheduledAuditLogReports/42/Execute'; Response = @(@{ Id = 'a1'; EventName = 'UserLogin' }) })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
