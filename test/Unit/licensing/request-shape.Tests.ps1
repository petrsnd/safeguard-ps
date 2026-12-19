# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$stageLicense = @{
    Route = 'POST Licenses'; Body = @{ Base64Data = 'Zml4dHVyZSBsaWNlbnNlIGRhdGE=' }
    Response = @{ Key = '123-456-789'; IsValid = $true; Module = 'PasswordManagement' }
}

Describe 'Licensing request shape' -ForEach @(@{
    Modules = @('licensing')
    Cases = @(
        @{
            Case = 'Install-SafeguardLicense stages the file contents as Base64 and installs the staged key'
            Invoke = {
                $file = Join-Path $TestDrive 'license.dlv'
                [IO.File]::WriteAllText($file, 'fixture license data', [Text.Encoding]::ASCII)
                Install-SafeguardLicense $file 6>$null
            }
            Requests = @($stageLicense, @{ Route = 'POST Licenses/123-456-789/Install' })
        }
        @{
            Case = 'Install-SafeguardLicense with StageOnly only stages the file'
            Invoke = {
                $file = Join-Path $TestDrive 'license.dlv'
                [IO.File]::WriteAllText($file, 'fixture license data', [Text.Encoding]::ASCII)
                Install-SafeguardLicense $file -StageOnly 6>$null
            }
            Requests = @($stageLicense)
        }
        @{
            Case = 'Install-SafeguardLicense with Key installs an already staged license'
            Invoke = { Install-SafeguardLicense -Key '123-456-789' 6>$null }
            Requests = @(@{ Route = 'POST Licenses/123-456-789/Install' })
        }
        @{
            Case = 'Uninstall-SafeguardLicense deletes the license by key'
            Invoke = { Uninstall-SafeguardLicense '123-456-789' 6>$null }
            Requests = @(@{ Route = 'DELETE Licenses/123-456-789' })
        }
        @{
            Case = 'Uninstall-SafeguardLicense lists installed licenses and deletes the prompted key'
            Invoke = {
                Mock Read-Host -ModuleName licensing { '987-654-321' }
                Uninstall-SafeguardLicense 6>$null
            }
            Requests = @(
                @{ Route = 'GET Licenses'; Response = @(@{ Key = '123-456-789' }, @{ Key = '987-654-321' }) }
                @{ Route = 'DELETE Licenses/987-654-321' }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
