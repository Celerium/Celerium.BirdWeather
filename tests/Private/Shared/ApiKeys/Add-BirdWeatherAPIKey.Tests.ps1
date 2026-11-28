<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Add-BirdWeatherAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Add-BirdWeatherAPIKey, Get-BirdWeatherAPIKey, & Remove-BirdWeatherAPIKey functions

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.BirdWeather',

    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory=$true)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget
)

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName = $PesterTestName -replace '.Tests.ps1',''
}

Describe "Testing the station token & API key functions with [ $PesterTestName ]" -Tag @('apiKeys') {

    BeforeEach {
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
    }

    Context "[ Add-BirdWeatherAPIKey ] testing function" {

        It "Should have the aliases [ Set-BirdWeatherAPIKey ] & [ Add-BWAPIKey ]" {
            (Get-Alias -Name Set-BirdWeatherAPIKey).ResolvedCommandName | Should -Be 'Add-BirdWeatherAPIKey'
            (Get-Alias -Name Add-BWAPIKey).ResolvedCommandName | Should -Be 'Add-BirdWeatherAPIKey'
        }

        It "Stores the key as a SecureString" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Get-BirdWeatherAPIKey -StationToken | Should -BeOfType [System.Security.SecureString]
        }

        It "Should accept a value from the pipeline" {
            'abc123' | Add-BirdWeatherAPIKey
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'abc123'
        }

        It "Should accept a SecureString" {
            $Secure = ConvertTo-SecureString 'secure123' -AsPlainText -Force
            Add-BirdWeatherAPIKey -StationTokenSecureString $Secure
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'secure123'
        }

        It "Prompts for the key when none is provided" {
            Mock Read-Host -ModuleName $ModuleName { ConvertTo-SecureString 'prompted' -AsPlainText -Force }
            Add-BirdWeatherAPIKey
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'prompted'
        }

        It "Replaces an existing key" {
            Add-BirdWeatherAPIKey -StationToken 'first'
            Add-BirdWeatherAPIKey -StationToken 'second'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'second'
        }

        It "Stores a station token by default" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Station'
        }

        It "Stores an administrator token with -IsAdminToken" {
            Add-BirdWeatherAPIKey -StationToken 'abc123' -IsAdminToken
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
        }

        It "Resets the key type when a station token replaces an administrator token" {
            Add-BirdWeatherAPIKey -StationToken 'admin' -IsAdminToken
            Add-BirdWeatherAPIKey -StationToken 'station'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Station'
        }

        It "Stores an administrator token that is a SecureString" {
            $Secure = ConvertTo-SecureString 'secure123' -AsPlainText -Force
            Add-BirdWeatherAPIKey -StationTokenSecureString $Secure -IsAdminToken
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
        }

    }

    Context "[ Get-BirdWeatherAPIKey -StationToken ] testing function" {

        It "Warns when no key is set" {
            Get-BirdWeatherAPIKey -StationToken -WarningVariable KeyWarning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $KeyWarning | Should -Not -BeNullOrEmpty
        }

        It "Returns a SecureString by default" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Get-BirdWeatherAPIKey -StationToken | Should -BeOfType [System.Security.SecureString]
        }

        It "Returns plain text with -AsPlainText" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -BeExactly 'abc123'
        }

        It "Returns the key type instead of the key with -Type" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            $Type = Get-BirdWeatherAPIKey -StationToken -Type
            $Type | Should -BeExactly 'Station'
            $Type | Should -Not -Match 'abc123'
        }

    }

    Context "[ Remove-BirdWeatherAPIKey ] testing function" {

        It "Removes the key" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Remove-BirdWeatherAPIKey
            Get-BirdWeatherAPIKey -StationToken -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Removes the key type" {
            Add-BirdWeatherAPIKey -StationToken 'abc123' -IsAdminToken
            Remove-BirdWeatherAPIKey
            Get-Variable -Name 'BirdWeatherModuleStationTokenType' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Warns when there is nothing to remove" {
            Remove-BirdWeatherAPIKey -WarningVariable RemoveWarning -WarningAction SilentlyContinue
            $RemoveWarning | Should -Not -BeNullOrEmpty
        }

        It "Honors -WhatIf" {
            Add-BirdWeatherAPIKey -StationToken 'abc123'
            Remove-BirdWeatherAPIKey -WhatIf
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'abc123'
        }

    }

    Context "[ Add-BirdWeatherAPIKey ] GraphQL API key" {

        It "Stores a plain text API key as a SecureString" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            $BirdWeatherModuleApiSecretKey | Should -BeOfType [securestring]
            Get-BirdWeatherAPIKey | Should -BeOfType [securestring]
        }

        It "Returns the API key as plain text" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'abc123'
        }

        It "Stores a SecureString API key" {
            Add-BirdWeatherAPIKey -ApiKeySecureString (ConvertTo-SecureString 'xyz' -AsPlainText -Force)

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'xyz'
        }

        It "Does not set a station token when only an API key is set" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Get-BirdWeatherAPIKey -StationToken -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleStationToken' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Does not prompt when only an API key is set" {
            Mock Read-Host -ModuleName $ModuleName { throw 'Unexpected prompt' }

            { Add-BirdWeatherAPIKey -ApiKey 'abc123' } | Should -Not -Throw
        }

        It "Warns when the API key is not set" {
            Get-BirdWeatherAPIKey -WarningVariable Warnings -WarningAction SilentlyContinue > $null

            "$Warnings" | Should -BeLike '*not set*'
        }

        It "Has the short aliases of the API key functions" {
            (Get-Alias -Name Get-BWAPIKey).ResolvedCommandName | Should -Be 'Get-BirdWeatherAPIKey'
            (Get-Alias -Name Remove-BWAPIKey).ResolvedCommandName | Should -Be 'Remove-BirdWeatherAPIKey'
            (Get-Alias -Name Test-BWAPIKey).ResolvedCommandName | Should -Be 'Test-BirdWeatherAPIKey'
        }

    }

    Context "[ Add-BirdWeatherAPIKey ] station token & API key together" {

        It "Stores both secrets" {
            Add-BirdWeatherAPIKey -StationToken 'station1' -ApiKey 'graphql1'

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station1'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql1'
        }

        It "Stores both secrets as SecureString values" {
            Add-BirdWeatherAPIKey -StationTokenSecureString (ConvertTo-SecureString 'station2' -AsPlainText -Force) -ApiKeySecureString (ConvertTo-SecureString 'graphql2' -AsPlainText -Force)

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station2'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql2'
        }

        It "Stores the station token as an administrator token & keeps the API key separate" {
            Add-BirdWeatherAPIKey -StationToken 'admin1' -ApiKey 'graphql3' -IsAdminToken

            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql3'
        }

        It "Keeps the station token when the API key is added later" {
            Add-BirdWeatherAPIKey -StationToken 'station3'
            Add-BirdWeatherAPIKey -ApiKey 'graphql4'

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station3'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql4'
        }

        It "Throws when -IsAdminToken is used without a station token" {
            { Add-BirdWeatherAPIKey -ApiKey 'graphql5' -IsAdminToken } | Should -Throw '*-IsAdminToken requires a station token*'
        }

        It "Throws when a plain text value & a SecureString are both used" {
            $Secure = ConvertTo-SecureString 'secure' -AsPlainText -Force

            { Add-BirdWeatherAPIKey -StationToken 'a' -StationTokenSecureString $Secure } | Should -Throw '*not both*'
            { Add-BirdWeatherAPIKey -ApiKey 'a' -ApiKeySecureString $Secure } | Should -Throw '*not both*'
        }

        It "Does not alias the API key functions of the BirdWeatherREST & BirdWeatherGraphQL modules" {
            Get-Alias -Name Add-BirdWeatherRESTAPIKey -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Alias -Name Add-BirdWeatherGraphQLAPIKey -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

    Context "[ Remove-BirdWeatherAPIKey ] station token & API key together" {

        It "Removes both secrets by default" {
            Add-BirdWeatherAPIKey -StationToken 'station1' -ApiKey 'graphql1'
            Remove-BirdWeatherAPIKey

            Get-Variable -Name 'BirdWeatherModuleStationToken' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleApiSecretKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Only removes the API key with -ApiKey" {
            Add-BirdWeatherAPIKey -StationToken 'station1' -ApiKey 'graphql1'
            Remove-BirdWeatherAPIKey -ApiKey

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station1'
            Get-Variable -Name 'BirdWeatherModuleApiSecretKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Only removes the station token with -StationToken" {
            Add-BirdWeatherAPIKey -StationToken 'station1' -ApiKey 'graphql1'
            Remove-BirdWeatherAPIKey -StationToken

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql1'
            Get-Variable -Name 'BirdWeatherModuleStationToken' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleStationTokenType' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Does not remove the API key with -WhatIf" {
            Add-BirdWeatherAPIKey -ApiKey 'graphql1'
            Remove-BirdWeatherAPIKey -WhatIf

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql1'
        }

    }

}
