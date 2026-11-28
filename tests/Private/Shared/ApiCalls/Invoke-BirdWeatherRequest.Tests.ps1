<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-BirdWeatherRequest.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Invoke-BirdWeatherRequest function

.DESCRIPTION
    Pester tests that verify the dispatcher passes the parameters of each API to the request function of
    that API, does not pass the Api parameter on, & keeps the parameter sets of the APIs exclusive

    The request functions are mocked & Invoke-WebRequest is mocked to throw, so no real API calls are made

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

    Mock Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName { 'rest-result' }
    Mock Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName { 'graphql-result' }
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
}

Describe "Testing the [ Invoke-BirdWeatherRequest ] dispatcher with [ $PesterTestName ]" -Tag @('private', 'dispatcher') {

    Context "[ Invoke-BirdWeatherRequest ] REST" {

        It "Has the short alias" {
            (Get-Alias -Name Invoke-BWRequest).ResolvedCommandName | Should -Be 'Invoke-BirdWeatherRequest'
        }

        It "Sends the request to the REST request function & returns the result" {
            Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' | Should -Be 'rest-result'

            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Splats every REST parameter" {
            $Filter = @{ limit = 5 }
            $Body   = @{ name = 'Station' }
            $Header = @{ 'X-Test' = '1' }

            Invoke-BirdWeatherRequest -Api REST -Method POST -ResourceURI '/stations/{token}/config' -UriFilter $Filter -MultiValueParameter 'species' -Headers $Header -Data $Body -InFile (Join-Path -Path (Get-TestRootPath) -ChildPath 'LICENSE') -ContentType 'text/plain' -Token '21934' -Pagination Cursor -ResultProperty 'detections' -AllResults -Raw > $null

            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $ResourceURI -ceq '/stations/{token}/config' -and $UriFilter['limit'] -eq 5 -and $MultiValueParameter -contains 'species' -and
                $Headers['X-Test'] -eq '1' -and $Data['name'] -eq 'Station' -and $InFile -like '*LICENSE' -and $ContentType -eq 'text/plain' -and $Token -eq '21934' -and
                $Pagination -eq 'Cursor' -and $ResultProperty -eq 'detections' -and $AllResults -eq $true -and $Raw -eq $true
            }
        }

        It "Does not pass the Api parameter to the REST request function" {
            Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' > $null

            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $PesterBoundParameters.ContainsKey('Api') }
        }

        It "Only passes the parameters that were used" {
            Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' > $null

            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                -not $PesterBoundParameters.ContainsKey('Method') -and -not $PesterBoundParameters.ContainsKey('Token') -and -not $PesterBoundParameters.ContainsKey('Raw') -and -not $PesterBoundParameters.ContainsKey('UriFilter')
            }
        }

        It "Does not change the default values of the REST request function" {
            # The dispatcher does not define a Method or ContentType value, the request function does
            $Command = Get-Command -Name Invoke-BirdWeatherRESTRequest
            $Command.Parameters['Method'].ParameterType | Should -Be ([string])
            (Get-Command -Name Invoke-BirdWeatherRequest).ScriptBlock.Ast.Extent.Text | Should -Not -Match "ContentType\s*=\s*'application/octet-stream'"
        }

    }

    Context "[ Invoke-BirdWeatherRequest ] GraphQL" {

        It "Sends a built request to the GraphQL request function & returns the result" {
            Invoke-BirdWeatherRequest -Api GraphQL -Path 'station' -Selection 'id name' | Should -Be 'graphql-result'

            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Splats every GraphQL parameter" {
            $Variables = @([PSCustomObject]@{ Variable = 'id'; Name = 'id'; Type = 'ID!'; Level = 0; Value = '21934' })

            Invoke-BirdWeatherRequest -Api GraphQL -Path 'station', 'detections' -Variable $Variables -Selection 'id' -Connection -OperationType Query -OperationName 'StationDetections' -MaxResults 10 -AllResults -Raw > $null

            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Path.Count -eq 2 -and $Path[0] -eq 'station' -and $Variable[0].Variable -eq 'id' -and $Selection -eq 'id' -and $Connection -eq $true -and $OperationType -eq 'Query' -and
                $OperationName -eq 'StationDetections' -and $MaxResults -eq 10 -and $AllResults -eq $true -and $Raw -eq $true
            }
        }

        It "Sends a GraphQL document with its variables" {
            Invoke-BirdWeatherRequest -Api GraphQL -Query 'query($id: ID!) { station(id: $id) { name } }' -QueryVariable @{ id = '21934' } > $null

            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Query -like 'query(*' -and $QueryVariable['id'] -eq '21934'
            }
        }

        It "Does not pass the Api parameter to the GraphQL request function" {
            Invoke-BirdWeatherRequest -Api GraphQL -Query 'query { counts { stations } }' > $null

            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $PesterBoundParameters.ContainsKey('Api') }
        }

        It "Passes a mutation operation type unchanged so that the request function can handle it" {
            Invoke-BirdWeatherRequest -Api GraphQL -Path 'x' -Selection 'id' -OperationType Mutation > $null

            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $OperationType -eq 'Mutation' }
        }

    }

    Context "[ Invoke-BirdWeatherRequest ] exclusive parameter sets" {

        It "Requires the Api parameter" {
            $Command = Get-Command -Name Invoke-BirdWeatherRequest
            foreach ($Set in $Command.ParameterSets) {
                ($Set.Parameters | Where-Object { $_.Name -eq 'Api' }).IsMandatory | Should -BeTrue
            }
        }

        It "Only allows REST & GraphQL as the Api" {
            $Validate = (Get-Command -Name Invoke-BirdWeatherRequest).Parameters['Api'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
            @($Validate.ValidValues) | Should -Be @('REST', 'GraphQL')
            { Invoke-BirdWeatherRequest -Api SOAP -ResourceURI '/x' } | Should -Throw
        }

        It "Has the REST & GraphQL parameter sets" {
            @((Get-Command -Name Invoke-BirdWeatherRequest).ParameterSets.Name | Sort-Object) | Should -Be @('GraphQL', 'REST')
        }

        It "Only uses the shared parameters in both parameter sets" {
            $Command = Get-Command -Name Invoke-BirdWeatherRequest
            $Common  = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters

            $Rest    = @(($Command.ParameterSets | Where-Object Name -eq 'REST').Parameters.Name | Where-Object { $_ -notin $Common })
            $GraphQL = @(($Command.ParameterSets | Where-Object Name -eq 'GraphQL').Parameters.Name | Where-Object { $_ -notin $Common })

            @($Rest | Where-Object { $_ -in $GraphQL } | Sort-Object) | Should -Be @('AllResults', 'Api', 'Raw')
        }

        It "Does not accept a GraphQL parameter with the REST API" {
            { Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' -Selection 'id' } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not accept a REST parameter with the GraphQL API" {
            { Invoke-BirdWeatherRequest -Api GraphQL -ResourceURI '/species/120' } | Should -Throw
            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not accept the parameters of both APIs at once" {
            { Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' -Query 'query { counts { stations } }' } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 0 -Exactly
            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not send a request when only the Api is defined" {
            { Invoke-BirdWeatherRequest -Api GraphQL -Raw } | Should -Throw '*Api parameter*'
            { Invoke-BirdWeatherRequest -Api REST -Raw } | Should -Throw '*ResourceURI parameter is required*'
            Should -Invoke Invoke-BirdWeatherGraphQLRequest -ModuleName $ModuleName -Times 0 -Exactly
            Should -Invoke Invoke-BirdWeatherRESTRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Requires a query or a path & selection with the GraphQL API" {
            { Invoke-BirdWeatherRequest -Api GraphQL -Path 'station' } | Should -Throw '*required*'
            { Invoke-BirdWeatherRequest -Api GraphQL -Selection 'id' } | Should -Throw '*required*'
        }

    }

}
