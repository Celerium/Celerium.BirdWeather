<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: ConvertTo-BirdWeatherGraphQLQuery.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the ConvertTo-BirdWeatherGraphQLQuery function

.DESCRIPTION
    Pester tests for the ConvertTo-BirdWeatherGraphQLQuery function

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
    Invoke-Pester -Path .\ConvertTo-BirdWeatherGraphQLQuery.Tests.ps1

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

Describe "Testing the [ $BuildTarget ] version of [ ConvertTo-BirdWeatherGraphQLQuery ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    It "Builds a query for a field without variables" {
        ConvertTo-BirdWeatherGraphQLQuery -Path 'counts' -Selection 'detections species' | Should -Be 'query Counts { counts { detections species } }'
    }

    It "Declares the variables & uses them as arguments" {
        $Variable = @(
            [PSCustomObject]@{ Variable = 'id'; Name = 'id'; Type = 'ID!'; Level = 0; Value = '21934' }
        )

        ConvertTo-BirdWeatherGraphQLQuery -Path 'station' -Variable $Variable -Selection 'id name' | Should -Be 'query Station($id: ID!) { station(id: $id) { id name } }'
    }

    It "Places the variables on the field of their level" {
        $Variable = @(
            [PSCustomObject]@{ Variable = 'id'; Name = 'id'; Type = 'ID!'; Level = 0; Value = '21934' },
            [PSCustomObject]@{ Variable = 'first'; Name = 'first'; Type = 'Int'; Level = 1; Value = 5 },
            [PSCustomObject]@{ Variable = 'period'; Name = 'period'; Type = 'InputDuration'; Level = 1; Value = @{ count = 1 } }
        )

        $Query = ConvertTo-BirdWeatherGraphQLQuery -Path 'station', 'detections' -Variable $Variable -Selection 'id' -Connection

        $Query | Should -Be 'query StationDetections($id: ID!, $first: Int, $period: InputDuration) { station(id: $id) { detections(first: $first, period: $period) { nodes { id } pageInfo { hasNextPage endCursor } totalCount } } }'
    }

    It "Uses the variable name when it is different from the argument name" {
        $Variable = @([PSCustomObject]@{ Variable = 'stationId'; Name = 'id'; Type = 'ID!'; Level = 0; Value = '1' })

        ConvertTo-BirdWeatherGraphQLQuery -Path 'station' -Variable $Variable -Selection 'id' | Should -Match 'station\(id: \$stationId\)'
    }

    It "Uses the defined operation name & type" {
        ConvertTo-BirdWeatherGraphQLQuery -Path 'updateStation' -Selection 'id' -OperationType Mutation -OperationName 'Rename' | Should -Be 'mutation Rename { updateStation { id } }'
    }

    It "Does not allow names that are not valid in GraphQL" {
        { ConvertTo-BirdWeatherGraphQLQuery -Path 'station { id }' -Selection 'id' } | Should -Throw
        { ConvertTo-BirdWeatherGraphQLQuery -Path 'station' -Selection 'id' -OperationName 'a b' } | Should -Throw
    }

}
