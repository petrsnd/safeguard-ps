# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$platform = {
    param([hashtable]$Changes = @{}, [hashtable]$Session = @{}, [bool]$HasScript = $true)
    $sessionProperties = @{
        SupportsSessionManagement = $false; DefaultSshSessionPort = 0; DefaultRemoteDesktopSessionPort = 0; DefaultTelnetSessionPort = 0
    }
    foreach ($key in $Session.Keys) { $sessionProperties[$key] = $Session[$key] }
    $result = @{
        Id = 10001; Name = 'CustomLinux'; DisplayName = 'CustomLinux'; Description = 'Old'; PlatformType = 'Custom'; PlatformFamily = 'Custom'
        SessionFeatureProperties = $sessionProperties
        CustomScriptProperties = @{ HasScript = $HasScript; Parameters = @() }
    }
    foreach ($key in $Changes.Keys) { $result[$key] = $Changes[$key] }
    $result
}
$platformByName = @{
    Route = 'GET Platforms'; Query = @{ filter = "PlatformFamily eq 'Custom' and DisplayName icontains 'CustomLinux'"; orderby = 'Id' }
    Response = @(& $platform)
}
$platformById = @{ Route = 'GET Platforms/10001'; Response = (& $platform) }
$scriptText = '{"Id":"CustomLinux","CheckSystem":{"Parameters":[{"Port":{"Type":"Integer","DefaultValue":22}}],"Do":[]}}'
$scriptUpload = @{ Route = 'PUT Platforms/10001/Script/Raw'; JsonBody = $scriptText }
$scriptRead = @{ Route = 'GET Platforms/10001/Script/Raw'; Response = ($scriptText | ConvertFrom-Json) }
$scriptParameters = @(
    @{ Name = 'RequestTerminal'; Value = 'True'; Type = 'Boolean'; TaskName = 'CheckPassword' }
    @{ Name = 'RequestTerminal'; Value = 'True'; Type = 'Boolean'; TaskName = 'ChangePassword' }
    @{ Name = 'Timeout'; Value = '30'; Type = 'Integer'; TaskName = 'CheckPassword' }
)
$asset = {
    param([object[]]$Parameters = $scriptParameters, [bool]$SshTransport = $false, [object]$SshHostKey = $null)
    @{
        Id = 12; Name = 'host'; NetworkAddress = 'host.example.test'; PlatformId = 10001; AssetPartitionId = 7; Description = 'Keep'
        ConnectionProperties = @{ Port = 22; ServiceAccountCredentialType = 'None' }
        Platform = @{ ConnectionProperties = @{ SupportsSshTransport = $SshTransport } }
        SshHostKey = $SshHostKey
        CustomScriptParameters = $Parameters
    }
}

Describe 'Custom platform request shape' -ForEach @(@{
    Modules = @('customplatforms', 'assets', 'assetpartitions')
    Cases = @(
        @{
            Case = 'New-SafeguardCustomPlatform creates a custom platform whose display name defaults to the name'
            Invoke = { New-SafeguardCustomPlatform 'CustomLinux' -Description 'Desc' }
            Requests = @(@{
                Route = 'POST Platforms'
                Body = @{ Name = 'CustomLinux'; DisplayName = 'CustomLinux'; PlatformType = 'Custom'; PlatformFamily = 'Custom'; Description = 'Desc' }
                Response = (& $platform)
            })
        }
        @{
            Case = 'New-SafeguardCustomPlatform applies session settings by updating the created platform'
            Invoke = { New-SafeguardCustomPlatform 'CustomLinux' -DisplayName 'Custom Linux' -AllowSessionRequests -SshSessionPort 22 -RdpSessionPort 3389 }
            Requests = @(
                @{
                    Route = 'POST Platforms'
                    Body = @{ Name = 'CustomLinux'; DisplayName = 'Custom Linux'; PlatformType = 'Custom'; PlatformFamily = 'Custom' }
                    Response = (& $platform)
                }
                @{
                    Route = 'PUT Platforms/10001'
                    Body = (& $platform -Session @{ SupportsSessionManagement = $true; DefaultSshSessionPort = 22; DefaultRemoteDesktopSessionPort = 3389 })
                    Response = (& $platform)
                }
            )
        }
        @{
            Case = 'New-SafeguardCustomPlatform uploads the raw script file and returns the re-read platform'
            ScriptText = $scriptText
            Invoke = {
                $file = Join-Path $TestDrive 'new.json'
                [System.IO.File]::WriteAllText($file, $ScriptText)
                New-SafeguardCustomPlatform 'CustomLinux' -ScriptFile $file
            }
            Requests = @(
                @{
                    Route = 'POST Platforms'
                    Body = @{ Name = 'CustomLinux'; DisplayName = 'CustomLinux'; PlatformType = 'Custom'; PlatformFamily = 'Custom' }
                    Response = (& $platform -HasScript $false)
                }
                $scriptUpload
                $platformById
            )
        }
        @{
            Case = 'Edit-SafeguardCustomPlatform by ID changes only the requested fields of the read platform'
            Invoke = { Edit-SafeguardCustomPlatform 10001 -Description 'New' -DenySessionRequests -TelnetSessionPort 23 }
            Requests = @(
                @{ Route = 'GET Platforms/10001'; Response = (& $platform -Session @{ SupportsSessionManagement = $true; DefaultSshSessionPort = 22 }) }
                @{
                    Route = 'PUT Platforms/10001'
                    Body = (& $platform -Changes @{ Description = 'New' } -Session @{ DefaultSshSessionPort = 22; DefaultTelnetSessionPort = 23 })
                }
            )
        }
        @{
            Case = 'Edit-SafeguardCustomPlatform by name renames the platform and uploads a replacement script'
            ScriptText = $scriptText
            Invoke = {
                $file = Join-Path $TestDrive 'edit.json'
                [System.IO.File]::WriteAllText($file, $ScriptText)
                Edit-SafeguardCustomPlatform 'CustomLinux' -Name 'Renamed' -ScriptFile $file
            }
            Requests = @(
                $platformByName
                @{ Route = 'PUT Platforms/10001'; Body = (& $platform -Changes @{ Name = 'Renamed' }); Response = (& $platform -Changes @{ Name = 'Renamed' }) }
                $scriptUpload
                $platformById
            )
        }
        @{
            Case = 'Edit-SafeguardCustomPlatform puts a piped platform object unchanged'
            Invoke = {
                '{"Id":10001,"Name":"CustomLinux","PlatformFamily":"Custom","SessionFeatureProperties":{"SupportsSessionManagement":true}}' |
                    ConvertFrom-Json | Edit-SafeguardCustomPlatform
            }
            Requests = @(@{
                Route = 'PUT Platforms/10001'
                Body = @{ Id = 10001; Name = 'CustomLinux'; PlatformFamily = 'Custom'; SessionFeatureProperties = @{ SupportsSessionManagement = $true } }
            })
        }
        @{
            Case = 'Edit-SafeguardCustomPlatform rejects a piped built-in platform before any request'
            Invoke = { '{"Id":5,"DisplayName":"Linux","PlatformFamily":"Linux"}' | ConvertFrom-Json | Edit-SafeguardCustomPlatform }
            Throws = "Platform 'Linux' is not a custom platform (PlatformFamily=Linux)"
            Requests = @()
        }
        @{
            Case = 'Remove-SafeguardCustomPlatform by ID deletes without forceDelete'
            Invoke = { Remove-SafeguardCustomPlatform 10001 }
            Requests = @($platformById, @{ Route = 'DELETE Platforms/10001' })
        }
        @{
            Case = 'Remove-SafeguardCustomPlatform by name sends forceDelete'
            Invoke = { Remove-SafeguardCustomPlatform 'CustomLinux' -ForceDelete }
            Requests = @($platformByName, @{ Route = 'DELETE Platforms/10001'; Query = @{ forceDelete = $true } })
        }
        @{
            Case = 'Remove-SafeguardCustomPlatform refuses a built-in platform without deleting it'
            Invoke = { Remove-SafeguardCustomPlatform 5 }
            Throws = "Platform '5' is not a custom platform (PlatformFamily=Linux)"
            Requests = @(@{ Route = 'GET Platforms/5'; Response = @{ Id = 5; Name = 'Linux'; PlatformFamily = 'Linux' } })
        }
        @{
            Case = 'Export-SafeguardCustomPlatformScript by ID returns the raw script'
            Invoke = {
                $result = Export-SafeguardCustomPlatformScript 10001
                $result.Id | Should -Be 'CustomLinux'
                $result.CheckSystem.Parameters[0].Port.DefaultValue | Should -Be 22
            }
            Requests = @($platformById, $scriptRead)
        }
        @{
            Case = 'Export-SafeguardCustomPlatformScript by name writes the script JSON to OutFile'
            ScriptText = $scriptText
            Invoke = {
                $file = Join-Path $TestDrive 'export.json'
                Export-SafeguardCustomPlatformScript 'CustomLinux' -OutFile $file | Should -BeNullOrEmpty
                Get-Content -Path $file -Raw | ConvertFrom-Json | ConvertTo-Json -Depth 100 -Compress | Should -BeExactly $ScriptText
            }
            Requests = @($platformByName, $scriptRead)
        }
        @{
            Case = 'Export-SafeguardCustomPlatformScript does not request the script of a platform without one'
            Invoke = { Export-SafeguardCustomPlatformScript 10001 }
            Throws = "Custom platform 'CustomLinux' (Id=10001) does not have a script"
            Requests = @(@{ Route = 'GET Platforms/10001'; Response = (& $platform -HasScript $false) })
        }
        @{
            Case = 'Import-SafeguardCustomPlatformScript by name uploads the raw script and re-reads the platform by ID'
            ScriptText = $scriptText
            Invoke = {
                $file = Join-Path $TestDrive 'import.json'
                [System.IO.File]::WriteAllText($file, $ScriptText)
                Import-SafeguardCustomPlatformScript 'CustomLinux' $file
            }
            Requests = @($platformByName, $scriptUpload, $platformById)
        }
        @{
            Case = 'Import-SafeguardCustomPlatformScript by ID uploads the raw script'
            ScriptText = $scriptText
            Invoke = {
                $file = Join-Path $TestDrive 'import-id.json'
                [System.IO.File]::WriteAllText($file, $ScriptText)
                Import-SafeguardCustomPlatformScript -PlatformToEdit 10001 -ScriptFile $file
            }
            Requests = @($platformById, $scriptUpload, $platformById)
        }
        @{
            Case = 'New-SafeguardCustomPlatformAsset creates a password-managed asset in the default partition'
            Invoke = {
                New-SafeguardCustomPlatformAsset 10001 'host.example.test' -Port 2222 -ServiceAccountCredentialType Password `
                    -ServiceAccountName 'root' -ServiceAccountPassword (ConvertTo-SecureString 'pw' -AsPlainText -Force)
            }
            Requests = @(
                $platformById
                @{
                    Route = 'POST Assets'
                    Body = @{
                        Name = 'host.example.test'; Description = ''; NetworkAddress = 'host.example.test'; PlatformId = 10001; AssetPartitionId = -1
                        ConnectionProperties = @{ Port = 2222; ServiceAccountCredentialType = 'Password'; ServiceAccountName = 'root'; ServiceAccountPassword = 'pw' }
                    }
                    Response = (& $asset)
                }
            )
        }
        @{
            Case = 'New-SafeguardCustomPlatformAsset applies a task-specific script parameter override with GET-then-PUT'
            Invoke = {
                New-SafeguardCustomPlatformAsset 'CustomLinux' 'host.example.test' -DisplayName 'host' -Description 'Keep' -AssetPartitionId 7 `
                    -CustomScriptParameters @(@{ Name = 'RequestTerminal'; Value = 'False'; TaskName = 'CheckPassword' })
            }
            Requests = @(
                $platformByName
                @{
                    Route = 'POST Assets'
                    Body = @{
                        Name = 'host'; Description = 'Keep'; NetworkAddress = 'host.example.test'; PlatformId = 10001; AssetPartitionId = 7
                        ConnectionProperties = @{ ServiceAccountCredentialType = 'None' }
                    }
                    Response = (& $asset)
                }
                @{ Route = 'GET Assets/12'; Response = (& $asset) }
                @{
                    Route = 'PUT Assets/12'
                    Body = (& $asset -Parameters @(
                        @{ Name = 'RequestTerminal'; Value = 'False'; Type = 'Boolean'; TaskName = 'CheckPassword' }
                        $scriptParameters[1]
                        $scriptParameters[2]
                    ))
                    Response = (& $asset)
                }
            )
        }
        @{
            Case = 'New-SafeguardCustomPlatformAsset accepts the discovered SSH host key of an SSH-capable asset'
            Invoke = { New-SafeguardCustomPlatformAsset 10001 'host.example.test' -AcceptSshHostKey 6>$null }
            Requests = @(
                $platformById
                @{
                    Route = 'POST Assets'
                    Body = @{
                        Name = 'host.example.test'; Description = ''; NetworkAddress = 'host.example.test'; PlatformId = 10001; AssetPartitionId = -1
                        ConnectionProperties = @{ ServiceAccountCredentialType = 'None' }
                    }
                    Response = (& $asset -SshTransport $true)
                }
                @{ Route = 'POST Assets/12/DiscoverSshHostKey'; Response = @{ SshHostKey = 'fixture host key'; Fingerprint = 'fixture fingerprint' } }
                @{ Route = 'PUT Assets/12'; Body = (& $asset -SshTransport $true -SshHostKey @{ SshHostKey = 'fixture host key' }) }
            )
        }
        @{
            Case = 'Set-SafeguardCustomPlatformAssetParameter by ID updates the parameter for every task'
            Invoke = { Set-SafeguardCustomPlatformAssetParameter 12 'RequestTerminal' 'False' }
            Requests = @(
                @{ Route = 'GET Assets/12'; Response = (& $asset) }
                @{
                    Route = 'PUT Assets/12'
                    Body = (& $asset -Parameters @(
                        @{ Name = 'RequestTerminal'; Value = 'False'; Type = 'Boolean'; TaskName = 'CheckPassword' }
                        @{ Name = 'RequestTerminal'; Value = 'False'; Type = 'Boolean'; TaskName = 'ChangePassword' }
                        $scriptParameters[2]
                    ))
                }
            )
        }
        @{
            Case = 'Set-SafeguardCustomPlatformAssetParameter by name updates only the requested task'
            Invoke = { Set-SafeguardCustomPlatformAssetParameter 'host' 'RequestTerminal' 'False' -TaskName 'ChangePassword' }
            Requests = @(
                @{
                    Route = 'GET Assets'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'host'" }
                    Response = @(@{ Id = 12; Name = 'host'; NetworkAddress = 'host.example.test' })
                }
                @{ Route = 'GET Assets/12'; Response = (& $asset) }
                @{
                    Route = 'PUT Assets/12'
                    Body = (& $asset -Parameters @(
                        $scriptParameters[0]
                        @{ Name = 'RequestTerminal'; Value = 'False'; Type = 'Boolean'; TaskName = 'ChangePassword' }
                        $scriptParameters[2]
                    ))
                }
            )
        }
        @{
            Case = 'Set-SafeguardCustomPlatformAssetParameter does not update an asset without the parameter'
            Invoke = { Set-SafeguardCustomPlatformAssetParameter 12 'Missing' 'x' }
            Throws = "Unable to find custom script parameter 'Missing' on asset '12'"
            Requests = @(@{ Route = 'GET Assets/12'; Response = (& $asset) })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
