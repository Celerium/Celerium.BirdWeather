<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Test-BirdWeatherAPIKey.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Test-BirdWeatherAPIKey function

.DESCRIPTION
    Pester tests for the Test-BirdWeatherAPIKey function

    No real API calls are made, Invoke-WebRequest is mocked in every test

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
    Add-FakeHttpException

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName = $PesterTestName -replace '.Tests.ps1',''
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiKeys') {

    BeforeEach {
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
        Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/api/v1'
        Mock Invoke-WebRequest -ModuleName $ModuleName { [PSCustomObject]@{ StatusCode = 200; StatusDescription = 'OK' } }
    }

    Context "[ $CommandName ] testing function" {

        It "Writes an error when the base uri is not set" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
            Add-BirdWeatherAPIKey -StationToken 'test-token'
            Test-BirdWeatherAPIKey -ErrorVariable TestError -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            $TestError | Should -Not -BeNullOrEmpty
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Writes an error when the REST API is tested without a station token" {
            Test-BirdWeatherAPIKey -Api REST -ErrorVariable TestError -ErrorAction SilentlyContinue -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $TestError | Should -Not -BeNullOrEmpty
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Writes an error when an administrator token is stored without the -Token parameter" {
            Add-BirdWeatherAPIKey -StationToken 'admin-token' -IsAdminToken
            Test-BirdWeatherAPIKey -ErrorVariable TestError -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            $TestError | Should -Not -BeNullOrEmpty
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Makes a single GET request to the stats endpoint & returns the status without the token" {
            Add-BirdWeatherAPIKey -StationToken 'test-token'

            $Result = Test-BirdWeatherAPIKey
            $Result.StatusCode | Should -Be 200
            $Result.URI | Should -Be 'https://example.birdweather.com/api/v1/stations/{token}/stats'
            ($Result | Out-String) | Should -Not -Match 'test-token'

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/test-token/stats' -and -not $Headers.ContainsKey('Authorization')
            }
        }

        It "Uses the default base uri" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
            Add-BirdWeatherBaseURI
            Add-BirdWeatherAPIKey -StationToken 'test-token'

            Test-BirdWeatherAPIKey > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://app.birdweather.com/api/v1/stations/test-token/stats' }
        }

        It "Escapes the token in the request" {
            Test-BirdWeatherAPIKey -Token 'a/b c' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/a%2Fb%20c/stats' }
        }

        It "Sends an administrator token as a Bearer header & the station ID in the path" {
            Add-BirdWeatherAPIKey -StationToken 'admin-token' -IsAdminToken

            $Result = Test-BirdWeatherAPIKey -Token '21934'
            $Result.StatusCode | Should -Be 200
            $Result.URI | Should -Not -Match 'admin-token'

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/21934/stats' -and $Headers['Authorization'] -eq 'Bearer admin-token'
            }
        }

        It "Returns the status code when the request fails & never returns the token" {
            Add-BirdWeatherAPIKey -StationToken 'test-token'

            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('Forbidden for station test-token')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 403; StatusDescription = 'Forbidden'; ReasonPhrase = 'Forbidden' }
                throw $Ex
            }

            $Result = Test-BirdWeatherAPIKey
            $Result.StatusCode | Should -Be 403
            $Result.Method | Should -Be 'GET'
            ($Result | Out-String) | Should -Not -Match 'test-token'
        }

        It "Never returns the token that is part of the error message of a failed request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw [FakeHttpException]::new('Failed for station test-token') }

            $Result = Test-BirdWeatherAPIKey -Token 'test-token'
            $Result.Message | Should -Be 'Failed for station *******'
        }

        It "Allows a custom base uri" {
            Add-BirdWeatherAPIKey -StationToken 'test-token'
            (Test-BirdWeatherAPIKey -BaseURI 'https://custom.example.org/api/v1/').URI | Should -Be 'https://custom.example.org/api/v1/stations/{token}/stats'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://custom.example.org/api/v1/stations/test-token/stats' }
        }

    }

    Context "[ $CommandName ] choosing the API" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"data":{"__typename":"Query"}}' }
        }

        It "Tests the REST API when a station token is set" {
            Add-BirdWeatherAPIKey -StationToken 'test-token'

            $Result = Test-BirdWeatherAPIKey
            $Result.URI | Should -BeLike '*/api/v1/stations/*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Method -eq 'GET' }
        }

        It "Tests the REST API when a token is defined" {
            $Result = Test-BirdWeatherAPIKey -Token '21934'
            $Result.URI | Should -BeLike '*/api/v1/stations/*'
        }

        It "Tests the GraphQL API when no station token is set" {
            $Result = Test-BirdWeatherAPIKey
            $Result.URI | Should -Be 'https://example.birdweather.com/graphql'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Method -eq 'POST' }
        }

        It "Tests the API that is defined with -Api" {
            Add-BirdWeatherAPIKey -StationToken 'test-token'

            (Test-BirdWeatherAPIKey -Api GraphQL).URI | Should -Be 'https://example.birdweather.com/graphql'
            (Test-BirdWeatherAPIKey -Api REST).URI | Should -BeLike '*/api/v1/stations/*'
        }

    }

    Context "[ $CommandName ] testing the GraphQL API" {

        BeforeEach {
            Add-BirdWeatherBaseURI -BaseURI 'https://app.birdweather.com'
            $global:TestLastHeaders = $null

            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $global:TestLastHeaders = $Headers
                New-FakeWebResponse -Json '{"data":{"__typename":"Query"}}'
            }
        }

        AfterAll {
            Remove-Variable -Name TestLastHeaders -Scope Global -ErrorAction SilentlyContinue
        }

        It "Returns the status code of a successful request" {
            $Result = Test-BirdWeatherAPIKey -Api GraphQL

            $Result.StatusCode | Should -Be 200
            $Result.URI | Should -Be 'https://app.birdweather.com/graphql'
        }

        It "Works without an API key" {
            Test-BirdWeatherAPIKey -Api GraphQL > $null

            $global:TestLastHeaders.ContainsKey('Authorization') | Should -Be $false
        }

        It "Sends the API key when it is set" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Test-BirdWeatherAPIKey > $null

            $global:TestLastHeaders['Authorization'] | Should -Be 'Bearer abc123'
        }

        It "Does not send the station token to the GraphQL API" {
            Add-BirdWeatherAPIKey -StationToken 'station-token' -IsAdminToken

            Test-BirdWeatherAPIKey -Api GraphQL > $null

            $global:TestLastHeaders.ContainsKey('Authorization') | Should -Be $false
        }

        It "Uses the defined base URI" {
            $Result = Test-BirdWeatherAPIKey -Api GraphQL -BaseURI 'https://myapi.gateway.celerium.org/'

            $Result.URI | Should -Be 'https://myapi.gateway.celerium.org/graphql'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://myapi.gateway.celerium.org/graphql' }
        }

        It "Returns the details of a failed request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Exception = [FakeHttpException]::new('Not found')
                $Exception.Response = [PSCustomObject]@{ StatusCode = 404; StatusDescription = 'Not Found'; ReasonPhrase = 'Not Found' }
                throw $Exception
            }

            $Result = Test-BirdWeatherAPIKey -Api GraphQL

            $Result.StatusCode | Should -Be 404
            $Result.Message | Should -Be 'Not found'
        }

        It "Returns the GraphQL errors of a request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"errors":[{"message":"Not allowed"}]}' }

            $Result = Test-BirdWeatherAPIKey -Api GraphQL

            $Result.Message | Should -Be 'Not allowed'
        }

        It "Writes an error when the base URI is not set" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue

            { Test-BirdWeatherAPIKey -Api GraphQL -ErrorAction Stop } | Should -Throw '*BaseURI is not set*'
        }

    }

}
