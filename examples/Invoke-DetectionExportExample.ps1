<#
.NOTES
    Copyright 1990-2026 Celerium

    NAME: Invoke-DetectionExportExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-14
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Returns (and optionally exports to CSV) the detections of a BirdWeather station

.DESCRIPTION
    The Invoke-DetectionExportExample.ps1 script gets every detection of a BirdWeather
    station within the last number of days & flattens them into one row per detection

    Only read-only (GET) requests are used

.PARAMETER Token
    The station token (or the station ID when an administrator API token is used)

    By default the station token that is stored with Add-BirdWeatherAPIKey or
    the BIRDWEATHER_STATION_TOKEN environment variable is used

.PARAMETER Days
    The number of days of detections to return

    Default value: 1

.PARAMETER Classification
    Only return detections of the defined classifications

    Allowed values:
        'avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect'

.PARAMETER Path
    The path of a CSV file to export the detections to

.EXAMPLE
    .\Invoke-DetectionExportExample.ps1 -Days 7

    Returns every detection of the last 7 days

.EXAMPLE
    .\Invoke-DetectionExportExample.ps1 -Token 21934 -Days 30 -Classification avian -Path .\Detections.csv

    Exports every bird detection of the last 30 days of the station with the ID 21934 to a CSV file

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
    [ValidateRange(1, 3650)]
    [int]$Days = 1,

    [Parameter(Mandatory = $false)]
    [ValidateSet('avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect')]
    [string[]]$Classification,

    [Parameter(Mandatory = $false)]
    [string]$Path
)

if (-not (Get-Module -Name Celerium.BirdWeather)) { Import-Module -Name Celerium.BirdWeather -MinimumVersion 1.0.0 -ErrorAction Stop }

$DetectionParameters = @{
    From        = (Get-Date).AddDays(-$Days)
    AllResults  = $true
}
if ($Token)             { $DetectionParameters.Token = $Token }
if ($Classification)    { $DetectionParameters.Classification = $Classification }

$Detections = @(Get-BirdWeatherRESTStationDetections @DetectionParameters)

$Rows = foreach ($Detection in $Detections) {
    [PSCustomObject]@{
        Id              = $Detection.id
        Timestamp       = $Detection.timestamp
        CommonName      = $Detection.species.commonName
        ScientificName  = $Detection.species.scientificName
        Classification  = $Detection.species.classification
        Confidence      = $Detection.confidence
        Probability     = $Detection.probability
        Certainty       = $Detection.certainty
        Mode            = $Detection.soundscape.mode
        SoundscapeUrl   = $Detection.soundscape.url
    }
}

if ($Path) {
    $Rows | Export-Csv -Path $Path -NoTypeInformation
    Write-Output "Exported [ $($Detections.Count) ] detections to [ $Path ]"
}

$Rows
