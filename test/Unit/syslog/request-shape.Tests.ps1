# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$server = @{
    Id = 7; Name = 'Primary'; NetworkAddress = 'syslog.example.com'; Port = 6514; Protocol = 'Tcp'
    UseSslEncryption = $true; UseClientCertificate = $false; VerifySslCertificate = $true; TcpFraming = 'OctetCounting'
}

Describe 'Syslog server request shape' -ForEach @(@{
    Modules = @('syslog')
    Cases = @(
        @{
            Case = 'New-SafeguardSyslogServer defaults to a legacy UDP server named by its address'
            Invoke = { New-SafeguardSyslogServer 'syslog.example.com' }
            Requests = @(@{ Route = 'POST SyslogServers'; Body = @{
                Name = 'syslog.example.com'; NetworkAddress = 'syslog.example.com'; Port = 514; Protocol = 'LegacyUdp'
                UseSslEncryption = $false; UseClientCertificate = $false; VerifySslCertificate = $false
            } })
        }
        @{
            Case = 'New-SafeguardSyslogServer enables TLS when the server certificate is verified'
            Invoke = { New-SafeguardSyslogServer 'syslog.example.com' -Name 'Primary' -Port 6514 -Protocol Tcp -VerifyServerCertificate $true }
            Requests = @(@{ Route = 'POST SyslogServers'; Body = @{
                Name = 'Primary'; NetworkAddress = 'syslog.example.com'; Port = 6514; Protocol = 'Tcp'
                UseSslEncryption = $true; UseClientCertificate = $false; VerifySslCertificate = $true
            } })
        }
        @{
            Case = 'New-SafeguardSyslogServer enables TLS for client certificate authentication'
            Invoke = { New-SafeguardSyslogServer 'syslog.example.com' -Protocol Tcp -UseClientCertificate $true }
            Requests = @(@{ Route = 'POST SyslogServers'; Body = @{
                Name = 'syslog.example.com'; NetworkAddress = 'syslog.example.com'; Port = 514; Protocol = 'Tcp'
                UseSslEncryption = $true; UseClientCertificate = $true; VerifySslCertificate = $false
            } })
        }
        @{
            Case = 'Remove-SafeguardSyslogServer deletes by Id without a lookup'
            Invoke = { Remove-SafeguardSyslogServer 7 }
            Requests = @(@{ Route = 'DELETE SyslogServers/7' })
        }
        @{
            Case = 'Remove-SafeguardSyslogServer resolves a name before deleting'
            Invoke = { Remove-SafeguardSyslogServer 'Primary' }
            Requests = @(
                @{ Route = 'GET SyslogServers'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'Primary'" }
                   Response = @(@{ Id = 7; Name = 'Primary'; NetworkAddress = 'syslog.example.com' }) }
                @{ Route = 'DELETE SyslogServers/7' }
            )
        }
        @{
            Case = 'Remove-SafeguardSyslogServer falls back to the network address'
            Invoke = { Remove-SafeguardSyslogServer 'syslog.example.com' }
            Requests = @(
                @{ Route = 'GET SyslogServers'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "Name ieq 'syslog.example.com'" }
                   Response = @() }
                @{ Route = 'GET SyslogServers'; Query = @{ fields = 'Id,Name,NetworkAddress'; filter = "NetworkAddress ieq 'syslog.example.com'" }
                   Response = @(@{ Id = 7; Name = 'Primary'; NetworkAddress = 'syslog.example.com' }) }
                @{ Route = 'DELETE SyslogServers/7' }
            )
        }
        @{
            Case = 'Edit-SafeguardSyslogServer puts the whole server object to its Id'
            Invoke = { Edit-SafeguardSyslogServer ([pscustomobject]@{
                    Id = 7; Name = 'Primary'; NetworkAddress = 'syslog.example.com'; Port = 6514; Protocol = 'Tcp'
                    UseSslEncryption = $true; UseClientCertificate = $false; VerifySslCertificate = $true; TcpFraming = 'OctetCounting'
                })
            }
            Requests = @(@{ Route = 'PUT SyslogServers/7'; Body = $server })
        }
        @{
            Case = 'Edit-SafeguardSyslogServer accepts pipeline input'
            Invoke = {
                [pscustomobject]@{
                    Id = 7; Name = 'Primary'; NetworkAddress = 'syslog.example.com'; Port = 6514; Protocol = 'Tcp'
                    UseSslEncryption = $true; UseClientCertificate = $false; VerifySslCertificate = $true; TcpFraming = 'OctetCounting'
                } | Edit-SafeguardSyslogServer
            }
            Requests = @(@{ Route = 'PUT SyslogServers/7'; Body = $server })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
