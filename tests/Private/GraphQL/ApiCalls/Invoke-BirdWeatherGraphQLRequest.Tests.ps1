<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-BirdWeatherGraphQLRequest.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Invoke-BirdWeatherGraphQLRequest function

.DESCRIPTION
    Pester tests for the Invoke-BirdWeatherGraphQLRequest function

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
    Invoke-Pester -Path .\Invoke-BirdWeatherGraphQLRequest.Tests.ps1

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
    Add-FakeHttpException

    function New-HttpError {
        param ([int]$StatusCode, [string]$Message = 'Request failed')

        $Exception = [FakeHttpException]::new($Message)
        $Exception.Response = [PSCustomObject]@{ StatusCode = $StatusCode; Headers = @{} }
        return $Exception
    }
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
    Remove-Variable -Name TestLastBody, TestLastHeaders, TestPage -Scope Global -ErrorAction SilentlyContinue
}

Describe "Testing the [ $BuildTarget ] version of [ Invoke-BirdWeatherGraphQLRequest ] with [ $PesterTestName ]" -Tag @('private') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    BeforeEach {
        Add-BirdWeatherBaseURI -BaseURI 'https://app.birdweather.com'
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue

        $global:TestLastBody = $null
        $global:TestLastHeaders = $null
        $global:TestPage = 0

        Mock Start-Sleep -ModuleName $ModuleName { }
        Mock Invoke-WebRequest -ModuleName $ModuleName {
            $global:TestLastBody = [System.Text.Encoding]::UTF8.GetString($Body)
            $global:TestLastHeaders = $Headers
            New-FakeWebResponse -Json '{"data":{"station":{"id":"21934","name":"Celerium-PUC-21934"}}}'
        }
    }

    Context "Request" {

        It "Sends a POST request to the GraphQL endpoint with a JSON body" {
            Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id name' > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $Uri -eq 'https://app.birdweather.com/graphql' -and $ContentType -like 'application/json*'
            }

            $Json = $global:TestLastBody | ConvertFrom-Json
            $Json.query | Should -Be 'query Station { station { id name } }'
        }

        It "Sends the variables in the body" {
            $Variable = @([PSCustomObject]@{ Variable = 'id'; Name = 'id'; Type = 'ID!'; Level = 0; Value = '21934' })

            Invoke-BirdWeatherGraphQLRequest -Path 'station' -Variable $Variable -Selection 'id' > $null

            $Json = $global:TestLastBody | ConvertFrom-Json
            $Json.query | Should -Be 'query Station($id: ID!) { station(id: $id) { id } }'
            $Json.variables.id | Should -Be '21934'
        }

        It "Sends non ASCII text as UTF-8" {
            $Variable = @([PSCustomObject]@{ Variable = 'query'; Name = 'query'; Type = 'String'; Level = 0; Value = "M$([char]0x00FC)ller" })

            Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Variable $Variable -Selection 'id' > $null

            ($global:TestLastBody | ConvertFrom-Json).variables.query | Should -Be "M$([char]0x00FC)ller"
        }

        It "Does not send an Authorization header without an API token" {
            Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' > $null

            $global:TestLastHeaders.ContainsKey('Authorization') | Should -Be $false
        }

        It "Sends the API token as a Bearer token" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' > $null

            $global:TestLastHeaders['Authorization'] | Should -Be 'Bearer abc123'
        }

        It "Does not store the API token in the debug variable" {
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' > $null

            $Debug = Get-Variable -Name 'Invoke_BirdWeatherGraphQLRequest_Parameters' -Scope Global -ValueOnly
            $Debug.Headers['Authorization'] | Should -Be 'Bearer *******'
            ($Debug | Out-String) | Should -Not -BeLike '*abc123*'
        }

        It "Throws when the base URI is not set" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue

            { Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' } | Should -Throw '*Add-BirdWeatherBaseURI*'
        }

    }

    Context "Response" {

        It "Returns the last field of the path" {
            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id name'

            $Result.id | Should -Be '21934'
            $Result.name | Should -Be 'Celerium-PUC-21934'
        }

        It "Returns the nodes of a connection" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"data":{"stations":{"nodes":[{"id":"1"},{"id":"2"}],"pageInfo":{"hasNextPage":true,"endCursor":"Mg"},"totalCount":10}}}' }

            $Result = @(Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection)

            $Result.Count | Should -Be 2
            $Result.id | Should -Be @('1', '2')
        }

        It "Does not return nodes that are null" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"data":{"stations":{"nodes":[{"id":"1"},null],"pageInfo":{"hasNextPage":false,"endCursor":null},"totalCount":2}}}' }

            @(Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection 3>$null).Count | Should -Be 1
        }

        It "Returns the full response with -Raw" {
            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -Raw

            $Result.data.station.id | Should -Be '21934'
        }

        It "Returns the data of a document" {
            $Result = Invoke-BirdWeatherGraphQLRequest -Query 'query { station(id: 21934) { id } }'

            $Result.station.id | Should -Be '21934'
            ($global:TestLastBody | ConvertFrom-Json).query | Should -Be 'query { station(id: 21934) { id } }'
        }

        It "Sends the variables of a document" {
            Invoke-BirdWeatherGraphQLRequest -Query 'query($id: ID!) { station(id: $id) { id } }' -QueryVariable @{ id = '21934' } > $null

            ($global:TestLastBody | ConvertFrom-Json).variables.id | Should -Be '21934'
        }

        It "Throws the GraphQL errors when there is no data" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"errors":[{"message":"Field ''nope'' doesn''t exist on type ''Query''","path":["query","nope"]}]}' }

            { Invoke-BirdWeatherGraphQLRequest -Path 'nope' -Selection 'id' } | Should -Throw "*doesn't exist on type*"
        }

        It "Returns the data & warns when the API returns data with errors" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"errors":[{"message":"Cannot return null for non-nullable field Station.timezone","path":["station","timezone"]}],"data":{"station":{"id":"1"}}}' }

            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id timezone' -WarningVariable Warnings -WarningAction SilentlyContinue

            $Result.id | Should -Be '1'
            "$Warnings" | Should -BeLike '*non-nullable field Station.timezone*'
        }

        It "Returns the full response with errors when using -Raw" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"errors":[{"message":"failed"}]}' }

            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -Raw

            $Result.errors[0].message | Should -Be 'failed'
        }

    }

    Context "Paging" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $global:TestPage++
                $global:TestLastBody = [System.Text.Encoding]::UTF8.GetString($Body)

                $Next = if ($global:TestPage -lt 3) { 'true' } else { 'false' }
                $First = ($global:TestPage - 1) * 2 + 1

                New-FakeWebResponse -Json ('{"data":{"stations":{"nodes":[{"id":"' + $First + '"},{"id":"' + ($First + 1) + '"}],"pageInfo":{"hasNextPage":' + $Next + ',"endCursor":"c' + $global:TestPage + '"},"totalCount":6}}}')
            }
        }

        It "Follows the cursor with -AllResults" {
            $Result = @(Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection -AllResults)

            $Result.Count | Should -Be 6
            $Result.id | Should -Be @('1', '2', '3', '4', '5', '6')
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Sends the cursor of the previous page & a default page size" {
            Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection -AllResults > $null

            $Json = $global:TestLastBody | ConvertFrom-Json
            $Json.variables.after | Should -Be 'c2'
            $Json.variables.first | Should -Be 100
            $Json.query | Should -BeLike 'query Stations($after: String, $first: Int)*'
        }

        It "Keeps the page size that was defined" {
            $Variable = @([PSCustomObject]@{ Variable = 'first'; Name = 'first'; Type = 'Int'; Level = 0; Value = 2 })

            Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Variable $Variable -Selection 'id' -Connection -AllResults > $null

            ($global:TestLastBody | ConvertFrom-Json).variables.first | Should -Be 2
        }

        It "Stops at -MaxResults" {
            $Result = @(Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection -AllResults -MaxResults 3)

            $Result.Count | Should -Be 3
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Combines the pages with -Raw" {
            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection -AllResults -Raw

            @($Result.data.stations.nodes).Count | Should -Be 6
            $Result.data.stations.pageInfo.hasNextPage | Should -Be $false
            $Result.data.stations.totalCount | Should -Be 6
        }

        It "Only sends one request without -AllResults" {
            Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Stops when the cursor does not change" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-FakeWebResponse -Json '{"data":{"stations":{"nodes":[{"id":"1"}],"pageInfo":{"hasNextPage":true,"endCursor":"same"},"totalCount":99}}}' }

            @(Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id' -Connection -AllResults).Count | Should -Be 2
        }

    }

    Context "Errors & retries" {

        It "Retries a query when the API is not available" {
            $global:TestPage = 0
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $global:TestPage++
                if ($global:TestPage -lt 3) { throw (New-HttpError -StatusCode 503) }
                New-FakeWebResponse -Json '{"data":{"station":{"id":"1"}}}'
            }

            $Result = Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -WarningAction SilentlyContinue

            $Result.id | Should -Be '1'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Stops retrying after the maximum attempts" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 429) }

            { Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Does not retry a mutation" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 503) }

            { Invoke-BirdWeatherGraphQLRequest -Path 'updateStation' -Selection 'id' -OperationType Mutation -WarningAction SilentlyContinue } | Should -Throw '*503*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Does not retry a GraphQL document that contains a mutation" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 503) }

            { Invoke-BirdWeatherGraphQLRequest -Query "mutation Test {`n  updateStation { id }`n}" -WarningAction SilentlyContinue } | Should -Throw '*503*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Retries a GraphQL document that only contains a query" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 503) }

            { Invoke-BirdWeatherGraphQLRequest -Query 'query { counts { stations } }' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Does not retry a request that was not found" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 404) }

            { Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -WarningAction SilentlyContinue } | Should -Throw '*404*Not found*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Reports an unauthorized request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw (New-HttpError -StatusCode 401) }

            { Invoke-BirdWeatherGraphQLRequest -Path 'station' -Selection 'id' -WarningAction SilentlyContinue } | Should -Throw '*401*Unauthorized*'
        }

    }

}
