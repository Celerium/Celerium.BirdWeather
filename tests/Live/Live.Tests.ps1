<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Live.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Optional read-only integration tests against the real BirdWeather APIs

.DESCRIPTION
    Pester tests that make real read-only requests against the BirdWeather REST API (GET requests) &
    the BirdWeather GraphQL API (queries)

    These tests are tagged with 'Live' and are excluded by default. They are skipped unless the
    following environment variable is set:

        BIRDWEATHER_STATION_ID        The numeric ID of the station that the tests are allowed to read, such as 21934
                                      (a PUC-21934 style value is accepted, the prefix is removed because the APIs
                                      only know the numeric ID)

    The REST tests are skipped unless the station token is set as well:

        BIRDWEATHER_STATION_TOKEN     The station token of that station

    BIRDWEATHER_BASE_URI & BIRDWEATHER_API_KEY (the GraphQL API key) are optional

    Only read-only functions are used. No function that creates or changes data (New-, Set-, Remove-)
    is called, not even the species lookup that only reads data, & no GraphQL mutation is sent. When the
    station can not be found the tests that are scoped to the station are skipped

    The tests send at most 24 requests (paged requests use large pages & a short time window) and wait
    500 ms between the requests of the tests to stay well below the BirdWeather rate limits

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    .\build\Invoke-PesterTests.ps1 -Version 1.0.0 -IncludeTag Live -ExcludeTag Online

    Runs only the live tests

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

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $NoStation      = -not $env:BIRDWEATHER_STATION_ID
    $NoToken        = -not ($env:BIRDWEATHER_STATION_ID -and $env:BIRDWEATHER_STATION_TOKEN)
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    if ($env:BIRDWEATHER_STATION_ID) {

        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment

        # The APIs use the numeric station ID, the PUC-21934 style name of a device is reduced to 21934
        $StationId  = ([string]$env:BIRDWEATHER_STATION_ID).Trim() -replace '^[A-Za-z]+-', ''
        $Station    = $null

        try { $Station = Get-BirdWeatherGraphQLStation -StationId $StationId -WarningAction SilentlyContinue }
        catch { Write-Warning "The station [ $StationId ] was not found, the tests that are scoped to the station are skipped - $($_.Exception.Message)" }
        Start-Sleep -Milliseconds 500

    }

    function Assert-Station {
        # Skips a test when the station lookup missed, so that no test runs without the station scope
        if (-not $Station) { Set-ItResult -Skipped -Because "the station [ $StationId ] was not found" }
        return [bool]$Station
    }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the live read-only functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Live') -Skip:$NoStation {

    AfterEach {
        # Keeps the request rate low
        Start-Sleep -Milliseconds 500
    }

    Context "Connection" {

        It "The REST connection test is successful" -Skip:$NoToken {
            (Test-BirdWeatherAPIKey -Api REST).StatusCode | Should -Be 200
        }

        It "The GraphQL connection test is successful" {
            (Test-BirdWeatherAPIKey -Api GraphQL).StatusCode | Should -Be 200
        }

    }

    Context "REST station" -Skip:$NoToken {

        It "Throws for a station that does not exist" {
            { Get-BirdWeatherRESTStationStats -Token 'not-a-real-station-token' -WarningAction SilentlyContinue } | Should -Throw
        }

        It "Gets the detection & species counts" {
            if (-not (Assert-Station)) { return }

            $Stats = Get-BirdWeatherRESTStationStats
            [int64]$Stats.detections | Should -BeGreaterOrEqual 0
            [int64]$Stats.species | Should -BeGreaterOrEqual 0
            $Stats.PSObject.Properties.Name | Should -Not -Contain 'success'
        }

        It "Limits the species of the station" {
            if (-not (Assert-Station)) { return }

            $Species = @(Get-BirdWeatherRESTStationSpecies -Limit 2)
            $Species.Count | Should -BeLessOrEqual 2
            foreach ($Item in $Species) { $Item.commonName | Should -Not -BeNullOrEmpty }
        }

        It "Returns every species of the station without duplicates" {
            if (-not (Assert-Station)) { return }

            $Species = @(Get-BirdWeatherRESTStationSpecies -Limit 100 -AllResults)
            @($Species.id | Select-Object -Unique).Count | Should -Be $Species.Count -Because 'paging should not return duplicates'
        }

    }

    Context "REST detections" -Skip:$NoToken {

        BeforeAll {
            # One request is shared by the tests below
            $Recent = if ($Station) { @(Get-BirdWeatherRESTStationDetections -Limit 5) } else { @() }
        }

        It "Limits the detections & only returns detections of the station" {
            if (-not (Assert-Station)) { return }

            $Recent.Count | Should -BeLessOrEqual 5
            foreach ($Detection in $Recent) { [string]$Detection.stationId | Should -Be $StationId }
        }

        It "Gets a detection by ID" {
            if (-not (Assert-Station)) { return }
            if ($Recent.Count -eq 0) { Set-ItResult -Skipped -Because 'the station has no detections'; return }

            $Single = Get-BirdWeatherRESTStationDetections -Id $Recent[0].id
            $Single.id | Should -Be $Recent[0].id
            [string]$Single.stationId | Should -Be $StationId
        }

        It "Gets a detection by ID without a token" {
            if (-not (Assert-Station)) { return }
            if ($Recent.Count -eq 0) { Set-ItResult -Skipped -Because 'the station has no detections'; return }

            (Get-BirdWeatherRESTDetectionsById -Id $Recent[0].id).id | Should -Be $Recent[0].id
        }

        It "Filters the detections by species" {
            if (-not (Assert-Station)) { return }
            if ($Recent.Count -eq 0) { Set-ItResult -Skipped -Because 'the station has no detections'; return }

            # The species of a recent detection, the station species list can be empty (it defaults to the current day)
            $SpeciesId  = $Recent[0].species.id
            $SpeciesId | Should -Not -BeNullOrEmpty
            $Detections = @(Get-BirdWeatherRESTStationDetections -SpeciesId $SpeciesId -Limit 5)
            foreach ($Detection in $Detections) { $Detection.species.id | Should -Be $SpeciesId }
        }

    }

    Context "REST species" {

        It "Gets a species by ID" {
            $Species = Get-BirdWeatherRESTSpeciesById -Id 120
            $Species.id | Should -Be 120
            $Species.commonName | Should -Be 'Black-capped Chickadee'
        }

    }

    Context "GraphQL network" {

        It "Returns the counts of the whole network" {
            $Counts = Get-BirdWeatherGraphQLCounts

            $Counts.stations | Should -BeGreaterThan 0
            $Counts.species | Should -BeGreaterThan 0
        }

        It "Lists the stations & returns the total count with -Raw" {
            $Raw = Get-BirdWeatherGraphQLStations -First 3 -Raw

            @($Raw.data.stations.nodes).Count | Should -Be 3
            $Raw.data.stations.totalCount | Should -BeGreaterThan 3
        }

        It "Returns every node with -AllResults without duplicates" {
            # Two pages of one station each
            $Stations = @(Get-BirdWeatherGraphQLStations -First 1 -AllResults -MaxResults 2)

            $Stations.Count | Should -Be 2
            ($Stations.id | Select-Object -Unique).Count | Should -Be $Stations.Count
        }

        It "Searches for a species & gets it by ID" {
            $Species = @(Get-BirdWeatherGraphQLSearchSpecies -Query 'chickadee' -First 3)

            $Species.Count | Should -BeGreaterThan 0
            $Species[0].commonName | Should -Not -BeNullOrEmpty

            Start-Sleep -Milliseconds 500
            (Get-BirdWeatherGraphQLSpecies -SpeciesId $Species[0].id -Property 'id', 'commonName').commonName | Should -Be $Species[0].commonName
        }

        It "Gets the top species of a period" {
            $Top = @(Get-BirdWeatherGraphQLTopSpecies -Limit 3 -PeriodCount 7 -PeriodUnit 'day')

            $Top.Count | Should -Be 3
            $Top[0].species.commonName | Should -Not -BeNullOrEmpty
        }

    }

    Context "GraphQL station" {

        It "Gets the station by ID" {
            if (-not (Assert-Station)) { return }

            $Station.id | Should -Be $StationId
            $Station.name | Should -Not -BeNullOrEmpty
        }

        It "Only returns the properties that are requested" {
            if (-not (Assert-Station)) { return }

            $Selected = Get-BirdWeatherGraphQLStation -StationId $StationId -Property 'id', 'coords.lat'

            @($Selected.PSObject.Properties.Name) | Should -Be @('id', 'coords')
            $Selected.coords.lat | Should -Not -BeNullOrEmpty
        }

        It "Returns an error for a station that does not exist" {
            { Get-BirdWeatherGraphQLStation -StationId '999999999' -WarningAction SilentlyContinue } | Should -Throw
        }

        It "Gets the detections of the station" {
            if (-not (Assert-Station)) { return }

            $Detections = @(Get-BirdWeatherGraphQLStationDetections -StationId $StationId -First 3)

            $Detections.Count | Should -BeLessOrEqual 3
            foreach ($Detection in $Detections) { $Detection.species.commonName | Should -Not -BeNullOrEmpty }
        }

        It "Sends a custom query with variables" {
            if (-not (Assert-Station)) { return }

            $Result = Get-BirdWeatherGraphQLQuery -Query 'query($id: ID!) { station(id: $id) { id } }' -Variable @{ id = $StationId }

            $Result.station.id | Should -Be $StationId
        }

    }

}
