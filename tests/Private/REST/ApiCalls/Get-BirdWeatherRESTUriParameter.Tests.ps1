<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Get-BirdWeatherRESTUriParameter.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Get-BirdWeatherRESTUriParameter function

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

    Context "[ $CommandName ] parameter filtering" {

        It "Should have an alias of [ Get-BWRUriParameter ]" {
            (Get-Alias -Name Get-BWRUriParameter).ResolvedCommandName | Should -Be 'Get-BirdWeatherRESTUriParameter'
        }

        It "Removes common parameters & module switches" {
            $Bound = @{ Limit = 10; Verbose = $true; Debug = $true; ErrorAction = 'Stop'; AllResults = $true; Raw = $true; WhatIf = $true }
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter $Bound
            $Result.Keys | Should -Be @('limit')
        }

        It "Removes excluded parameters" {
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ Token = 'abc'; Limit = 10 } -Exclude 'Token'
            $Result.Keys | Should -Not -Contain 'token'
            $Result.limit | Should -Be 10
        }

        It "Only keeps the included parameters" {
            $Bound  = @{ Token = 'abc'; Id = 1; CommonName = 'Chickadee'; Lat = 1.5; Confirm = $false }
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter $Bound -Include 'CommonName', 'Lat'
            $Result.Count | Should -Be 2
            $Result.commonName | Should -Be 'Chickadee'
            $Result.lat | Should -Be 1.5
        }

        It "Does not send an included parameter that is not bound" {
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ Limit = 10 } -Include 'Limit', 'Cursor'
            $Result.Keys | Should -Be @('limit')
        }

        It "Sends PascalCase parameters to the API with the first letter in lower case" {
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ SpeciesId = '1' }
            $Result.Keys | Should -Be @('speciesId')
        }

        It "Maps renamed parameters to the API name" {
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ ScientificName = 'a'; MinScore = 1 } -NameMap @{ ScientificName = 'scientific_name'; MinScore = 'min_score' }
            $Result.Keys | Should -Contain 'scientific_name'
            $Result.Keys | Should -Contain 'min_score'
            $Result.Keys | Should -Not -Contain 'scientificName'
        }

        It "Keeps the type of the values" {
            $Date   = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ From = $Date; Classification = [string[]]'bat', 'mammal' }
            $Result.from | Should -BeOfType [datetime]
            $Result.classification | Should -Be @('bat', 'mammal')
        }

        It "Returns an empty hashtable when nothing is left" {
            $Result = Get-BirdWeatherRESTUriParameter -BoundParameter @{ Verbose = $true }
            $Result | Should -BeOfType [hashtable]
            $Result.Count | Should -Be 0
        }

    }

}
