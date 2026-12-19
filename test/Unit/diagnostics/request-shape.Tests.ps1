# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$statusRead = @{ Route = 'GET DiagnosticPackage'; Service = 'Appliance' }

Describe 'Diagnostics request shape' -ForEach @(@{
    Modules = @('diagnostics')
    Cases = @(
        @{
            Case = 'Invoke-SafeguardPing sends the default echo count with the minimum timeout'
            Invoke = {
                Invoke-SafeguardPing 'host.example.com'
                Should -Invoke Invoke-SafeguardMethod -ModuleName diagnostics -Exactly -Times 1 -ParameterFilter { $Timeout -eq 300 }
            }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Ping'; Service = 'Appliance'
                Body = @{ NetworkAddress = 'host.example.com'; NumberEchoRequests = 4 }
                Response = 'Reply from host.example.com'
            })
        }
        @{
            Case = 'Invoke-SafeguardPing sends buffer size and no-fragment options and scales the timeout'
            Invoke = {
                Invoke-SafeguardPing '10.5.33.100' -Count 150 -Size 1200 -NoFrag
                Should -Invoke Invoke-SafeguardMethod -ModuleName diagnostics -Exactly -Times 1 -ParameterFilter { $Timeout -eq 450 }
            }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Ping'; Service = 'Appliance'
                Body = @{ NetworkAddress = '10.5.33.100'; NumberEchoRequests = 150; BufferSize = 1200; DontFragmentFlag = $true }
                Response = 'Reply from 10.5.33.100'
            })
        }
        @{
            Case = 'Invoke-SafeguardTelnet sends the address and port'
            Invoke = { Invoke-SafeguardTelnet '10.5.33.100' 22 }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Telnet'; Service = 'Appliance'
                Body = @{ NetworkAddress = '10.5.33.100'; Port = 22 }; Response = 'Connected'
            })
        }
        @{
            Case = 'Invoke-SafeguardNsLookup sends only the address by default'
            Invoke = { Invoke-SafeguardNsLookup 'host.example.com' }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Nslookup'; Service = 'Appliance'
                Body = @{ NetworkAddress = 'host.example.com' }; Response = 'Address: 10.5.33.100'
            })
        }
        @{
            Case = 'Invoke-SafeguardNsLookup sends the record type and query option'
            Invoke = { Invoke-SafeguardNsLookup 'example.com' -RecordType Mx -QueryOption UseTcpOnly }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Nslookup'; Service = 'Appliance'
                Body = @{ NetworkAddress = 'example.com'; RecordType = 'Mx'; QueryOption = 'UseTcpOnly' }; Response = 'mail.example.com'
            })
        }
        @{
            Case = 'Invoke-SafeguardArp posts without a body'
            Invoke = { Invoke-SafeguardArp }
            Requests = @(@{ Route = 'POST NetworkDiagnostics/Arp'; Service = 'Appliance'; Response = 'arp table' })
        }
        @{
            Case = 'Invoke-SafeguardNetstat posts without a body'
            Invoke = { Invoke-SafeguardNetstat }
            Requests = @(@{ Route = 'POST NetworkDiagnostics/Netstat'; Service = 'Appliance'; Response = 'netstat output' })
        }
        @{
            Case = 'Invoke-SafeguardShowRoutes posts without a body'
            Invoke = { Invoke-SafeguardShowRoutes }
            Requests = @(@{ Route = 'POST NetworkDiagnostics/Routes'; Service = 'Appliance'; Response = 'routing table' })
        }
        @{
            Case = 'Invoke-SafeguardCldapPing sends the domain as the network address'
            Invoke = { Invoke-SafeguardCldapPing 'example.com' }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/CldapPing'; Service = 'Appliance'
                Body = @{ NetworkAddress = 'example.com' }
                Response = @{
                    ClientSiteName = 'Default'; DnsForestName = 'example.com'; DcSiteName = 'Default'; DomainName = 'EXAMPLE'
                    DomainControllerName = 'dc1.example.com'; DomainControllerAddress = '10.5.33.10'
                }
            })
        }
        @{
            Case = 'Invoke-SafeguardTraceroute sends only the address by default'
            Invoke = { Invoke-SafeguardTraceroute '10.5.33.100' }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Traceroute'; Service = 'Appliance'
                Body = @{ NetworkAddress = '10.5.33.100' }; Response = 'trace output'
            })
        }
        @{
            Case = 'Invoke-SafeguardTraceroute maps hops, timeout, and name resolution options'
            Invoke = { Invoke-SafeguardTraceroute 'host.example.com' -MaxHops 15 -Timeout 3000 -ResolveNames }
            Requests = @(@{
                Route = 'POST NetworkDiagnostics/Traceroute'; Service = 'Appliance'
                Body = @{ NetworkAddress = 'host.example.com'; CountHops = 15; MillisecondTimeout = 3000; ResolveAddressesToHostnames = $true }
                Response = 'trace output'
            })
        }
        @{
            Case = 'Set-SafeguardDiagnosticPackage uploads the package file as an octet stream'
            Invoke = {
                $packagePath = Join-Path $TestDrive 'package.sgd'
                [System.IO.File]::WriteAllBytes($packagePath, [byte[]](1, 2, 3, 4))
                Set-SafeguardDiagnosticPackage $packagePath
                Should -Invoke Invoke-SafeguardMethod -ModuleName diagnostics -Exactly -Times 1 -ParameterFilter {
                    $InFile -eq $packagePath -and $ContentType -eq 'application/octet-stream'
                }
            }
            Requests = @(@{ Route = 'POST DiagnosticPackage'; Service = 'Appliance' })
        }
        @{
            Case = 'Invoke-SafeguardDiagnosticPackage with NoWait only executes the package'
            Invoke = {
                Mock Start-Sleep -ModuleName diagnostics {}
                Invoke-SafeguardDiagnosticPackage -NoWait
                Should -Invoke Start-Sleep -ModuleName diagnostics -Exactly -Times 0
            }
            Requests = @(@{ Route = 'POST DiagnosticPackage/Execute'; Service = 'Appliance' })
        }
        @{
            Case = 'Invoke-SafeguardDiagnosticPackage stops polling when the package is already completed'
            Invoke = {
                Mock Start-Sleep -ModuleName diagnostics {}
                Mock Write-Host -ModuleName diagnostics {}
                Invoke-SafeguardDiagnosticPackage
            }
            Requests = @(
                @{ Route = 'POST DiagnosticPackage/Execute'; Service = 'Appliance' }
                $statusRead + @{ Response = @{ StatusData = @{ Status = 'Completed' }; ManifestData = @{ Name = 'Diag' } } }
            )
        }
        @{
            Case = 'Invoke-SafeguardDiagnosticPackage polls until the package completes'
            Invoke = {
                Mock Start-Sleep -ModuleName diagnostics {}
                Mock Write-Host -ModuleName diagnostics {}
                Invoke-SafeguardDiagnosticPackage
            }
            Requests = @(
                @{ Route = 'POST DiagnosticPackage/Execute'; Service = 'Appliance' }
                $statusRead + @{ Response = @{ StatusData = @{ Status = 'Executing' }; ManifestData = @{ Name = 'Diag' } } }
                $statusRead + @{ Response = @{ StatusData = @{ Status = 'Completed' }; ManifestData = @{ Name = 'Diag' } } }
            )
        }
        @{
            Case = 'Clear-SafeguardDiagnosticPackage deletes the staged package'
            Invoke = { Clear-SafeguardDiagnosticPackage }
            Requests = @(@{ Route = 'DELETE DiagnosticPackage'; Service = 'Appliance' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
