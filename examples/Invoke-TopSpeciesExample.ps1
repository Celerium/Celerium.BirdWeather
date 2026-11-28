<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-TopSpeciesExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Shows the top species of the BirdWeather network

.DESCRIPTION
    The Invoke-TopSpeciesExample script returns the network counts & the most detected species of a period. The
    species can be limited to one classification, such as 'avian' or 'bat'

    Every request is a read-only query. The BirdWeather GraphQL API is public so an API token is
    not needed, a token that is defined with the BIRDWEATHER_API_KEY environment variable is used when it is set

    The results can also be exported to a CSV file

.PARAMETER Classification
    Only return the species of the classification
    By default the species of all classifications are returned

.PARAMETER PeriodDays
    The number of days that are used for the counts
    Default value: 7

.PARAMETER Top
    The number of species that are returned
    Default value: 10

.PARAMETER CsvPath
    Exports the top species to a CSV file

.EXAMPLE
    .\Invoke-TopSpeciesExample.ps1

    Shows the 10 most detected species of the last 7 days

.EXAMPLE
    .\Invoke-TopSpeciesExample.ps1 -Classification avian -PeriodDays 30 -Top 5

    Shows the 5 most detected birds of the last 30 days

.EXAMPLE
    .\Invoke-TopSpeciesExample.ps1 -CsvPath .\TopSpecies.csv

    Shows the top species & exports them to a CSV file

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
    [ValidateSet('avian', 'amphibian', 'insect', 'mammal', 'bat')]
    [string]$Classification,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 365)]
    [int]$PeriodDays = 7,

    [Parameter(Mandatory = $false)]
    [ValidateRange(1, 500)]
    [int]$Top = 10,

    [Parameter(Mandatory = $false)]
    [string]$CsvPath
)

if (-not (Get-Module -Name Celerium.BirdWeather)) { Import-Module -Name Celerium.BirdWeather -MinimumVersion 1.0.0 -ErrorAction Stop }

$Counts = Get-BirdWeatherGraphQLCounts -PeriodCount $PeriodDays -PeriodUnit day -Property 'stations', 'species', 'detections'

Write-Output "BirdWeather network, last $PeriodDays days - $($Counts.stations) stations, $($Counts.species) species, $($Counts.detections) detections"

$TopParameters = @{
    Limit       = $Top
    PeriodCount = $PeriodDays
    PeriodUnit  = 'day'
    Property    = 'count', 'species.commonName', 'species.scientificName'
}
if ($Classification) { $TopParameters.Classifications = $Classification }

$Report = Get-BirdWeatherGraphQLTopSpecies @TopParameters | ForEach-Object {
    [PSCustomObject]@{
        Species         = $_.species.commonName
        ScientificName  = $_.species.scientificName
        Detections      = $_.count
    }
}

if ($CsvPath) {
    $Report | Export-Csv -Path $CsvPath -NoTypeInformation
    Write-Output "Exported [ $(@($Report).Count) ] species to [ $CsvPath ]"
}

$Report
