# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

function Get-DiscoveryScheduleFixture {
    param([hashtable]$Change = @{})

    $fixture = @{
        Id = 5; Name = 'Nightly'; Description = 'Nightly scan'; AssetPartitionId = 7; AssetPartitionName = 'Unix Servers'
        DiscoveryType = 'Unix'; DirectoryId = $null; DirectoryName = $null; AssetsCount = 4
        ScheduleDiscoverServices = $true; AutoConfigureDependentSystems = $false
        AccountDiscoveryRules = @(@{ Name = 'All Unix'; AutoManageDiscoveredAccounts = $false; UnixAccountDiscoveryProperties = @{ RuleType = 'FindAll' } })
        CreatedByUserId = 2; CreatedByUserDisplayName = 'Admin'
        ScheduleType = 'Daily'; TimeZoneId = 'UTC'; TimeZoneDisplayName = '(UTC) Coordinated Universal Time'; RepeatInterval = 1
        RepeatMonthlyScheduleType = $null; RepeatWeekOfMonth = $null; RepeatDayOfWeek = $null; RepeatDayOfMonth = $null
        RepeatDaysOfWeek = @(); TimeOfDayType = 'Instant'; StartHour = 1; StartMinute = 0; TimeOfDayIntervals = @()
    }
    foreach ($key in $Change.Keys) { $fixture[$key] = $Change[$key] }
    $fixture
}

$partitionByName = @{
    Route = 'GET AssetPartitions'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Unix Servers'" }
    Response = @(@{ Id = 7; Name = 'Unix Servers' })
}
$scheduleScope = @{
    Route = 'GET AssetPartitions/7/AccountDiscoverySchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 5' }; Response = @(@{ Id = 5 })
}
$defaultScheduleScope = @{
    Route = 'GET AssetPartitions/-1/AccountDiscoverySchedules'; Query = @{ fields = 'Id'; filter = 'Id eq 5' }; Response = @(@{ Id = 5 })
}
$scheduleByName = @{
    Route = 'GET AssetPartitions/7/AccountDiscoverySchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Nightly'" }
    Response = @(@{ Id = 5; Name = 'Nightly' })
}
$scheduleRead = @{ Route = 'GET AssetPartitions/7/AccountDiscoverySchedules/5'; Response = (Get-DiscoveryScheduleFixture) }
$asset42 = @{ Id = 42; Name = 'db01'; NetworkAddress = '10.0.0.42'; AssetPartitionId = 7; PlatformId = 188 }
$asset43 = @{ Id = 43; Name = 'web01'; NetworkAddress = '10.0.0.43'; AssetPartitionId = 7; PlatformId = 188 }
$assetByName = @{
    Route = 'GET AssetPartitions/7/Assets'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'linux01'" }
    Response = @(@{ Id = 42; Name = 'linux01'; NetworkAddress = '10.0.0.42' })
}
$assetScope = @{
    Route = 'GET AssetPartitions/7/Assets'; Query = @{ fields = 'Id'; filter = 'Id eq 42 and AssetPartitionId eq 7' }; Response = @(@{ Id = 42 })
}
$ruleAdd = 'POST AssetPartitions/7/AccountDiscoverySchedules/5/Rules/Add'

Describe 'Account discovery request shape' -ForEach @(@{
    Modules = @('discovery', 'assets', 'assetpartitions')
    Cases = @(
        @{
            Case = 'New-SafeguardAccountDiscoverySchedule posts defaults to the default partition'
            Invoke = { New-SafeguardAccountDiscoverySchedule 'Unix Nightly' -DiscoveryType Unix }
            Requests = @(@{ Route = 'POST AssetPartitions/-1/AccountDiscoverySchedules'; Body = @{
                Name = 'Unix Nightly'; DiscoveryType = 'Unix'; ScheduleDiscoverServices = $false; AutoConfigureDependentSystems = $false
            } })
        }
        @{
            Case = 'New-SafeguardAccountDiscoverySchedule posts a directory schedule with a weekly timing in a named partition'
            Invoke = {
                New-SafeguardAccountDiscoverySchedule -AssetPartition 'Unix Servers' 'AD Weekly' -DiscoveryType Directory -DirectoryId 12 `
                    -Description 'Weekly AD scan' -ScheduleDiscoverServices -AutoConfigureDependentSystems `
                    -Schedule (New-SafeguardScheduleWeekly -RepeatDaysOfWeek Monday, Thursday -StartTime '02:30' -TimeZone 'UTC')
            }
            Requests = @(
                $partitionByName
                @{ Route = 'POST AssetPartitions/7/AccountDiscoverySchedules'; Body = @{
                    Name = 'AD Weekly'; Description = 'Weekly AD scan'; DiscoveryType = 'Directory'; DirectoryId = 12
                    ScheduleDiscoverServices = $true; AutoConfigureDependentSystems = $true
                    TimeZoneId = 'UTC'; ScheduleType = 'Weekly'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                    RepeatDaysOfWeek = @('Monday', 'Thursday'); StartHour = 2; StartMinute = 30
                } }
            )
        }
        @{
            Case = 'New-SafeguardAccountDiscoverySchedule keeps a midnight monthly-by-day timing'
            Invoke = {
                New-SafeguardAccountDiscoverySchedule -AssetPartitionId 7 'Month End' -DiscoveryType Windows `
                    -Schedule (New-SafeguardScheduleMonthlyByDay -DayOfMonth 28 -StartHour 0 -StartMinute 0 -TimeZone 'Coordinated Universal Time')
            }
            Requests = @(@{ Route = 'POST AssetPartitions/7/AccountDiscoverySchedules'; Body = @{
                Name = 'Month End'; DiscoveryType = 'Windows'; ScheduleDiscoverServices = $false; AutoConfigureDependentSystems = $false
                TimeZoneId = 'UTC'; ScheduleType = 'Monthly'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                RepeatMonthlyScheduleType = 'DayOfMonth'; RepeatDayOfMonth = 28; StartHour = 0; StartMinute = 0
            } })
        }
        @{
            Case = 'Edit-SafeguardAccountDiscoverySchedule updates a named schedule and preserves unrelated fields'
            Invoke = {
                Edit-SafeguardAccountDiscoverySchedule -AssetPartitionId 7 'Nightly' -Description 'Monthly scan' -ScheduleDiscoverServices:$false `
                    -Schedule (New-SafeguardScheduleMonthlyByDayOfWeek -WeekOfMonth Last -DayOfWeekOfMonth Saturday -StartHour 23 -StartMinute 15 `
                                   -TimeZone 'Mountain Standard Time')
            }
            Requests = @(
                $scheduleByName
                $scheduleRead
                @{ Route = 'PUT AssetPartitions/7/AccountDiscoverySchedules/5'; Body = (Get-DiscoveryScheduleFixture @{
                    Description = 'Monthly scan'; ScheduleDiscoverServices = $false
                    TimeZoneId = 'Mountain Standard Time'; ScheduleType = 'Monthly'; RepeatInterval = 1; TimeOfDayType = 'Instant'
                    RepeatMonthlyScheduleType = 'DayOfWeekOfMonth'; RepeatWeekOfMonth = 'Last'; RepeatDayOfWeek = 'Saturday'
                    StartHour = 23; StartMinute = 15
                }) }
            )
        }
        @{
            Case = 'Edit-SafeguardAccountDiscoverySchedule by ID writes to the partition of the read schedule'
            Invoke = { Edit-SafeguardAccountDiscoverySchedule 5 -AutoConfigureDependentSystems }
            Requests = @(
                @{ Route = 'GET AssetPartitions/AccountDiscoverySchedules/5'; Response = (Get-DiscoveryScheduleFixture) }
                @{ Route = 'PUT AssetPartitions/7/AccountDiscoverySchedules/5'; Body = (Get-DiscoveryScheduleFixture @{ AutoConfigureDependentSystems = $true }) }
            )
        }
        @{
            Case = 'Edit-SafeguardAccountDiscoverySchedule puts a piped schedule object without reading it'
            Invoke = {
                [pscustomobject]@{ Id = 9; AssetPartitionId = 3; Name = 'Piped'; DiscoveryType = 'Unix'; ScheduleDiscoverServices = $false } |
                    Edit-SafeguardAccountDiscoverySchedule
            }
            Requests = @(@{ Route = 'PUT AssetPartitions/3/AccountDiscoverySchedules/9'; Body = @{
                Id = 9; AssetPartitionId = 3; Name = 'Piped'; DiscoveryType = 'Unix'; ScheduleDiscoverServices = $false
            } })
        }
        @{
            Case = 'Remove-SafeguardAccountDiscoverySchedule deletes by ID in the default partition'
            Invoke = { Remove-SafeguardAccountDiscoverySchedule 5 }
            Requests = @($defaultScheduleScope, @{ Route = 'DELETE AssetPartitions/-1/AccountDiscoverySchedules/5' })
        }
        @{
            Case = 'Remove-SafeguardAccountDiscoverySchedule resolves a named schedule in a named partition'
            Invoke = { Remove-SafeguardAccountDiscoverySchedule -AssetPartition 'Unix Servers' 'Nightly' }
            Requests = @($partitionByName, $scheduleByName, @{ Route = 'DELETE AssetPartitions/7/AccountDiscoverySchedules/5' })
        }
        @{
            Case = 'Rename-SafeguardAccountDiscoverySchedule changes only the name of a schedule read by ID'
            Invoke = { Rename-SafeguardAccountDiscoverySchedule 5 'Renamed' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/AccountDiscoverySchedules/5'; Response = (Get-DiscoveryScheduleFixture) }
                @{ Route = 'PUT AssetPartitions/7/AccountDiscoverySchedules/5'; Body = (Get-DiscoveryScheduleFixture @{ Name = 'Renamed' }) }
            )
        }
        @{
            Case = 'Rename-SafeguardAccountDiscoverySchedule resolves a named schedule in a named partition'
            Invoke = { Rename-SafeguardAccountDiscoverySchedule -AssetPartition 'Unix Servers' 'Nightly' -NewName 'Renamed' }
            Requests = @(
                $partitionByName
                $scheduleByName
                $scheduleRead
                @{ Route = 'PUT AssetPartitions/7/AccountDiscoverySchedules/5'; Body = (Get-DiscoveryScheduleFixture @{ Name = 'Renamed' }) }
            )
        }
        @{
            Case = 'Copy-SafeguardAccountDiscoverySchedule posts a renamed copy with no ID or assets'
            Invoke = { Copy-SafeguardAccountDiscoverySchedule -AssetPartitionId 7 5 'Nightly Copy' }
            Requests = @(
                $scheduleScope
                $scheduleRead
                @{ Route = 'POST AssetPartitions/7/AccountDiscoverySchedules'; Body = (Get-DiscoveryScheduleFixture @{
                    Id = 0; Name = 'Nightly Copy'; AssetsCount = 0
                }) }
            )
        }
        @{
            Case = 'Copy-SafeguardAccountDiscoverySchedule copies a named schedule within the default partition'
            Invoke = { Copy-SafeguardAccountDiscoverySchedule 'Nightly' -CopyName 'Nightly Copy' }
            Requests = @(
                @{ Route = 'GET AssetPartitions/-1/AccountDiscoverySchedules'; Query = @{ fields = 'Id,Name'; filter = "Name ieq 'Nightly'" }
                   Response = @(@{ Id = 5; Name = 'Nightly' }) }
                @{ Route = 'GET AssetPartitions/-1/AccountDiscoverySchedules/5'
                   Response = (Get-DiscoveryScheduleFixture @{ AssetPartitionId = -1; AssetPartitionName = 'Macrocosm' }) }
                @{ Route = 'POST AssetPartitions/-1/AccountDiscoverySchedules'; Body = (Get-DiscoveryScheduleFixture @{
                    Id = 0; Name = 'Nightly Copy'; AssetsCount = 0; AssetPartitionId = -1; AssetPartitionName = 'Macrocosm'
                }) }
            )
        }
        @{
            Case = 'Add-SafeguardAccountDiscoveryScheduleAsset posts resolved assets by ID and name'
            Invoke = { Add-SafeguardAccountDiscoveryScheduleAsset -AssetPartitionId 7 -Schedule 5 -AssetsToAdd 42, 'web01' }
            Requests = @(
                $scheduleScope
                @{ Route = 'GET Assets/42'; Response = $asset42 }
                @{ Route = 'GET Assets'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'web01'" }
                   Response = @(@{ Id = 43; Name = 'web01'; NetworkAddress = '10.0.0.43' }) }
                @{ Route = 'GET Assets/43'; Response = $asset43 }
                @{ Route = 'POST AssetPartitions/7/AccountDiscoverySchedules/5/Assets/Add'; Body = @($asset42, $asset43) }
            )
        }
        @{
            Case = 'Remove-SafeguardAccountDiscoveryScheduleAsset posts a one-asset array for a named schedule'
            Invoke = { Remove-SafeguardAccountDiscoveryScheduleAsset -AssetPartitionId 7 'Nightly' 42 }
            Requests = @(
                $scheduleByName
                @{ Route = 'GET Assets/42'; Response = $asset42 }
                @{ Route = 'POST AssetPartitions/7/AccountDiscoverySchedules/5/Assets/Remove'; Body = @($asset42) }
            )
        }
        @{
            Case = 'Add-SafeguardAccountDiscoveryRule posts a named rule from attributes'
            Invoke = { Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 -RuleName 'Everything' -AutoManageDiscoveredAccounts }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{ Name = 'Everything'; AutoManageDiscoveredAccounts = $true }) })
        }
        @{
            Case = 'Add-SafeguardAccountDiscoveryRule posts each piped rule object separately'
            Invoke = {
                @(
                    @{ Name = 'First'; AutoManageDiscoveredAccounts = $false; AccountTemplate = @{ ProfileId = 3; AllowPasswordRelease = $true } }
                    [pscustomobject]@{ Name = 'Second'; AutoManageDiscoveredAccounts = $true }
                ) | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @(
                $scheduleScope
                @{ Route = $ruleAdd; Body = @(@{
                    Name = 'First'; AutoManageDiscoveredAccounts = $false; AccountTemplate = @{ ProfileId = 3; AllowPasswordRelease = $true }
                }) }
                $scheduleScope
                @{ Route = $ruleAdd; Body = @(@{ Name = 'Second'; AutoManageDiscoveredAccounts = $true }) }
            )
        }
        @{
            Case = 'Remove-SafeguardAccountDiscoveryRule posts the full matching rule read from the schedule'
            Invoke = { Remove-SafeguardAccountDiscoveryRule 5 -RuleName 'old rule' }
            Requests = @(
                $defaultScheduleScope
                $defaultScheduleScope
                @{ Route = 'GET AssetPartitions/-1/AccountDiscoverySchedules/5/Rules'; Response = @(
                    @{ Name = 'Keep'; AutoManageDiscoveredAccounts = $false; UnixAccountDiscoveryProperties = @{ RuleType = 'FindAll' } }
                    @{ Name = 'Old Rule'; AutoManageDiscoveredAccounts = $true; UnixAccountDiscoveryProperties = @{
                        RuleType = 'PropertyConstraint'; PropertyConstraintProperties = @{ NameFilter = '^old' }
                    } }
                ) }
                @{ Route = 'POST AssetPartitions/-1/AccountDiscoverySchedules/5/Rules/Remove'; Body = @(@{
                    Name = 'Old Rule'; AutoManageDiscoveredAccounts = $true; UnixAccountDiscoveryProperties = @{
                        RuleType = 'PropertyConstraint'; PropertyConstraintProperties = @{ NameFilter = '^old' }
                    }
                }) }
            )
        }
        @{
            Case = 'Remove-SafeguardAccountDiscoveryRule does not post when the rule is missing'
            Invoke = { Remove-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 -RuleName 'Missing' }
            Requests = @(
                $scheduleScope
                $scheduleScope
                @{ Route = 'GET AssetPartitions/7/AccountDiscoverySchedules/5/Rules'; Response = @(@{ Name = 'Keep'; AutoManageDiscoveredAccounts = $false }) }
            )
            Throws = "Unable to find account discovery rule 'Missing' on schedule (Id=5)"
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleUnix builds a find-all rule'
            Invoke = { New-SafeguardAccountDiscoveryRuleUnix 'All Unix' -FindAll -AutoManageDiscoveredAccounts | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'All Unix'; AutoManageDiscoveredAccounts = $true; UnixAccountDiscoveryProperties = @{ RuleType = 'FindAll' }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleUnix builds property constraints with ID range lists'
            Invoke = {
                $rule = New-SafeguardAccountDiscoveryRuleUnix 'Service' -NameFilter '^svc' -GroupFilter 'wheel' -UidFilter '0', '500-999' -GidFilter '10'
                Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 -RuleObject $rule
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Service'; AutoManageDiscoveredAccounts = $false; UnixAccountDiscoveryProperties = @{
                    RuleType = 'PropertyConstraint'
                    PropertyConstraintProperties = @{ NameFilter = '^svc'; GroupFilter = 'wheel'; UidFilter = @('0', '500-999'); GidFilter = @('10') }
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleWindows builds property constraints with RID and GID lists'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleWindows 'Built-in' -NameFilter 'Admin' -GroupFilter 'Administrators' -RidFilter '500', '501' -GidFilter '544' |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Built-in'; AutoManageDiscoveredAccounts = $false; WindowsAccountDiscoveryProperties = @{
                    RuleType = 'PropertyConstraint'
                    PropertyConstraintProperties = @{ NameFilter = 'Admin'; GroupFilter = 'Administrators'; RidFilter = @('500', '501'); GidFilter = @('544') }
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleWindows builds a find-all rule'
            Invoke = { New-SafeguardAccountDiscoveryRuleWindows 'All Windows' -FindAll | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'All Windows'; AutoManageDiscoveredAccounts = $false; WindowsAccountDiscoveryProperties = @{ RuleType = 'FindAll' }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleDirectory builds a name search with base and scope'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleDirectory 'Service Accounts' -SearchByName -SearchName 'svc_' `
                    -SearchBase 'OU=Service,DC=corp,DC=local' -SearchScope OneLevel -AutoManageDiscoveredAccounts |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Service Accounts'; AutoManageDiscoveredAccounts = $true; DirectoryAccountDiscoveryProperties = @{
                    RuleType = 'Name'; SearchName = 'svc_'; SearchNameType = 'StartsWith'
                    SearchBase = 'OU=Service,DC=corp,DC=local'; SearchScope = 'OneLevel'
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleDirectory builds a group search with a one-item group list'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleDirectory 'Admins' -SearchByGroup -Groups 'CN=Domain Admins,CN=Users,DC=corp,DC=local' |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Admins'; AutoManageDiscoveredAccounts = $false; DirectoryAccountDiscoveryProperties = @{
                    RuleType = 'Group'; Groups = @('CN=Domain Admins,CN=Users,DC=corp,DC=local')
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleDirectory builds an LDAP filter rule'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleDirectory 'Custom' -SearchByLdapFilter -LdapFilter '(&(objectClass=user)(adminCount=1))' -SearchScope SubTree |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Custom'; AutoManageDiscoveredAccounts = $false; DirectoryAccountDiscoveryProperties = @{
                    RuleType = 'LdapFilter'; LdapFilter = '(&(objectClass=user)(adminCount=1))'; SearchScope = 'SubTree'
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleDirectory builds every property constraint'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleDirectory 'Constrained' -NameFilter '^adm' -GroupFilter 'IT' -UidFilter '1000-2000' `
                    -RidFilter '500' -GidFilter '100', '200' -PrimaryGidFilter '513' -SearchBase 'DC=corp,DC=local' |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Constrained'; AutoManageDiscoveredAccounts = $false; DirectoryAccountDiscoveryProperties = @{
                    RuleType = 'PropertyConstraint'; SearchBase = 'DC=corp,DC=local'
                    PropertyConstraintProperties = @{
                        NameFilter = '^adm'; GroupFilter = 'IT'; UidFilter = @('1000-2000'); RidFilter = @('500')
                        GidFilter = @('100', '200'); PrimaryGidFilter = @('513')
                    }
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleSps builds find-all and constraint rules'
            Invoke = {
                @(
                    New-SafeguardAccountDiscoveryRuleSps 'All SPS' -FindAll
                    New-SafeguardAccountDiscoveryRuleSps 'SPS Admins' -NameFilter '^admin' -GroupFilter 'ops' -AutoManageDiscoveredAccounts
                ) | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @(
                $scheduleScope
                @{ Route = $ruleAdd; Body = @(@{ Name = 'All SPS'; AutoManageDiscoveredAccounts = $false; SpsAccountDiscoveryProperties = @{ RuleType = 'FindAll' } }) }
                $scheduleScope
                @{ Route = $ruleAdd; Body = @(@{
                    Name = 'SPS Admins'; AutoManageDiscoveredAccounts = $true; SpsAccountDiscoveryProperties = @{
                        RuleType = 'PropertyConstraint'; PropertyConstraintProperties = @{ NameFilter = '^admin'; GroupFilter = 'ops' }
                    }
                }) }
            )
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleStarlingConnect builds role constraints'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleStarlingConnect 'By Role' -NameFilter 'svc' -GroupFilter 'Ops' -RoleFilter 'admin' |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'By Role'; AutoManageDiscoveredAccounts = $false; StarlingConnectAccountDiscoveryProperties = @{
                    RuleType = 'PropertyConstraint'; PropertyConstraintProperties = @{ NameFilter = 'svc'; GroupFilter = 'Ops'; RoleFilter = 'admin' }
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleStarlingConnect builds a find-all rule'
            Invoke = { New-SafeguardAccountDiscoveryRuleStarlingConnect 'All Starling' -FindAll -AutoManageDiscoveredAccounts | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'All Starling'; AutoManageDiscoveredAccounts = $true; StarlingConnectAccountDiscoveryProperties = @{ RuleType = 'FindAll' }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleRoleBased builds role and permission constraints'
            Invoke = {
                New-SafeguardAccountDiscoveryRuleRoleBased 'Writers' -NameFilter 'app' -RoleFilter 'db_owner' -PermissionFilter 'INSERT|UPDATE' |
                    Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5
            }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'Writers'; AutoManageDiscoveredAccounts = $false; RoleBasedAccountDiscoveryProperties = @{
                    RuleType = 'PropertyConstraint'; PropertyConstraintProperties = @{ NameFilter = 'app'; RoleFilter = 'db_owner'; PermissionFilter = 'INSERT|UPDATE' }
                }
            }) })
        }
        @{
            Case = 'New-SafeguardAccountDiscoveryRuleRoleBased builds a find-all rule'
            Invoke = { New-SafeguardAccountDiscoveryRuleRoleBased 'All Roles' -FindAll | Add-SafeguardAccountDiscoveryRule -AssetPartitionId 7 5 }
            Requests = @($scheduleScope, @{ Route = $ruleAdd; Body = @(@{
                Name = 'All Roles'; AutoManageDiscoveredAccounts = $false; RoleBasedAccountDiscoveryProperties = @{ RuleType = 'FindAll' }
            }) })
        }
        @{
            Case = 'Import-SafeguardDiscoveredAccount posts an account template for a named asset'
            Invoke = {
                Import-SafeguardDiscoveredAccount -AssetPartitionId 7 'linux01' 'jsmith' -Description 'Managed' -ProfileId 3 `
                    -AllowPasswordRelease -AllowSessionRelease:$false
            }
            Requests = @($assetByName, @{ Route = 'POST AssetPartitions/7/DiscoveredAccounts/42/jsmith/Manage'; Body = @{
                Description = 'Managed'; ProfileId = 3; AllowPasswordRelease = $true; AllowSessionRelease = $false
            } })
        }
        @{
            Case = 'Import-SafeguardDiscoveredAccount posts only the SSH key release option for an asset ID'
            Invoke = { Import-SafeguardDiscoveredAccount -AssetPartitionId 7 42 'svc_backup' -AllowSshKeyRelease }
            Requests = @($assetScope, @{ Route = 'POST AssetPartitions/7/DiscoveredAccounts/42/svc_backup/Manage'; Body = @{ AllowSshKeyRelease = $true } })
        }
        @{
            Case = 'Import-SafeguardDiscoveredAccount sends no body without template options'
            Invoke = { Import-SafeguardDiscoveredAccount -AssetPartitionId 7 42 'jsmith' }
            Requests = @($assetScope, @{ Route = 'POST AssetPartitions/7/DiscoveredAccounts/42/jsmith/Manage' })
        }
        @{
            Case = 'Set-SafeguardDiscoveredAccountStatus posts the ignore action for a named asset'
            Invoke = { Set-SafeguardDiscoveredAccountStatus -AssetPartitionId 7 'linux01' 'nobody' -Action Ignore }
            Requests = @($assetByName, @{ Route = 'POST AssetPartitions/7/DiscoveredAccounts/42/nobody/Ignore' })
        }
        @{
            Case = 'Set-SafeguardDiscoveredAccountStatus posts the show action for an asset ID'
            Invoke = { Set-SafeguardDiscoveredAccountStatus -AssetPartitionId 7 42 'guest' -Action Show }
            Requests = @($assetScope, @{ Route = 'POST AssetPartitions/7/DiscoveredAccounts/42/guest/Show' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
