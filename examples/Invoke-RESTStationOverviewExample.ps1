<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: Invoke-RESTStationOverviewExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-14
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Shows an overview of a BirdWeather station

.DESCRIPTION
    The Invoke-RESTStationOverviewExample.ps1 script shows the detection & species counts,
    the most detected species, & the latest detections of a BirdWeather station

    Only read-only (GET) requests are used

.PARAMETER Token
    The station token (or the station ID when an administrator API token is used)

    By default the station token that is stored with Add-BirdWeatherAPIKey or
    the BIRDWEATHER_STATION_TOKEN environment variable is used

.PARAMETER Period
    The period of time to summarize

    Default value: week

    Allowed values:
        'day', 'week', 'month', 'all'

.PARAMETER Top
    The number of species & detections to show

    Default value: 10

.EXAMPLE
    .\Invoke-RESTStationOverviewExample.ps1

    Shows the overview of the last week for the station of the stored station token

.EXAMPLE
    .\Invoke-RESTStationOverviewExample.ps1 -Token 21934 -Period month -Top 5

    Shows the overview of the last month for the station with the ID 21934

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
    [string]$Token,

    [Parameter(Mandatory = $false)]
    [ValidateSet('day', 'week', 'month', 'all')]
    [string]$Period = 'week',

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 100)]
    [int]$Top = 10
)

if (-not (Get-Module -Name Celerium.BirdWeather)) { Import-Module -Name Celerium.BirdWeather -MinimumVersion 1.0.0 -ErrorAction Stop }

$StationParameters = @{}
if ($Token) { $StationParameters.Token = $Token }

$Stats      = Get-BirdWeatherRESTStationStats -Period $Period @StationParameters
$Species    = @(Get-BirdWeatherRESTStationSpecies -Period $Period -Limit $Top @StationParameters)
$Detections = @(Get-BirdWeatherRESTStationDetections -Limit $Top @StationParameters)

[PSCustomObject]@{
    Period              = $Period
    TotalDetections     = $Stats.detections
    TotalSpecies        = $Stats.species
}

Write-Output "Top [ $($Species.Count) ] species of the period"
$Species | Select-Object -Property id, commonName, scientificName, @{ Name = 'Detections'; Expression = { $_.detections.total } }, latestDetectionAt | Format-Table -AutoSize

Write-Output "Latest [ $($Detections.Count) ] detections"
$Detections | Select-Object -Property id, timestamp, @{ Name = 'Species'; Expression = { $_.species.commonName } }, confidence, certainty | Format-Table -AutoSize
