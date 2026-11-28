<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the public functions of the Celerium.BirdWeather module

.DESCRIPTION
    Pester tests for the public functions of the Celerium.BirdWeather module

    The functions are generated from the BirdWeather GraphQL schema (docs\BirdWeatherGraphQL.json) & are
    tracked in the endpoints.csv file. The tests are created from the CSV file so that every function
    is tested with the same checks

    No test makes a request to the BirdWeather API, the web requests are mocked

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
    Invoke-Pester -Path .\PublicFunctions.Tests.ps1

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

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName     = (Get-Item -Path $PSCommandPath).Name
    $EndpointData       = Get-TestEndpointData -Api GraphQL
    $Implemented        = $EndpointData.Implemented

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $ModulePath         = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData       = Get-TestEndpointData -Api GraphQL

    $Schema = (Get-Content -Path (Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json') -Raw | ConvertFrom-Json).data.__schema

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    BeforeAll {
        Mock Invoke-BirdWeatherRequest -ModuleName $ModuleName { }
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    Context "[ endpoints.csv ] tracking" {

        It "Has a function for every query in the schema" {
            $QueryType = $Schema.types | Where-Object { $_.name -eq $Schema.queryType.name }

            foreach ($Field in $QueryType.fields) {
                $Row = $EndpointData.Rows | Where-Object { $_.EndpointUri -eq "Query.$($Field.name)" }

                $Row | Should -Not -BeNullOrEmpty -Because "[ $($Field.name) ] is a query in the schema"
                $Row.Function | Should -Not -BeNullOrEmpty
                $Row.Complete | Should -Be 'Yes'
            }
        }

        It "Has a function for every mutation in the schema" {
            if (-not $Schema.mutationType) { Set-ItResult -Skipped -Because 'the schema does not have any mutations'; return }

            $MutationType = $Schema.types | Where-Object { $_.name -eq $Schema.mutationType.name }
            foreach ($Field in $MutationType.fields) {
                ($EndpointData.Rows | Where-Object { $_.EndpointUri -eq "Mutation.$($Field.name)" }).Function | Should -Not -BeNullOrEmpty
            }
        }

        It "Tracks every subscription in the schema as not supported" {
            if (-not $Schema.subscriptionType) { Set-ItResult -Skipped -Because 'the schema does not have any subscriptions'; return }

            $SubscriptionType = $Schema.types | Where-Object { $_.name -eq $Schema.subscriptionType.name }
            foreach ($Field in $SubscriptionType.fields) {
                $Row = $EndpointData.Rows | Where-Object { $_.EndpointUri -eq "Subscription.$($Field.name)" }

                $Row | Should -Not -BeNullOrEmpty
                $Row.Complete | Should -Be 'No'
                $Row.Function | Should -BeNullOrEmpty
            }
        }

        It "Only tracks subscriptions without a function" {
            $EndpointData.NotImplemented.EndpointUri | ForEach-Object { $_ | Should -BeLike 'Subscription.*' }
        }

        It "Has functions for the fields of the objects that have arguments" {
            $EndpointData.Implemented.EndpointUri | Should -Contain 'Query.station.detections'
            $EndpointData.Implemented.EndpointUri | Should -Contain 'Query.station.sensors.environmentHistory'
            $EndpointData.Implemented.EndpointUri | Should -Contain 'Query.species.topDetections'
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys

            foreach ($Function in (($EndpointData.Implemented.FunctionName + $EndpointData.Custom.Function) | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            # The functions of the REST API are tracked in the same file
            $Tracked = @($EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function } | ForEach-Object { $_.Function })
            $Other = @((Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked })

            $Other.Count | Should -Be 20
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Tracks the custom function with the GraphQL/Custom category" {
            $EndpointData.Custom.Function | Should -Contain 'Get-BirdWeatherGraphQLQuery'
            @($EndpointData.Rows | Where-Object { $_.Category -eq 'Custom' }).Count | Should -Be 0
        }

        It "Only has GraphQL functions in the GraphQL categories" {
            $Names = @($EndpointData.ApiRows.Function | Where-Object { $_ })
            $Names | Where-Object { $_ -notlike '*-BirdWeatherGraphQL*' } | Should -BeNullOrEmpty
        }

        It "Uses Get- for queries, New- for POST, Set- for PUT\PATCH, & Remove- for DELETE" {
            $Bad = $EndpointData.ApiRows | Where-Object { $_.Function -and -not (
                ($_.Method -eq 'GET' -and $_.Function -like 'Get-BirdWeatherGraphQL*') -or
                ($_.Method -eq 'POST' -and $_.Function -like 'New-BirdWeatherGraphQL*') -or
                ($_.Method -in 'PUT', 'PATCH' -and $_.Function -like 'Set-BirdWeatherGraphQL*') -or
                ($_.Method -eq 'DELETE' -and $_.Function -like 'Remove-BirdWeatherGraphQL*')
            ) }

            $Bad | Should -BeNullOrEmpty
        }

    }

    Context "[ <functionName> ] <endpointUri>" -ForEach $Implemented {

        It "[ <functionName> ] is exported by the module" {
            Get-Command -Name $FunctionName -Module $ModuleName -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "[ <functionName> ] uses the GraphQL API of the dispatcher" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -Api GraphQL
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Api -eq 'GraphQL' }
            $Command.Definition | Should -Match 'Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams'
        }

        It "[ <functionName> ] queries the expected field path" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -Api GraphQL
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ($Path -join '.') -eq ($ExpectedPath -join '.') -and $Selection -and ([bool]$Connection -eq $IsConnection)
            }
        }

        It "[ <functionName> ] sends every parameter as a variable" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -Api GraphQL -All
            if ($IsWrite) { $Parameters.Confirm = $false }

            # Parameters that belong to an input object, such as PeriodCount & PeriodUnit, are sent as one variable
            $Groups     = [regex]::Matches($Command.Definition, 'Fields = @\{([^}]*)\}')
            $Grouped    = ($Groups | ForEach-Object { ([regex]::Matches($_.Groups[1].Value, "\w+ = '")).Count } | Measure-Object -Sum).Sum
            $SkipNames  = @('Property', 'AllResults', 'MaxResults', 'Raw', 'Confirm', 'WhatIf')
            $Expected   = @($Parameters.Keys | Where-Object { $_ -notin $SkipNames }).Count - [int]$Grouped + $Groups.Count

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                @($Variable).Count -eq $Expected -and -not @($Variable | Where-Object { $null -eq $_.Value })
            }
        }

        It "[ <functionName> ] uses a variable name that is valid in GraphQL" {
            $Command = Get-Command -Name $FunctionName -Module $ModuleName
            $Names   = [regex]::Matches($Command.Definition, "Variable = '([^']+)'") | ForEach-Object { $_.Groups[1].Value }

            $Names | Should -Not -BeNullOrEmpty
            foreach ($Name in $Names) { $Name | Should -Match '^[_A-Za-z][_0-9A-Za-z]*$' }
        }

        It "[ <functionName> ] has parameters in PascalCase" {
            $Command = Get-Command -Name $FunctionName -Module $ModuleName
            $Names   = $Command.Parameters.Keys | Where-Object { $_ -notin [System.Management.Automation.PSCmdlet]::CommonParameters -and $_ -notin [System.Management.Automation.PSCmdlet]::OptionalCommonParameters }

            foreach ($Name in $Names) { $Name | Should -MatchExactly '^[A-Z][A-Za-z0-9]*$' }
        }

        It "[ <functionName> ] has a short [ BWG ] alias" {
            $Alias = $FunctionName -replace '-BirdWeatherGraphQL', '-BWG'

            (Get-Alias -Name $Alias).ResolvedCommandName | Should -Be $FunctionName
        }

        It "[ <functionName> ] does not send anything with -WhatIf" -Skip:(-not $IsWrite) {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -Api GraphQL

            & $FunctionName @Parameters -WhatIf > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

    Context "[ $ModuleName ] behavior" {

        It "Passes -Raw to the request" {
            Get-BirdWeatherGraphQLStations -Raw > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Raw -eq $true }
        }

        It "Passes -AllResults & -MaxResults to the request" {
            Get-BirdWeatherGraphQLStations -AllResults -MaxResults 10 > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $AllResults -eq $true -and $MaxResults -eq 10 -and $Connection }
        }

        It "Does not have -AllResults when the field is not a connection" {
            (Get-Command -Name Get-BirdWeatherGraphQLCounts).Parameters.Keys | Should -Not -Contain 'AllResults'
        }

        It "Uses the properties that are defined" {
            Get-BirdWeatherGraphQLStation -StationId '21934' -Property 'Name', 'coords.lat' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Selection -eq 'name coords { lat }' }
        }

        It "Uses the default properties when no property is defined" {
            Get-BirdWeatherGraphQLStation -StationId '21934' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Selection -like '*continent*coords { lat lon }*id*name*' }
        }

        It "Sends the station id as a variable of the station field" {
            Get-BirdWeatherGraphQLStation -StationId '21934' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                @($Variable).Count -eq 1 -and $Variable[0].Name -eq 'id' -and $Variable[0].Type -eq 'ID!' -and $Variable[0].Level -eq 0 -and $Variable[0].Value -eq '21934'
            }
        }

        It "Accepts the station id from the pipeline by property name" {
            [PSCustomObject]@{ id = '21934' } | Get-BirdWeatherGraphQLStation > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Variable[0].Value -eq '21934' }
        }

        It "Accepts the station id by position" {
            Get-BirdWeatherGraphQLStation '21934' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Variable[0].Value -eq '21934' }
        }

        It "Sends the arguments of a nested field on the level of the field" {
            Get-BirdWeatherGraphQLStationDetections -StationId '21934' -First 5 > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ($Variable | Where-Object { $_.Name -eq 'id' }).Level -eq 0 -and ($Variable | Where-Object { $_.Name -eq 'first' }).Level -eq 1
            }
        }

        It "Combines the period parameters into one input object" {
            Get-BirdWeatherGraphQLStationDetections -StationId '21934' -PeriodCount 7 -PeriodUnit 'day' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Period = $Variable | Where-Object { $_.Name -eq 'period' }
                $Period.Type -eq 'InputDuration' -and $Period.Value.count -eq 7 -and $Period.Value.unit -eq 'day'
            }
        }

        It "Combines the bounding box parameters into input objects" {
            Get-BirdWeatherGraphQLDetections -NorthEastLat 45 -NorthEastLon -100 -SouthWestLat 43 -SouthWestLon -104 > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $NorthEast = $Variable | Where-Object { $_.Name -eq 'ne' }
                $SouthWest = $Variable | Where-Object { $_.Name -eq 'sw' }
                $NorthEast.Value.lat -eq 45 -and $NorthEast.Value.lon -eq -100 -and $SouthWest.Value.lat -eq 43 -and $SouthWest.Value.lon -eq -104
            }
        }

        It "Does not allow a bounding box with only one coordinate" {
            { Get-BirdWeatherGraphQLDetections -NorthEastLat 45 } | Should -Throw '*NorthEastLon*'
        }

        It "Does not allow a latitude that is out of range" {
            { Get-BirdWeatherGraphQLDetections -NorthEastLat 95 -NorthEastLon 10 } | Should -Throw
        }

        It "Does not allow a period unit that is not supported" {
            { Get-BirdWeatherGraphQLDetections -PeriodCount 1 -PeriodUnit 'fortnight' } | Should -Throw
        }

        It "Requires a center for the eBird sightings" {
            (Get-Command -Name Get-BirdWeatherGraphQLEbirdSightings).Parameters['CenterLat'].Attributes.Mandatory | Should -Contain $true
            (Get-Command -Name Get-BirdWeatherGraphQLEbirdSightings).Parameters['SpeciesId'].Attributes.Mandatory | Should -Contain $true
        }

        It "Uses a species id or a scientific name for a species" {
            Get-BirdWeatherGraphQLSpecies -SpeciesId '123' > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Variable[0].Name -eq 'id' }

            Get-BirdWeatherGraphQLSpecies -ScientificName 'Poecile atricapillus' > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Variable[0].Name -eq 'scientificName' }

            { Get-BirdWeatherGraphQLSpecies -SpeciesId '123' -ScientificName 'Poecile atricapillus' } | Should -Throw
        }

        It "Only allows the models of the schema" {
            $Allowed = ((Get-Command -Name Get-BirdWeatherGraphQLSpeciesProbabilities).Parameters['Model'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }).ValidValues

            $Allowed | Should -Contain 'BIRDNET'
            { Get-BirdWeatherGraphQLSpeciesProbabilities -SpeciesId '1' -Model 'NOPE' } | Should -Throw
        }

        It "Sends a date as a date variable" {
            Get-BirdWeatherGraphQLDetections -PeriodFrom ([datetime]::new(2025, 1, 2)) -PeriodTo ([datetime]::new(2025, 1, 3)) > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Period = $Variable | Where-Object { $_.Name -eq 'period' }
                $Period.Value.from -eq '2025-01-02' -and $Period.Value.to -eq '2025-01-03'
            }
        }

        It "Sends a custom query with the GraphQL API of the dispatcher" {
            Get-BirdWeatherGraphQLQuery -Query 'query { counts { stations } }' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Api -eq 'GraphQL' }
        }

        It "Sends a custom query as is" {
            Get-BirdWeatherGraphQLQuery -Query 'query { counts { stations } }' > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Query -eq 'query { counts { stations } }' -and -not $QueryVariable }
        }

        It "Sends the variables of a custom query" {
            Get-BirdWeatherGraphQLQuery -Query 'query($id: ID!) { station(id: $id) { id } }' -Variable @{ id = '1' } > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $QueryVariable.id -eq '1' }
        }

        It "Does not send a mutation or subscription with the custom query function" {
            { Get-BirdWeatherGraphQLQuery -Query 'mutation { updateStation(id: 1) { id } }' } | Should -Throw '*Only GraphQL queries*'
            { Get-BirdWeatherGraphQLQuery -Query 'subscription { newDetection { detection { id } } }' } | Should -Throw '*Only GraphQL queries*'

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

}

Describe "Testing the requests of the public functions without mocking the request function with [ $PesterTestName ]" -Tag @('public', 'request') {

    BeforeAll {
        Add-BirdWeatherBaseURI -BaseURI 'https://app.birdweather.com'
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    }

    BeforeEach {
        $global:TestLastBody = $null

        Mock Invoke-WebRequest -ModuleName $ModuleName {
            $global:TestLastBody = [System.Text.Encoding]::UTF8.GetString($Body) | ConvertFrom-Json
            New-FakeWebResponse -Json '{"data":{"station":{"detections":{"nodes":[{"id":"1"}],"pageInfo":{"hasNextPage":false,"endCursor":null},"totalCount":1}}}}'
        }
    }

    AfterAll {
        Remove-Variable -Name TestLastBody -Scope Global -ErrorAction SilentlyContinue
    }

    It "Builds the GraphQL document of a nested connection" {
        $Result = Get-BirdWeatherGraphQLStationDetections -StationId '21934' -First 1 -PeriodCount 7 -PeriodUnit 'day' -Property 'id', 'species.commonName'

        $Result.id | Should -Be '1'
        $global:TestLastBody.query | Should -Be 'query StationDetections($id: ID!, $first: Int, $period: InputDuration) { station(id: $id) { detections(first: $first, period: $period) { nodes { id species { commonName } } pageInfo { hasNextPage endCursor } totalCount } } }'
        $global:TestLastBody.variables.id | Should -Be '21934'
        $global:TestLastBody.variables.first | Should -Be 1
        $global:TestLastBody.variables.period.count | Should -Be 7
        $global:TestLastBody.variables.period.unit | Should -Be 'day'
    }

}
