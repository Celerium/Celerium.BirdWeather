<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-BirdWeatherGraphQLVariable.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Get-BirdWeatherGraphQLVariable function

.DESCRIPTION
    Pester tests for the Get-BirdWeatherGraphQLVariable function

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.BirdWeather

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\Get-BirdWeatherGraphQLVariable.Tests.ps1

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

#Region     [ Parameters ]

#Available in Discovery & Run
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

#EndRegion  [ Parameters ]

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
}

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $Map = @(
        @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
        @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 1 },
        @{ Parameter = 'SpeciesIds'; Name = 'speciesIds'; Variable = 'speciesIds'; Type = '[ID!]'; Level = 1 },
        @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 1; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from' }; Required = @() },
        @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 1; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') }
    )
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] version of [ Get-BirdWeatherGraphQLVariable ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    It "Only returns the parameters that are bound" {
        $Variables = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ StationId = '21934'; First = 5 } -Map $Map)

        $Variables.Count | Should -Be 2
        $Variables.Variable | Should -Be @('id', 'first')
    }

    It "Returns the name, type, level, & value of a variable" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ StationId = '21934' } -Map $Map)[0]

        $Variable.Name | Should -Be 'id'
        $Variable.Type | Should -Be 'ID!'
        $Variable.Level | Should -Be 0
        $Variable.Value | Should -Be '21934'
    }

    It "Returns nothing when no parameters are bound" {
        @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ Raw = $true; Verbose = $true } -Map $Map).Count | Should -Be 0
    }

    It "Keeps an array as an array" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ SpeciesIds = [string[]]@('1') } -Map $Map)[0]

        ($Variable.Value -is [System.Array]) | Should -BeTrue
        @($Variable.Value).Count | Should -Be 1
    }

    It "Combines the parameters of an input object into one variable" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ PeriodCount = 7; PeriodUnit = 'day' } -Map $Map)[0]

        $Variable.Name | Should -Be 'period'
        $Variable.Value.count | Should -Be 7
        $Variable.Value.unit | Should -Be 'day'
        $Variable.Value.Contains('from') | Should -Be $false
    }

    It "Requires all of the required fields of an input object" {
        { Get-BirdWeatherGraphQLVariable -BoundParameter @{ NorthEastLat = 45.5 } -Map $Map } | Should -Throw '*NorthEastLon*'
    }

    It "Uses the input object when the required fields are used" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ NorthEastLat = 45.5; NorthEastLon = -100.25 } -Map $Map)[0]

        $Variable.Value.lat | Should -Be 45.5
        $Variable.Value.lon | Should -Be -100.25
    }

    It "Sends a date without a time as a date" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ PeriodFrom = [datetime]::new(2025, 1, 2) } -Map $Map)[0]

        $Variable.Value.from | Should -Be '2025-01-02'
    }

    It "Sends a date with a time as an ISO 8601 date-time" {
        $Variable = @(Get-BirdWeatherGraphQLVariable -BoundParameter @{ PeriodFrom = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc) } -Map $Map)[0]

        $Variable.Value.from | Should -Be '2025-01-02T03:04:05Z'
    }

}
