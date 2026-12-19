# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$metadata = '<EntityDescriptor entityID="https://sts.test/"><IDPSSODescriptor /></EntityDescriptor>'
$providerRead = @{ Route = 'GET IdentityProviders/7'; Response = @{ Id = 7; Name = 'Entra ID'; TypeReferenceName = 'ExternalFederation' } }
$providerReadByName = @{
    Route = 'GET IdentityProviders'; Query = @{ filter = "Name ieq 'Entra ID'" }
    Response = @(@{ Id = 7; Name = 'Entra ID'; TypeReferenceName = 'ExternalFederation' })
}
$providerFull = @{
    Id = 7; Name = 'Entra ID'; Description = 'Old'; TypeReferenceName = 'ExternalFederation'; RstsProviderId = 'entra'
    ExternalFederationProperties = @{
        Realm = 'corp.test'; FederationMetadata = 'https://sts.test/old.xml'; NameIDFormat = 'urn:oasis:names:tc:SAML:2.0:nameid-format:persistent'
        AuthnContextClasses = $null; AuthnContextComparison = 'Exact'; RequireAuthentication = $false; ApplicationIdOverride = $null
    }
}

Describe 'External federation identity provider request shape' -ForEach @(@{
    Modules = @('federation')
    Metadata = $metadata
    Cases = @(
        @{
            Case = 'New-SafeguardExternalFederationIdentityProvider posts a metadata URL with only the realm by default'
            Invoke = { New-SafeguardExternalFederationIdentityProvider 'Entra ID' -MetadataUrl 'https://sts.test/metadata.xml' -Realm 'corp.test' }
            Requests = @(@{ Route = 'POST IdentityProviders'; Body = @{
                TypeReferenceName = 'ExternalFederation'; Name = 'Entra ID'
                ExternalFederationProperties = @{ FederationMetadata = 'https://sts.test/metadata.xml'; Realm = 'corp.test' }
            } })
        }
        @{
            Case = 'New-SafeguardExternalFederationIdentityProvider posts metadata file contents with every optional property'
            Invoke = {
                $path = Join-Path $TestDrive 'idp-metadata.xml'
                [System.IO.File]::WriteAllText($path, $Metadata, (New-Object System.Text.UTF8Encoding($false)))
                New-SafeguardExternalFederationIdentityProvider 'Entra ID' -Description 'Corporate' -MetadataFile $path -Realm 'corp.test' `
                    -NameIdFormat 'urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress' `
                    -AuthnContextClasses 'urn:oasis:names:tc:SAML:2.0:ac:classes:unspecified' -AuthnContextComparison Minimum `
                    -RequireAuthentication -ApplicationIdOverride 'spn:app'
            }
            Requests = @(@{ Route = 'POST IdentityProviders'; Body = @{
                TypeReferenceName = 'ExternalFederation'; Name = 'Entra ID'; Description = 'Corporate'
                ExternalFederationProperties = @{
                    FederationMetadata = $metadata; Realm = 'corp.test'; NameIDFormat = 'urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress'
                    AuthnContextClasses = 'urn:oasis:names:tc:SAML:2.0:ac:classes:unspecified'; AuthnContextComparison = 'Minimum'
                    RequireAuthentication = $true; ApplicationIdOverride = 'spn:app'
                }
            } })
        }
        @{
            Case = 'New-SafeguardExternalFederationIdentityProvider posts inline metadata XML'
            Invoke = { New-SafeguardExternalFederationIdentityProvider 'Entra ID' -MetadataXml $Metadata -Realm 'corp.test' }
            Requests = @(@{ Route = 'POST IdentityProviders'; Body = @{
                TypeReferenceName = 'ExternalFederation'; Name = 'Entra ID'
                ExternalFederationProperties = @{ FederationMetadata = $metadata; Realm = 'corp.test' }
            } })
        }
        @{
            Case = 'New-SafeguardExternalFederationIdentityProvider rejects a missing metadata file without a request'
            Invoke = { New-SafeguardExternalFederationIdentityProvider 'Entra ID' -MetadataFile (Join-Path $TestDrive 'missing.xml') -Realm 'corp.test' }
            Requests = @()
            Throws = '*does not exist*'
        }
        @{
            Case = 'Edit-SafeguardExternalFederationIdentityProvider resolves a name and changes only supplied properties'
            Invoke = {
                Edit-SafeguardExternalFederationIdentityProvider 'Entra ID' -Description 'New' `
                    -AuthnContextClasses 'urn:oasis:names:tc:SAML:2.0:ac:classes:unspecified' -RequireAuthentication
            }
            Requests = @(
                $providerReadByName
                @{ Route = 'GET IdentityProviders/7'; Response = $providerFull }
                @{ Route = 'PUT IdentityProviders/7'; Body = @{
                    Id = 7; Name = 'Entra ID'; Description = 'New'; TypeReferenceName = 'ExternalFederation'; RstsProviderId = 'entra'
                    ExternalFederationProperties = @{
                        Realm = 'corp.test'; FederationMetadata = 'https://sts.test/old.xml'; NameIDFormat = 'urn:oasis:names:tc:SAML:2.0:nameid-format:persistent'
                        AuthnContextClasses = 'urn:oasis:names:tc:SAML:2.0:ac:classes:unspecified'; AuthnContextComparison = 'Exact'
                        RequireAuthentication = $true; ApplicationIdOverride = $null
                    }
                } }
            )
        }
        @{
            Case = 'Edit-SafeguardExternalFederationIdentityProvider replaces metadata from a file and adds missing federation properties'
            Invoke = {
                $path = Join-Path $TestDrive 'idp-metadata.xml'
                [System.IO.File]::WriteAllText($path, $Metadata, (New-Object System.Text.UTF8Encoding($false)))
                Edit-SafeguardExternalFederationIdentityProvider 7 -Name 'Renamed' -MetadataFile $path -Realm 'new.test' `
                    -NameIdFormat 'urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress' -AuthnContextComparison Better -ApplicationIdOverride 'spn:app'
            }
            Requests = @(
                $providerRead
                @{ Route = 'GET IdentityProviders/7'; Response = @{ Id = 7; Name = 'Entra ID'; TypeReferenceName = 'ExternalFederation' } }
                @{ Route = 'PUT IdentityProviders/7'; Body = @{
                    Id = 7; Name = 'Renamed'; TypeReferenceName = 'ExternalFederation'
                    ExternalFederationProperties = @{
                        FederationMetadata = $metadata; Realm = 'new.test'; NameIDFormat = 'urn:oasis:names:tc:SAML:1.1:nameid-format:emailAddress'
                        AuthnContextComparison = 'Better'; ApplicationIdOverride = 'spn:app'
                    }
                } }
            )
        }
        @{
            Case = 'Edit-SafeguardExternalFederationIdentityProvider replaces metadata with a URL'
            Invoke = { Edit-SafeguardExternalFederationIdentityProvider 7 -MetadataUrl 'https://sts.test/new.xml' }
            Requests = @(
                $providerRead
                @{ Route = 'GET IdentityProviders/7'; Response = $providerFull }
                @{ Route = 'PUT IdentityProviders/7'; Body = @{
                    Id = 7; Name = 'Entra ID'; Description = 'Old'; TypeReferenceName = 'ExternalFederation'; RstsProviderId = 'entra'
                    ExternalFederationProperties = @{
                        Realm = 'corp.test'; FederationMetadata = 'https://sts.test/new.xml'; NameIDFormat = 'urn:oasis:names:tc:SAML:2.0:nameid-format:persistent'
                        AuthnContextClasses = $null; AuthnContextComparison = 'Exact'; RequireAuthentication = $false; ApplicationIdOverride = $null
                    }
                } }
            )
        }
        @{
            Case = 'Edit-SafeguardExternalFederationIdentityProvider rejects more than one metadata source without a request'
            Invoke = { Edit-SafeguardExternalFederationIdentityProvider 7 -MetadataUrl 'https://sts.test/new.xml' -MetadataXml $Metadata }
            Requests = @()
            Throws = 'Specify only one of -MetadataUrl, -MetadataFile, or -MetadataXml'
        }
        @{
            Case = 'Edit-SafeguardExternalFederationIdentityProvider puts a piped provider object unchanged'
            Invoke = {
                [pscustomobject]@{ Id = 7; Name = 'Entra ID'; TypeReferenceName = 'ExternalFederation'; ExternalFederationProperties = @{ Realm = 'corp.test' } } |
                    Edit-SafeguardExternalFederationIdentityProvider
            }
            Requests = @(
                $providerRead
                @{ Route = 'PUT IdentityProviders/7'; Body = @{
                    Id = 7; Name = 'Entra ID'; TypeReferenceName = 'ExternalFederation'; ExternalFederationProperties = @{ Realm = 'corp.test' }
                } }
            )
        }
        @{
            Case = 'Remove-SafeguardExternalFederationIdentityProvider deletes a provider resolved by name'
            Invoke = { Remove-SafeguardExternalFederationIdentityProvider 'Entra ID' }
            Requests = @($providerReadByName, @{ Route = 'DELETE IdentityProviders/7' })
        }
        @{
            Case = 'Remove-SafeguardExternalFederationIdentityProvider deletes a provider by ID after checking its type'
            Invoke = { Remove-SafeguardExternalFederationIdentityProvider 7 }
            Requests = @($providerRead, @{ Route = 'DELETE IdentityProviders/7' })
        }
        @{
            Case = 'Sync-SafeguardExternalFederationIdentityProvider posts the metadata refresh action'
            Invoke = { Sync-SafeguardExternalFederationIdentityProvider 7 }
            Requests = @($providerRead, @{ Route = 'POST IdentityProviders/7/UpdateFederationMetadataFromUrl' })
        }
        @{
            Case = 'Sync-SafeguardExternalFederationIdentityProvider resolves a provider name'
            Invoke = { Sync-SafeguardExternalFederationIdentityProvider 'Entra ID' }
            Requests = @($providerReadByName, @{ Route = 'POST IdentityProviders/7/UpdateFederationMetadataFromUrl' })
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
