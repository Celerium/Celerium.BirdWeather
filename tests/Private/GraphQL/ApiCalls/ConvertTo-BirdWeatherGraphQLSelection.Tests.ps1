<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: ConvertTo-BirdWeatherGraphQLSelection.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the ConvertTo-BirdWeatherGraphQLSelection function

.DESCRIPTION
    Pester tests for the ConvertTo-BirdWeatherGraphQLSelection function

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
    Invoke-Pester -Path .\ConvertTo-BirdWeatherGraphQLSelection.Tests.ps1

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
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] version of [ ConvertTo-BirdWeatherGraphQLSelection ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    It "Uses the default properties when no properties are defined" {
        ConvertTo-BirdWeatherGraphQLSelection -Default 'id', 'name' | Should -Be 'id name'
    }

    It "Uses the defined properties instead of the default properties" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'type' -Default 'id', 'name' | Should -Be 'type'
    }

    It "Nests properties that use a dot" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'id', 'coords.lat', 'coords.lon' -Default 'id' | Should -Be 'id coords { lat lon }'
    }

    It "Nests more than one level" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'breakdown.stations.count' -Default 'id' | Should -Be 'breakdown { stations { count } }'
    }

    It "Does not repeat a property" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'id', 'id', 'species.id', 'species.id' -Default 'id' | Should -Be 'id species { id }'
    }

    It "Converts PascalCase names to GraphQL names" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'Id', 'Species.CommonName' -Default 'id' | Should -Be 'id species { commonName }'
    }

    It "Accepts comma separated values" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'id,name', 'type' -Default 'id' | Should -Be 'id name type'
    }

    It "Handles a property that is named like a dictionary member" {
        ConvertTo-BirdWeatherGraphQLSelection -Property 'count', 'keys', 'bins.count' -Default 'id' | Should -Be 'count keys bins { count }'
    }

    It "Does not allow names that are not valid in GraphQL" {
        { ConvertTo-BirdWeatherGraphQLSelection -Property 'id } mutation { x' -Default 'id' } | Should -Throw
        { ConvertTo-BirdWeatherGraphQLSelection -Property 'id.' -Default 'id' } | Should -Throw
        { ConvertTo-BirdWeatherGraphQLSelection -Property '1id' -Default 'id' } | Should -Throw
        { ConvertTo-BirdWeatherGraphQLSelection -Property 'id{x' -Default 'id' } | Should -Throw
    }

}
