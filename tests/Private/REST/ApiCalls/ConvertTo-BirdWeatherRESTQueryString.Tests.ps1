<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: ConvertTo-BirdWeatherRESTQueryString.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the ConvertTo-BirdWeatherRESTQueryString function

.DESCRIPTION
    Pester tests for the ConvertTo-BirdWeatherRESTQueryString function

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

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {

    Context "[ $CommandName ] query string conversion" {

        It "Should have an alias of [ ConvertTo-BWRQueryString ]" {
            (Get-Alias -Name ConvertTo-BWRQueryString).ResolvedCommandName | Should -Be 'ConvertTo-BirdWeatherRESTQueryString'
        }

        It "Returns an empty string when there are no parameters" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{} | Should -BeExactly ''
            ConvertTo-BirdWeatherRESTQueryString | Should -BeExactly ''
        }

        It "Returns sorted key value pairs" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ limit = 10; cursor = '123' } | Should -BeExactly 'cursor=123&limit=10'
        }

        It "Skips null values" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ limit = 10; query = $null } | Should -BeExactly 'limit=10'
        }

        It "Sends arrays as comma separated lists" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ classification = 'bat', 'mammal' } | Should -BeExactly 'classification=bat,mammal'
        }

        It "Sends multi value parameters as repeated keys" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ classification = 'bat', 'mammal' } -MultiValueParameter 'classification' | Should -BeExactly 'classification=bat&classification=mammal'
        }

        It "Sends booleans as lowercase values" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ shortlist = $true; detections = $false } | Should -BeExactly 'detections=false&shortlist=true'
        }

        It "Converts dates to UTC" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ from = $Date } | Should -BeExactly 'from=2025-01-02T03%3A04%3A05.000Z'
        }

        It "Url encodes values" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ query = 'Black & White/Warbler' } | Should -BeExactly 'query=Black%20%26%20White%2FWarbler'
        }

        It "Does not add quotes to string values" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ cursor = [string[]]'1234567890123456789' } | Should -BeExactly 'cursor=1234567890123456789'
        }

        It "Sends hashtables as compressed JSON" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ filter = @{ a = 1 } } | Should -BeExactly 'filter=%7B%22a%22%3A1%7D'
        }

        It "Uses the invariant culture for numbers" {
            ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ ratio = 1.5 } | Should -BeExactly 'ratio=1.5'
        }

    }

}
