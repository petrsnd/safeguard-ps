# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$x1 = @{
    Name = 'X1'; MacAddress = '00:11:22:33:44:55'; Ipv4Address = '10.0.0.5'; Ipv4Netmask = '255.255.0.0'; Ipv4Gateway = '10.0.0.1'
    Ipv6Address = $null; Ipv6SubnetPrefixLength = 0; Ipv6Gateway = $null; DnsServers = @('10.0.0.2'); DnsSuffix = 'example.com'; VlanId = 0
}

Describe 'Networking request shape' -ForEach @(@{
    Modules = @('networking')
    Cases = @(
        @{
            Case = 'Set-SafeguardNetworkInterface reads the interface and changes only the bound fields'
            Invoke = { Set-SafeguardNetworkInterface x1 -Ipv4Address '10.1.1.5' -Ipv4NetMask '255.255.255.0' -DnsServers '10.1.1.2', '10.1.1.3' }
            Requests = @(
                @{ Service = 'Appliance'; Route = 'GET NetworkInterfaces/X1'; Response = $x1 }
                @{ Service = 'Appliance'; Route = 'PUT NetworkInterfaces/X1'; Body = @{
                       Name = 'X1'; MacAddress = '00:11:22:33:44:55'; Ipv4Address = '10.1.1.5'; Ipv4Netmask = '255.255.255.0'
                       Ipv4Gateway = '10.0.0.1'; Ipv6Address = $null; Ipv6SubnetPrefixLength = 0; Ipv6Gateway = $null
                       DnsServers = @('10.1.1.2', '10.1.1.3'); DnsSuffix = 'example.com'; VlanId = 0
                   } }
            )
        }
        @{
            Case = 'Set-SafeguardNetworkInterface sends a supplied network object without reading'
            Invoke = {
                Set-SafeguardNetworkInterface X0 -NoWait -NetworkObject ([pscustomobject]@{
                    Name = 'X0'; Ipv4Address = '10.2.0.5'; Ipv4Netmask = '255.255.255.0'; Ipv4Gateway = '10.2.0.1'; DnsServers = @('10.2.0.2')
                })
            }
            Requests = @(@{ Service = 'Appliance'; Route = 'PUT NetworkInterfaces/X0'; Body = @{
                Name = 'X0'; Ipv4Address = '10.2.0.5'; Ipv4Netmask = '255.255.255.0'; Ipv4Gateway = '10.2.0.1'; DnsServers = @('10.2.0.2')
            } })
        }
        @{
            Case = 'Set-SafeguardDnsSuffix puts the suffix list as domain names'
            Invoke = { Set-SafeguardDnsSuffix 'example.com', 'help.com' }
            Requests = @(@{ Service = 'Appliance'; Route = 'PUT NetworkDnsSuffixConfig'; Body = @{ DomainNames = @('example.com', 'help.com') } })
        }
        @{
            Case = 'Set-SafeguardDnsSuffix sends a single suffix as a one-item array'
            Invoke = { Set-SafeguardDnsSuffix 'example.com' }
            Requests = @(@{ Service = 'Appliance'; Route = 'PUT NetworkDnsSuffixConfig'; Body = @{ DomainNames = @('example.com') } })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
