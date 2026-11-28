<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-GraphQLStationOverviewExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Shows an overview of one BirdWeather station

.DESCRIPTION
    The Invoke-GraphQLStationOverviewExample script shows the details, counts, top species, latest detections,
    & the latest sensor readings of one BirdWeather station

    Every request is a read-only query. The BirdWeather GraphQL API is public so an API token is
    not needed, a token that is defined with the BIRDWEATHER_API_KEY environment variable is used when it is set

.PARAMETER StationId
    The ID of the station
    Default value: the BIRDWEATHER_STATION_ID environment variable or 21934

.PARAMETER PeriodDays
    The number of days that are used for the counts & detections
    Default value: 7

.PARAMETER Top
    The number of top species & latest detections that are returned
    Default value: 5

.EXAMPLE
    .\Invoke-GraphQLStationOverviewExample.ps1

    Shows the overview of station 21934

.EXAMPLE
    .\Invoke-GraphQLStationOverviewExample.ps1 -StationId 12345 -PeriodDays 30 -Top 10

    Shows the overview of station 12345 for the last 30 days

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://celerium.org

#>

#Requires -Version 5.1

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$StationId = $(if ($env:BIRDWEATHER_STATION_ID) { $env:BIRDWEATHER_STATION_ID -replace '^[A-Za-z]+-', '' } else { '21934' }),

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 365)]
    [int]$PeriodDays = 7,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 100)]
    [int]$Top = 5
)

if (-not (Get-Module -Name Celerium.BirdWeather)) { Import-Module -Name Celerium.BirdWeather -MinimumVersion 1.0.0 -ErrorAction Stop }

$Station = Get-BirdWeatherGraphQLStation -StationId $StationId -Property 'id', 'name', 'type', 'state', 'country', 'timezone', 'coords.lat', 'coords.lon', 'earliestDetectionAt', 'latestDetectionAt'

$Counts = Get-BirdWeatherGraphQLStationCounts -StationId $StationId -PeriodCount $PeriodDays -PeriodUnit day

$TopSpecies = Get-BirdWeatherGraphQLStationTopSpecies -StationId $StationId -PeriodCount $PeriodDays -PeriodUnit day -Limit $Top -Property 'count', 'species.commonName', 'species.scientificName'

$Detections = Get-BirdWeatherGraphQLStationDetections -StationId $StationId -PeriodCount $PeriodDays -PeriodUnit day -First $Top -Property 'timestamp', 'confidence', 'species.commonName'

$Sensors = Get-BirdWeatherGraphQLStationSensors -StationId $StationId -Property 'environment.temperature', 'environment.humidity', 'system.batteryVoltage', 'system.wifiRssi'

[PSCustomObject]@{
    Id                  = $Station.id
    Name                = $Station.name
    Type                = $Station.type
    Location            = (@($Station.state, $Station.country) | Where-Object { $_ }) -join ', '
    Timezone            = $Station.timezone
    Latitude            = $Station.coords.lat
    Longitude           = $Station.coords.lon
    LatestDetectionAt   = $Station.latestDetectionAt
    PeriodDays          = $PeriodDays
    Detections          = $Counts.detections
    Species             = $Counts.species
    TopSpecies          = @($TopSpecies | ForEach-Object { [PSCustomObject]@{ Species = $_.species.commonName; Count = $_.count } })
    LatestDetections    = @($Detections | ForEach-Object { [PSCustomObject]@{ Timestamp = $_.timestamp; Species = $_.species.commonName; Confidence = $_.confidence } })
    Temperature         = $Sensors.environment.temperature
    Humidity            = $Sensors.environment.humidity
    BatteryVoltage      = $Sensors.system.batteryVoltage
}
