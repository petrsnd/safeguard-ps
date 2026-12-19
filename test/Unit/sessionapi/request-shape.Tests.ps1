# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

# Cmdlets built on Invoke-SafeguardSpsMethod are recorded at that boundary as Sps requests. Connecting,
# disconnecting, and Invoke-SafeguardSpsMethod itself are captured at Invoke-RestMethod.

BeforeAll {
    function Import-SgPsSpsUtility {
        # Get-Confirmation is imported locally at call time, so load it where Mock can find it.
        $module = (Get-Module safeguard-ps).NestedModules | Where-Object Name -eq 'sessionapi'
        & $module { Import-Module (Join-Path $ExecutionContext.SessionState.Module.ModuleBase 'ps-utilities.psm1') }
    }
}

$starlingInfo = @{
    Service = 'Sps'; Route = 'GET configuration/starling'
    Response = @{ body = @{ join_info = $null; remote_access = @{ enabled = $false; region = 'us' } } }
}

Describe 'SPS cmdlet request shape' -ForEach @(@{
    Modules = @()
    ManifestModules = @('sessionapi')
    SpsModules = @('sessionapi')
    Cases = @(
        @{
            Case = 'Open-SafeguardSpsTransaction posts a transaction'
            Invoke = { Open-SafeguardSpsTransaction }
            Requests = @(@{ Service = 'Sps'; Route = 'POST transaction'; Response = @{ body = @{ status = 'open' } } })
        }
        @{
            Case = 'Close-SafeguardSpsTransaction commits the transaction'
            Invoke = { Close-SafeguardSpsTransaction }
            Requests = @(@{ Service = 'Sps'; Route = 'PUT transaction'; Body = @{ status = 'commit' } })
        }
        @{
            Case = 'Clear-SafeguardSpsTransaction deletes the transaction'
            Invoke = { Clear-SafeguardSpsTransaction }
            Requests = @(@{ Service = 'Sps'; Route = 'DELETE transaction' })
        }
        @{
            Case = 'Remove-SafeguardSpsStarlingJoin deletes the Starling join'
            Invoke = { Remove-SafeguardSpsStarlingJoin }
            Requests = @(@{ Service = 'Sps'; Route = 'DELETE starling/join' })
        }
        @{
            Case = 'Enable-SafeguardSpsRemoteAccess puts the Starling configuration with remote access enabled in a transaction'
            Invoke = { Enable-SafeguardSpsRemoteAccess }
            Requests = @(
                @{
                    Service = 'Sps'; Route = 'GET configuration/starling'
                    Response = @{ body = @{ join_info = @{ instance = 'sps' }; remote_access = @{ enabled = $false; region = 'us' } } }
                }
                @{ Service = 'Sps'; Route = 'POST transaction' }
                @{
                    Service = 'Sps'; Route = 'PUT configuration/starling'
                    Body = @{ join_info = @{ instance = 'sps' }; remote_access = @{ enabled = $true; region = 'us' } }
                }
                @{ Service = 'Sps'; Route = 'PUT transaction'; Body = @{ status = 'commit' } }
            )
        }
        @{
            Case = 'Enable-SafeguardSpsRemoteAccess makes no change when remote access is already enabled'
            Invoke = { Enable-SafeguardSpsRemoteAccess -WarningAction SilentlyContinue }
            Requests = @(@{
                Service = 'Sps'; Route = 'GET configuration/starling'
                Response = @{ body = @{ remote_access = @{ enabled = $true } } }
            })
        }
        @{
            Case = 'Disable-SafeguardSpsRemoteAccess puts the Starling configuration with remote access disabled in a transaction'
            Invoke = { Disable-SafeguardSpsRemoteAccess }
            Requests = @(
                @{
                    Service = 'Sps'; Route = 'GET configuration/starling'
                    Response = @{ body = @{ join_info = @{ instance = 'sps' }; remote_access = @{ enabled = $true; region = 'us' } } }
                }
                @{ Service = 'Sps'; Route = 'POST transaction' }
                @{
                    Service = 'Sps'; Route = 'PUT configuration/starling'
                    Body = @{ join_info = @{ instance = 'sps' }; remote_access = @{ enabled = $false; region = 'us' } }
                }
                @{ Service = 'Sps'; Route = 'PUT transaction'; Body = @{ status = 'commit' } }
            )
        }
        @{
            Case = 'Disable-SafeguardSpsRemoteAccess makes no change when remote access is already disabled'
            Invoke = { Disable-SafeguardSpsRemoteAccess -WarningAction SilentlyContinue }
            Requests = @(@{
                Service = 'Sps'; Route = 'GET configuration/starling'
                Response = @{ body = @{ remote_access = @{ enabled = $false } } }
            })
        }
        @{
            Case = 'Invoke-SafeguardSpsStarlingJoinBrowser only reads when already joined'
            Invoke = {
                Mock Start-Process -ModuleName sessionapi {}
                Invoke-SafeguardSpsStarlingJoinBrowser
                Should -Invoke Start-Process -ModuleName sessionapi -Times 0 -Exactly
            }
            Requests = @(@{
                Service = 'Sps'; Route = 'GET configuration/starling'
                Response = @{ body = @{ join_info = @{ instance = 'sps' } } }
            })
        }
        # Read-Host -MaskInput requires PowerShell 7.1 or later, so the join path cannot run on Windows PowerShell.
        if ($PSVersionTable.PSEdition -eq 'Core') {
            @{
                Case = 'Invoke-SafeguardSpsStarlingJoinBrowser posts the join information with the pasted credentials'
                Invoke = {
                    Import-SgPsSpsUtility
                    Mock Get-Confirmation -ModuleName sessionapi { $true }
                    Mock Start-Process -ModuleName sessionapi {}
                    Mock Read-Host -ModuleName sessionapi { 'pasted-credential' } -ParameterFilter { $Prompt -eq 'Credential String' }
                    Mock Read-Host -ModuleName sessionapi { 'https://sts.example.test/token' } -ParameterFilter { $Prompt -eq 'Token Endpoint' }
                    Invoke-SafeguardSpsStarlingJoinBrowser -Environment stage -DataCenter eu
                    Should -Invoke Start-Process -ModuleName sessionapi -Times 1 -Exactly -ParameterFilter {
                        $FilePath -eq 'https://account-stage.cloud.oneidentity.eu/join/Safeguard/sps-instance/TIMS-1'
                    }
                }
                Requests = @(
                    $starlingInfo
                    @{
                        Service = 'Sps'; Route = 'GET starling/join'
                        Response = @{ body = @{ product_instance = 'sps-instance'; product_tims = 'TIMS-1' } }
                    }
                    @{
                        Service = 'Sps'; Route = 'POST starling/join'
                        Body = @{
                            product_instance = 'sps-instance'; product_tims = 'TIMS-1'; environment = 'stage'
                            token_endpoint = 'https://sts.example.test/token'; credential_string = 'pasted-credential'
                        }
                    }
                )
            }
        }
        @{
            Case = 'Import-SafeguardSpsFirmware uploads the ISO file'
            Invoke = { Import-SafeguardSpsFirmware 'TestDrive:\sps-7.5.0.iso' }
            Requests = @(@{
                Service = 'Sps'; Route = 'POST upload/firmware'
                Options = @{ InFile = 'TestDrive:\sps-7.5.0.iso'; ContentType = 'application/x-iso9660-image' }
            })
        }
        @{
            Case = 'Install-SafeguardSpsFirmware posts the slot and message'
            Invoke = { Install-SafeguardSpsFirmware -Slot 2 -Message 'Upgrading now' }
            Requests = @(@{ Service = 'Sps'; Route = 'POST firmware/upgrade'; Body = @{ slot_id = 2; message = 'Upgrading now' } })
        }
        @{
            Case = 'Install-SafeguardSpsUpgrade uploads, tests, and installs the matching slot, then waits for the version'
            Invoke = {
                Set-Content -LiteralPath 'TestDrive:\sps-7.5.0.iso' -Value 'iso'
                Mock Start-Sleep -ModuleName sessionapi {}
                Install-SafeguardSpsUpgrade 'TestDrive:\sps-7.5.0.iso' '7.5.0'
                Should -Invoke Start-Sleep -ModuleName sessionapi -Times 2 -Exactly
            }
            Requests = @(
                @{ Service = 'Sps'; Route = 'GET info'; Response = @{ body = @{ firmware_version = '7.4.0' } } }
                @{
                    Service = 'Sps'; Route = 'POST upload/firmware'
                    Options = @{ InFile = 'TestDrive:\sps-7.5.0.iso'; ContentType = 'application/x-iso9660-image' }
                }
                @{
                    Service = 'Sps'; Route = 'GET firmware/slots'
                    Response = @{ items = @(
                        @{ key = '0'; body = @{ version = '7.4.0' } }
                        @{ key = '1'; body = @{ version = '7.5.0' } }
                        @{ key = '2'; body = @{ version = '7.3.0' } }
                    ) }
                }
                @{ Service = 'Sps'; Route = 'POST firmware/test'; Body = @{ slot_id = 1 }; Response = @{ body = @{ test_summary = 'ok' }; key = 1 } }
                @{ Service = 'Sps'; Route = 'POST firmware/upgrade'; Body = @{ slot_id = 1; message = 'Upgrading SPS firmware to 7.5.0' } }
                @{ Service = 'Sps'; Route = 'GET info'; Response = @{ body = @{ firmware_version = '7.4.0' } } }
                @{ Service = 'Sps'; Route = 'GET info'; Response = @{ body = @{ firmware_version = '7.5.0' } } }
            )
        }
        @{
            Case = 'Install-SafeguardSpsUpgrade makes no change when the target version is installed'
            Invoke = { Install-SafeguardSpsUpgrade 'TestDrive:\sps-7.5.0.iso' '7.5.0' }
            Requests = @(@{ Service = 'Sps'; Route = 'GET info'; Response = @{ body = @{ firmware_version = '7.5.0' } } })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}

Describe 'SPS Web API request shape' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\UnitTestHelpers.psm1')
        Get-Module -All safeguard-ps, sessionapi | Remove-Module -Force
        Import-Module (Join-Path $PSScriptRoot '..\..\..\src\safeguard-ps.psd1')
        $script:SavedSpsSession = Get-Variable -Name SafeguardSpsSession -Scope Global -ErrorAction SilentlyContinue

        function Set-SgPsSpsSessionVariable {
            param([string]$Name, [object]$Value)
            # Invoke-RestMethod -SessionVariable assigns in its caller, the Connect helper holding SessionMaster.
            $module = (Get-Module safeguard-ps).NestedModules | Where-Object Name -eq 'sessionapi'
            & $module {
                param($Name, $Value)
                for ($scope = 0; $scope -lt 50; $scope++) {
                    if (Get-Variable -Name SessionMaster -Scope $scope -ErrorAction SilentlyContinue) {
                        Set-Variable -Name $Name -Value $Value -Scope $scope
                        return
                    }
                }
                throw 'The Connect helper scope was not found.'
            } $Name $Value
        }

        function ConvertTo-SgPsSortedJson {
            param($Value)
            # Compare JSON values without depending on property order.
            $sort = {
                param($Item)
                if ($null -eq $Item -or $Item -is [string] -or $Item -is [ValueType]) { return ,$Item }
                if ($Item -is [System.Collections.IDictionary] -or $Item -is [pscustomobject]) {
                    $shape = [ordered]@{}
                    $names = if ($Item -is [System.Collections.IDictionary]) { $Item.Keys } else { $Item.PSObject.Properties.Name }
                    foreach ($name in ($names | Sort-Object -CaseSensitive)) { $shape[$name] = & $sort $Item.$name }
                    return $shape
                }
                return ,@(foreach ($element in $Item) { & $sort $element })
            }
            ConvertTo-Json -InputObject (& $sort $Value) -Depth 100 -Compress
        }
    }

    AfterAll {
        if ($script:SavedSpsSession) { $global:SafeguardSpsSession = $script:SavedSpsSession.Value }
        else { Remove-Variable -Name SafeguardSpsSession -Scope Global -ErrorAction SilentlyContinue }
    }

    BeforeEach {
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
        $script:WebSession = New-Object Microsoft.PowerShell.Commands.WebRequestSession
        $script:RestResponse = $null
        $script:Requests = [System.Collections.Generic.List[object]]::new()
        Mock Invoke-RestMethod -ModuleName sessionapi {
            $headerCopy = @{}
            if ($Headers) { foreach ($key in $Headers.Keys) { $headerCopy[$key] = $Headers[$key] } }
            $script:Requests.Add([pscustomobject]@{
                Method = if ($PesterBoundParameters.ContainsKey('Method')) { "$Method" } else { $null }
                Uri = if ($Uri -is [uri]) { $Uri.OriginalString } else { "$Uri" }
                Headers = $headerCopy
                UserAgent = $UserAgent
                Body = if ($Body -is [byte[]]) { [System.Text.Encoding]::UTF8.GetString($Body) } else { $Body }
                WebSession = $WebSession
                SessionVariable = $SessionVariable
                CertificateThumbprint = $CertificateThumbprint
                InFile = $InFile
                OutFile = $OutFile
            })
            if ($SessionVariable) { Set-SgPsSpsSessionVariable $SessionVariable $script:WebSession }
            $script:RestResponse
        }
        Mock Read-Host -ModuleName sessionapi { throw 'Unexpected prompt' }
    }

    AfterEach {
        [System.Net.ServicePointManager]::ServerCertificateValidationCallback = $null
    }

    Context 'Connect-SafeguardSps' {
        BeforeEach {
            $script:RestResponse = [pscustomobject]@{ authentication = 'ok' }
        }

        It 'authenticates with a basic authorization header and stores the web session' -ForEach @(
            @{ Login = @{}; Uri = 'https://sps.test/api/authentication' }
            @{ Login = @{ LocalLogin = $true }; Uri = 'https://sps.test/api/authentication?login_method=local' }
            @{ Login = @{ LoginMethod = 'ldap' }; Uri = 'https://sps.test/api/authentication?login_method=ldap' }
        ) {
            $global:SafeguardSpsSession = $null
            $password = ConvertTo-SecureString 'P@ss:word' -AsPlainText -Force
            Connect-SafeguardSps 'sps.test' 'admin' -Password $password @Login 6>$null

            $script:Requests.Count | Should -Be 1
            $request = $script:Requests[0]
            $request.Method | Should -BeNullOrEmpty
            $request.Uri | Should -BeExactly $Uri
            $request.Headers.Keys | Should -Be @('Authorization')
            $request.Headers['Authorization'] | Should -BeExactly ('Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('admin:P@ss:word')))
            $request.UserAgent | Should -BeExactly 'PowerShell/6.0.0'
            $request.SessionVariable | Should -BeExactly 'HttpSession'
            $global:SafeguardSpsSession.Appliance | Should -BeExactly 'sps.test'
            [bool]$global:SafeguardSpsSession.Insecure | Should -BeFalse
            [object]::ReferenceEquals($global:SafeguardSpsSession.Session, $script:WebSession) | Should -BeTrue
        }

        It 'prompts for the password when it is not supplied' {
            Mock Read-Host -ModuleName sessionapi { ConvertTo-SecureString 'prompted' -AsPlainText -Force } -ParameterFilter { $Prompt -eq 'Password' -and $AsSecureString }
            Connect-SafeguardSps 'sps.test' 'admin' 6>$null

            $script:Requests[0].Headers['Authorization'] | Should -BeExactly ('Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('admin:prompted')))
            Should -Invoke Read-Host -ModuleName sessionapi -Times 1 -Exactly
        }

        It 'authenticates with a certificate thumbprint and the x509 login method' {
            $global:SafeguardSpsSession = $null
            Connect-SafeguardSps 'sps.test' -LoginMethod 'x509' -Thumbprint 'ABC123' 6>$null

            $script:Requests.Count | Should -Be 1
            $request = $script:Requests[0]
            $request.Uri | Should -BeExactly 'https://sps.test/api/authentication?type=x509&login_method=x509'
            $request.CertificateThumbprint | Should -BeExactly 'ABC123'
            $request.Headers.Count | Should -Be 0
            $request.UserAgent | Should -BeExactly 'PowerShell/6.0.0'
            $request.SessionVariable | Should -BeExactly 'HttpSession'
            [object]::ReferenceEquals($global:SafeguardSpsSession.Session, $script:WebSession) | Should -BeTrue
        }
    }

    Context 'Disconnect-SafeguardSps' {
        It 'clears the session without calling SPS' {
            $global:SafeguardSpsSession = @{ Appliance = 'sps.test'; Insecure = $false; Session = $script:WebSession }
            Disconnect-SafeguardSps 6>$null

            $global:SafeguardSpsSession | Should -BeNullOrEmpty
            $script:Requests.Count | Should -Be 0
        }
    }

    Context 'Invoke-SafeguardSpsMethod' {
        BeforeEach {
            $global:SafeguardSpsSession = @{ Appliance = 'sps.test'; Insecure = $false; Session = $script:WebSession }
        }

        It 'requires a connection' {
            $global:SafeguardSpsSession = $null
            { Invoke-SafeguardSpsMethod GET info } | Should -Throw 'This cmdlet requires that you log in with the Connect-SafeguardSps cmdlet'
            $script:Requests.Count | Should -Be 0
        }

        It 'gets with the session, JSON headers, and escaped query parameters' {
            $script:RestResponse = [pscustomobject]@{ body = [pscustomobject]@{ name = 'sps' }; meta = [pscustomobject]@{ href = '/api/info' } }
            $result = Invoke-SafeguardSpsMethod GET configuration/ssh/connections -Parameters @{ filter = 'name eq "a b"&c' }

            $script:Requests.Count | Should -Be 1
            $request = $script:Requests[0]
            $request.Method | Should -Be 'GET'
            $request.Uri | Should -BeExactly 'https://sps.test/api/configuration/ssh/connections?filter=name%20eq%20%22a%20b%22%26c'
            ConvertTo-SgPsSortedJson $request.Headers | Should -BeExactly (ConvertTo-SgPsSortedJson @{ Accept = 'application/json'; 'Content-type' = 'application/json' })
            $request.UserAgent | Should -BeExactly 'PowerShell/6.0.0'
            [object]::ReferenceEquals($request.WebSession, $script:WebSession) | Should -BeTrue
            $request.Body | Should -BeNullOrEmpty
            $result.meta.href | Should -BeExactly '/api/info'
        }

        It 'returns only the response body with -BodyOutput and the requested Accept header' {
            $script:RestResponse = [pscustomobject]@{ body = [pscustomobject]@{ admin_address = 'admin@example.test' }; meta = [pscustomobject]@{ href = '/x' } }
            $result = Invoke-SafeguardSpsMethod GET configuration/management/email -BodyOutput -Accept 'text/csv'

            $script:Requests[0].Uri | Should -BeExactly 'https://sps.test/api/configuration/management/email'
            $script:Requests[0].Headers['Accept'] | Should -BeExactly 'text/csv'
            $result.admin_address | Should -BeExactly 'admin@example.test'
            $result.PSObject.Properties.Name | Should -Be @('admin_address')
        }

        It 'returns the response as JSON with -JsonOutput' {
            $script:RestResponse = [pscustomobject]@{ body = [pscustomobject]@{ status = 'closed' } }
            $result = Invoke-SafeguardSpsMethod GET transaction -JsonOutput

            $script:Requests[0].Uri | Should -BeExactly 'https://sps.test/api/transaction'
            $result | Should -BeOfType ([string])
            ConvertTo-SgPsSortedJson (ConvertFrom-Json $result) | Should -BeExactly (ConvertTo-SgPsSortedJson @{ body = @{ status = 'closed' } })
        }

        It 'puts a body serialized as UTF-8 JSON without truncating nested values' {
            $body = @{ admin_address = 'admin@example.test'; nested = @{ level1 = @{ level2 = @{ level3 = 'deep' } } }; list = @('a', 'b') }
            Invoke-SafeguardSpsMethod PUT configuration/management/email -Body $body

            $request = $script:Requests[0]
            $request.Method | Should -Be 'PUT'
            $request.Uri | Should -BeExactly 'https://sps.test/api/configuration/management/email'
            ConvertTo-SgPsSortedJson $request.Headers | Should -BeExactly (ConvertTo-SgPsSortedJson @{ Accept = 'application/json'; 'Content-type' = 'application/json' })
            ConvertTo-SgPsSortedJson (ConvertFrom-Json $request.Body) | Should -BeExactly (ConvertTo-SgPsSortedJson $body)
            [object]::ReferenceEquals($request.WebSession, $script:WebSession) | Should -BeTrue
        }

        It 'posts a raw JSON body unchanged' {
            Invoke-SafeguardSpsMethod POST firmware/test -JsonBody '{"slot_id": 3}'

            $script:Requests[0].Method | Should -Be 'POST'
            $script:Requests[0].Uri | Should -BeExactly 'https://sps.test/api/firmware/test'
            $script:Requests[0].Body | Should -BeExactly '{"slot_id": 3}'
        }

        It 'posts an empty body when none is supplied' {
            Invoke-SafeguardSpsMethod POST transaction

            $script:Requests[0].Method | Should -Be 'POST'
            $script:Requests[0].Uri | Should -BeExactly 'https://sps.test/api/transaction'
            $script:Requests[0].Body | Should -BeExactly ''
        }

        It 'uploads a file with its content type' {
            Invoke-SafeguardSpsMethod POST upload/firmware -InFile 'TestDrive:\sps.iso' -ContentType 'application/x-iso9660-image'

            $request = $script:Requests[0]
            $request.Method | Should -Be 'POST'
            $request.Uri | Should -BeExactly 'https://sps.test/api/upload/firmware'
            $request.InFile | Should -BeExactly 'TestDrive:\sps.iso'
            $request.Headers['Content-type'] | Should -BeExactly 'application/x-iso9660-image'
            $request.Body | Should -BeNullOrEmpty
        }

        It 'downloads to a file' {
            Invoke-SafeguardSpsMethod GET troubleshooting/support-bundle/7/download -OutFile 'TestDrive:\bundle.tar.gz'

            $script:Requests[0].Method | Should -Be 'GET'
            $script:Requests[0].Uri | Should -BeExactly 'https://sps.test/api/troubleshooting/support-bundle/7/download'
            $script:Requests[0].OutFile | Should -BeExactly 'TestDrive:\bundle.tar.gz'
        }

        It 'deletes with extra headers merged into the defaults' {
            Invoke-SafeguardSpsMethod DELETE transaction -ExtraHeaders @{ 'X-Token' = 'token-1' }

            $request = $script:Requests[0]
            $request.Method | Should -Be 'DELETE'
            $request.Uri | Should -BeExactly 'https://sps.test/api/transaction'
            ConvertTo-SgPsSortedJson $request.Headers |
                Should -BeExactly (ConvertTo-SgPsSortedJson @{ Accept = 'application/json'; 'Content-type' = 'application/json'; 'X-Token' = 'token-1' })
        }
    }
}
