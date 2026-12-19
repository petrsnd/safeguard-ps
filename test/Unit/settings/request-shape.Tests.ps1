# Copyright (c) 2026 One Identity LLC. All rights reserved.
#Requires -Modules @{ ModuleName='Pester'; RequiredVersion='5.8.0' }

$grantTypeSetting = @{ Name = 'Allowed OAuth2 Grant Types'; Category = 'Authentication'; DefaultValue = '' }
$passwordRule = @{
    Name = 'User Password Rule'; Description = 'Default'; MinCharacters = 8; MaxCharacters = 255
    AllowUppercaseCharacters = $true; MinUppercaseCharacters = 1; MaxConsecutiveUppercaseCharacters = $null; InvalidUppercaseCharacters = @('O')
    AllowLowercaseCharacters = $true; MinLowercaseCharacters = 1; MaxConsecutiveLowercaseCharacters = $null; InvalidLowercaseCharacters = @('l')
    AllowNumericCharacters = $true; MinNumericCharacters = 1; MaxConsecutiveNumericCharacters = $null; InvalidNumericCharacters = @('0')
    AllowNonAlphaNumericCharacters = $true; MinNonAlphaNumericCharacters = 0; MaxConsecutiveNonAlphaNumericCharacters = $null
    NonAlphaNumericRestrictionType = 'Exclude'; AllowedNonAlphaNumericCharacters = @('!'); InvalidNonAlphaNumericCharacters = @('~')
    AllowedFirstCharacterType = 'All'; AllowedLastCharacterType = 'All'; MaxConsecutiveAlphabeticCharacters = $null
    MaxConsecutiveAlphaNumericCharacters = $null; RepeatedCharacterRestriction = 'NotSpecified'
}

function Copy-SgPsFixture {
    param([hashtable]$Fixture, [hashtable]$Change)

    $copy = @{}
    foreach ($key in $Fixture.Keys) { $copy[$key] = $Fixture[$key] }
    foreach ($key in $Change.Keys) { $copy[$key] = $Change[$key] }
    $copy
}

Describe 'Settings request shape' -ForEach @(@{
    Modules = @('settings')
    Cases = @(
        @{
            Case = 'Set-SafeguardApplianceSetting reads the appliance setting and puts the new value'
            Invoke = { Set-SafeguardApplianceSetting 'Minimum Process Log Level' 'Debug' }
            Requests = @(
                @{ Route = 'GET Settings/Minimum Process Log Level'; Service = 'Appliance'
                   Response = @{ Name = 'Minimum Process Log Level'; Category = 'Logging'; Value = 'Information'; DefaultValue = 'Information' } }
                @{ Route = 'PUT Settings/Minimum Process Log Level'; Service = 'Appliance'
                   Body = @{ Name = 'Minimum Process Log Level'; Category = 'Logging'; Value = 'Debug'; DefaultValue = 'Information' } }
            )
        }
        @{
            Case = 'Set-SafeguardApplianceSetting puts a setting object to the route for its name'
            Invoke = { Set-SafeguardApplianceSetting -SettingObject ([pscustomobject]@{ Name = 'Minimum Process Log Level'; Value = 'Warning' }) }
            Requests = @(@{ Route = 'PUT Settings/Minimum Process Log Level'; Service = 'Appliance'
                            Body = @{ Name = 'Minimum Process Log Level'; Value = 'Warning' } })
        }
        @{
            Case = 'Set-SafeguardCoreSetting reads the core setting and puts the new value'
            Invoke = { Set-SafeguardCoreSetting -SettingName 'Trusted Servers' -Value '10.5.32.55,test.server' }
            Requests = @(
                @{ Route = 'GET Settings/Trusted Servers'; Response = @{ Name = 'Trusted Servers'; Category = 'Security'; Value = ''; DefaultValue = '' } }
                @{ Route = 'PUT Settings/Trusted Servers'; Body = @{ Name = 'Trusted Servers'; Category = 'Security'; Value = '10.5.32.55,test.server'; DefaultValue = '' } }
            )
        }
        @{
            Case = 'Set-SafeguardCoreSetting can clear a value'
            Invoke = { Set-SafeguardCoreSetting 'Trusted Servers' '' }
            Requests = @(
                @{ Route = 'GET Settings/Trusted Servers'; Response = @{ Name = 'Trusted Servers'; Category = 'Security'; Value = 'old.server'; DefaultValue = '' } }
                @{ Route = 'PUT Settings/Trusted Servers'; Body = @{ Name = 'Trusted Servers'; Category = 'Security'; Value = ''; DefaultValue = '' } }
            )
        }
        @{
            Case = 'Set-SafeguardCoreSetting puts a setting object to the route for its name'
            Invoke = { Set-SafeguardCoreSetting -SettingObject ([pscustomobject]@{ Name = 'Trusted Servers'; Value = 'a.server' }) }
            Requests = @(@{ Route = 'PUT Settings/Trusted Servers'; Body = @{ Name = 'Trusted Servers'; Value = 'a.server' } })
        }
        @{
            Case = 'Set-SafeguardDailyMessage changes only the specified fields'
            Invoke = { Set-SafeguardDailyMessage 'Check the feed' -UseRss $true -Address 'https://rss.example.com/feed' }
            Requests = @(
                @{ Route = 'GET DailyMessage'; Response = @{
                       UseRss = $false; Address = $null; Subject = 'Notice'; Message = 'Old'; UpdatedByUserId = 1; UpdatedByUserDisplayName = 'admin'
                   } }
                @{ Route = 'PUT DailyMessage'; Body = @{
                       UseRss = $true; Address = 'https://rss.example.com/feed'; Subject = 'Notice'; Message = 'Check the feed'
                       UpdatedByUserId = 1; UpdatedByUserDisplayName = 'admin'
                   } }
            )
        }
        @{
            Case = 'Set-SafeguardDailyMessage puts a message object without reading'
            Invoke = { Set-SafeguardDailyMessage -MessageObject ([pscustomobject]@{ UseRss = $false; Address = $null; Subject = 'Notice'; Message = 'New' }) }
            Requests = @(@{ Route = 'PUT DailyMessage'; Body = @{ UseRss = $false; Address = $null; Subject = 'Notice'; Message = 'New' } })
        }
        @{
            Case = 'Set-SafeguardLoginMessage replaces only the message text'
            Invoke = { Set-SafeguardLoginMessage 'Authorized users only.' }
            Requests = @(
                @{ Route = 'GET LoginMessage'; Response = @{ Message = 'Old'; UpdatedByUserId = 1; UpdatedByUserDisplayName = 'admin' } }
                @{ Route = 'PUT LoginMessage'; Body = @{ Message = 'Authorized users only.'; UpdatedByUserId = 1; UpdatedByUserDisplayName = 'admin' } }
            )
        }
        @{
            Case = 'Set-SafeguardLoginMessage puts a message object without reading'
            Invoke = { Set-SafeguardLoginMessage -MessageObject ([pscustomobject]@{ Message = 'Banner' }) }
            Requests = @(@{ Route = 'PUT LoginMessage'; Body = @{ Message = 'Banner' } })
        }
        @{
            Case = 'Set-SafeguardUserPasswordRule maps attributes onto the current rule'
            Invoke = {
                Set-SafeguardUserPasswordRule -Name 'Strict' -MinCharacters 14 -MaxCharacters 64 -AllowUppercase $false -MinUppercase 0 `
                    -MaxConsecutiveUppercase 2 -InvalidUppercaseChars 'I', 'Q' -MinLowercase 2 -MaxConsecutiveLowercase 3 -InvalidLowercaseChars 'il' `
                    -AllowNumeric $true -MinNumeric 2 -MaxConsecutiveNumeric 4 -InvalidNumericChars '01' -AllowSymbols $true -MinSymbols 1 `
                    -MaxConsecutiveSymbols 2 -AllowedSymbolChars '!@#' -AllowedFirstCharType Alphabetic -AllowedLastCharType AlphaNumeric `
                    -MaxConsecutiveAlpha 5 -MaxConsecutiveAlphanumeric 6 -RepeatedCharRestriction NoConsecutiveRepeatedCharacters
            }
            Requests = @(
                @{ Route = 'GET UserPasswordRule'; Response = $passwordRule }
                @{ Route = 'PUT UserPasswordRule'; Body = (Copy-SgPsFixture $passwordRule @{
                       Name = 'Strict'; MinCharacters = 14; MaxCharacters = 64; AllowUppercaseCharacters = $false; MinUppercaseCharacters = 0
                       MaxConsecutiveUppercaseCharacters = 2; InvalidUppercaseCharacters = @('I', 'Q'); MinLowercaseCharacters = 2
                       MaxConsecutiveLowercaseCharacters = 3; InvalidLowercaseCharacters = @('i', 'l'); AllowNumericCharacters = $true
                       MinNumericCharacters = 2; MaxConsecutiveNumericCharacters = 4; InvalidNumericCharacters = @('0', '1')
                       AllowNonAlphaNumericCharacters = $true; MinNonAlphaNumericCharacters = 1; MaxConsecutiveNonAlphaNumericCharacters = 2
                       AllowedNonAlphaNumericCharacters = @('!', '@', '#'); NonAlphaNumericRestrictionType = 'Include'
                       AllowedFirstCharacterType = 'Alphabetic'; AllowedLastCharacterType = 'AlphaNumeric'
                       MaxConsecutiveAlphabeticCharacters = 5; MaxConsecutiveAlphaNumericCharacters = 6
                       RepeatedCharacterRestriction = 'NoConsecutiveRepeatedCharacters'
                   }) }
            )
        }
        @{
            Case = 'Set-SafeguardUserPasswordRule excludes symbols and keeps unspecified fields'
            Invoke = { Set-SafeguardUserPasswordRule -Description 'No quotes' -AllowLowercase $false -InvalidSymbolChars '"''' }
            Requests = @(
                @{ Route = 'GET UserPasswordRule'; Response = $passwordRule }
                @{ Route = 'PUT UserPasswordRule'; Body = (Copy-SgPsFixture $passwordRule @{
                       Description = 'No quotes'; AllowLowercaseCharacters = $false
                       InvalidNonAlphaNumericCharacters = @('"', "'"); NonAlphaNumericRestrictionType = 'Exclude'
                   }) }
            )
        }
        @{
            Case = 'Set-SafeguardUserPasswordRule rejects both symbol lists before any request'
            Invoke = { Set-SafeguardUserPasswordRule -InvalidSymbolChars '~' -AllowedSymbolChars '!' }
            Throws = 'InvalidSymbolChars and AllowedSymbolChars are mutually exclusive.'
            Requests = @()
        }
        @{
            Case = 'Set-SafeguardUserPasswordRule puts a rule object without reading'
            Invoke = { Set-SafeguardUserPasswordRule ([pscustomobject]@{ Name = 'Rule'; MinCharacters = 16; MaxConsecutiveNumericCharacters = $null }) }
            Requests = @(@{ Route = 'PUT UserPasswordRule'; Body = @{ Name = 'Rule'; MinCharacters = 16; MaxConsecutiveNumericCharacters = $null } })
        }
        @{
            Case = 'New-SafeguardUserPassword generates from the saved rule'
            Invoke = { New-SafeguardUserPassword }
            Requests = @(
                @{ Route = 'GET UserPasswordRule'; Response = $passwordRule }
                @{ Route = 'POST UserPasswordRule/GeneratePassword'; Body = $passwordRule; Response = 'Generated1!' }
            )
        }
        @{
            Case = 'New-SafeguardUserPassword generates from a supplied rule without reading'
            Invoke = { New-SafeguardUserPassword -RuleObject ([pscustomobject]@{ Name = 'Custom'; MinCharacters = 20; MaxCharacters = 20 }) }
            Requests = @(@{ Route = 'POST UserPasswordRule/GeneratePassword'; Body = @{ Name = 'Custom'; MinCharacters = 20; MaxCharacters = 20 }
                            Response = 'Generated1!' })
        }
        @{
            Case = 'Enable-SafeguardOAuth2GrantType appends a grant type to the setting'
            Invoke = { Enable-SafeguardOAuth2GrantType DeviceCode }
            Requests = @(
                @{ Route = 'GET Settings/Allowed OAuth2 Grant Types'; Response = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'Implicit,ResourceOwner' }) }
                @{ Route = 'PUT Settings/Allowed OAuth2 Grant Types'
                   Body = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'Implicit, ResourceOwner, DeviceCode' }) }
            )
        }
        @{
            Case = 'Enable-SafeguardOAuth2GrantType does not duplicate an enabled grant type'
            Invoke = { Enable-SafeguardOAuth2GrantType Implicit }
            Requests = @(
                @{ Route = 'GET Settings/Allowed OAuth2 Grant Types'; Response = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'Implicit, ResourceOwner' }) }
                @{ Route = 'PUT Settings/Allowed OAuth2 Grant Types'
                   Body = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'Implicit, ResourceOwner' }) }
            )
        }
        @{
            Case = 'Enable-SafeguardOAuth2GrantType enables the first grant type'
            Invoke = { Enable-SafeguardOAuth2GrantType ResourceOwner }
            Requests = @(
                @{ Route = 'GET Settings/Allowed OAuth2 Grant Types'; Response = (Copy-SgPsFixture $grantTypeSetting @{ Value = '' }) }
                @{ Route = 'PUT Settings/Allowed OAuth2 Grant Types'; Body = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'ResourceOwner' }) }
            )
        }
        @{
            Case = 'Disable-SafeguardOAuth2GrantType removes a grant type from the setting'
            Invoke = { Disable-SafeguardOAuth2GrantType Implicit }
            Requests = @(
                @{ Route = 'GET Settings/Allowed OAuth2 Grant Types'
                   Response = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'Implicit, ResourceOwner, DeviceCode' }) }
                @{ Route = 'PUT Settings/Allowed OAuth2 Grant Types'
                   Body = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'ResourceOwner, DeviceCode' }) }
            )
        }
        @{
            Case = 'Disable-SafeguardOAuth2GrantType clears the setting when the last grant type is removed'
            Invoke = { Disable-SafeguardOAuth2GrantType DeviceCode }
            Requests = @(
                @{ Route = 'GET Settings/Allowed OAuth2 Grant Types'; Response = (Copy-SgPsFixture $grantTypeSetting @{ Value = 'DeviceCode' }) }
                @{ Route = 'PUT Settings/Allowed OAuth2 Grant Types'; Body = (Copy-SgPsFixture $grantTypeSetting @{ Value = '' }) }
            )
        }
    )
}) {
    . (Join-Path $PSScriptRoot '..\RequestShapeContract.ps1')
}
