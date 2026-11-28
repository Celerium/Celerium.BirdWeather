<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Add-BirdWeatherBaseURI.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Add-BirdWeatherBaseURI, Get-BirdWeatherBaseURI, & Remove-BirdWeatherBaseURI functions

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

Describe "Testing the base uri functions with [ $PesterTestName ]" -Tag @('baseUri') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    BeforeEach {
        Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
    }

    Context "[ Add-BirdWeatherBaseURI ] testing function" {

        It "Should have the aliases [ Set-BirdWeatherBaseURI ] & [ Add-BWBaseURI ]" {
            (Get-Alias -Name Set-BirdWeatherBaseURI).ResolvedCommandName | Should -Be 'Add-BirdWeatherBaseURI'
            (Get-Alias -Name Add-BWBaseURI).ResolvedCommandName | Should -Be 'Add-BirdWeatherBaseURI'
        }

        It "Should keep the aliases of the BirdWeatherREST & BirdWeatherGraphQL modules [ <_> ]" -ForEach 'Add-BirdWeatherRESTBaseURI', 'Add-BirdWeatherGraphQLBaseURI', 'Add-BWRBaseURI', 'Add-BWGBaseURI' {
            (Get-Alias -Name $_).ResolvedCommandName | Should -Be 'Add-BirdWeatherBaseURI'
        }

        It "Uses the BirdWeather production API by default" {
            Add-BirdWeatherBaseURI
            $BirdWeatherModuleBaseUri | Should -Be 'https://app.birdweather.com'
            Get-BirdWeatherBaseURI | Should -Be 'https://app.birdweather.com'
        }

        It "Sets the base uri" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Should accept a value from the pipeline" {
            'https://example.birdweather.com' | Add-BirdWeatherBaseURI
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Removes a trailing slash" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Converts a REST url to the host" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/api/v1'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Converts a REST url with a trailing slash to the host" {
            'https://example.birdweather.com/api/v1/' | Add-BirdWeatherBaseURI
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Converts a GraphQL url to the host" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/graphql'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Converts the url of the old modules with a different case" {
            Add-BirdWeatherBaseURI -BaseURI 'https://Example.BirdWeather.com/API/V1'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Removes the query string" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/api/v1?limit=1'
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

        It "Keeps a path in front of the API path of a gateway" {
            Add-BirdWeatherBaseURI -BaseURI 'https://myapi.gateway.celerium.org/birdweather/api/v1'
            Get-BirdWeatherBaseURI | Should -Be 'https://myapi.gateway.celerium.org/birdweather'
            Get-BirdWeatherBaseURI -Api GraphQL | Should -Be 'https://myapi.gateway.celerium.org/birdweather/graphql'
        }

        It "Rejects an invalid uri <_>" -ForEach 'http://example.birdweather.com/api/v1', 'example.birdweather.com', 'ftp://example.birdweather.com', 'not a uri' {
            { Add-BirdWeatherBaseURI -BaseURI $_ } | Should -Throw '*not valid*'
            Get-BirdWeatherBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

    Context "[ Get-BirdWeatherBaseURI ] testing function" {

        It "Warns when the base uri is not set" {
            Get-BirdWeatherBaseURI -WarningVariable UriWarning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $UriWarning | Should -Not -BeNullOrEmpty
            "$UriWarning" | Should -BeLike '*not set*'
        }

        It "Returns the REST uri" {
            Add-BirdWeatherBaseURI
            Get-BirdWeatherBaseURI -Api REST | Should -Be 'https://app.birdweather.com/api/v1'
        }

        It "Returns the GraphQL uri" {
            Add-BirdWeatherBaseURI
            Get-BirdWeatherBaseURI -Api GraphQL | Should -Be 'https://app.birdweather.com/graphql'
        }

        It "Has the short alias" {
            (Get-Alias -Name Get-BWBaseURI).ResolvedCommandName | Should -Be 'Get-BirdWeatherBaseURI'
        }

    }

    Context "[ ConvertTo-BirdWeatherBaseUri ] testing function" {

        It "Converts <Url> to <Expected>" -ForEach @(
            @{ Url = 'https://app.birdweather.com';             Expected = 'https://app.birdweather.com' }
            @{ Url = 'https://app.birdweather.com/api/v1';      Expected = 'https://app.birdweather.com' }
            @{ Url = 'https://app.birdweather.com/graphql';     Expected = 'https://app.birdweather.com' }
            @{ Url = ' https://app.birdweather.com/graphql/ ';  Expected = 'https://app.birdweather.com' }
        ) {
            ConvertTo-BirdWeatherBaseUri -BaseURI $Url | Should -Be $Expected
        }

        It "Throws for an uri that is not https" {
            { ConvertTo-BirdWeatherBaseUri -BaseURI 'http://app.birdweather.com' } | Should -Throw '*not valid*'
        }

    }

    Context "[ Remove-BirdWeatherBaseURI ] testing function" {

        It "Removes the base uri" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Remove-BirdWeatherBaseURI
            Get-BirdWeatherBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Warns when there is nothing to remove" {
            Remove-BirdWeatherBaseURI -WarningVariable RemoveWarning -WarningAction SilentlyContinue
            $RemoveWarning | Should -Not -BeNullOrEmpty
        }

        It "Honors -WhatIf" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Remove-BirdWeatherBaseURI -WhatIf
            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
        }

    }

}
