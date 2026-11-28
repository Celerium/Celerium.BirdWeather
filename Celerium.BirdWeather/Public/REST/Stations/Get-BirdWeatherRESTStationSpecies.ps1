function Get-BirdWeatherRESTStationSpecies {
<#
    .SYNOPSIS
        Top Species

    .DESCRIPTION
        The Get-BirdWeatherRESTStationSpecies cmdlet invokes the GET method of the /stations/{token}/species endpoint (Top Species)

        Returns a list of species detected by the station, along with their detection counts.

        By default it will return the top species by detection count, but can be reordered by species common or scientific name.

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Classification
        Limit results to species with the given classification, or a comma-separated list of classifications (e.g. `bat,mammal`) [avian / amphibian / reptile / mammal / bat / insect].

        Allowed values:
        'avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect'

    .PARAMETER From
        Timestamp to filter detections from, in ISO8601 format. Overrides period if passed.
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Limit
        The maximum number of species to return (max 100, default: 100).
        Default value when not set: 100

        Valid range: 1 - 100

    .PARAMETER Locale
        Language locale to use for search query.

    .PARAMETER Mode
        Limit results to detections with the given soundscape mode [live / recorded / birdnetpi].

        Allowed values:
        'live', 'recorded', 'birdnetpi'

    .PARAMETER Order
        Sort order [asc / desc] (default: asc when sorting by name, otherwise desc).

        Allowed values:
        'asc', 'desc'

    .PARAMETER Page
        The page number of species to return (default: 1).
        Default value when not set: 1

        Valid range: 1 - 9223372036854775807

    .PARAMETER Period
        The time period to filter detections [day / week / month / all] (default: day).
        Default value when not set: day

        Allowed values:
        'day', 'week', 'month', 'all'

    .PARAMETER Query
        Limit results to species that match the given query (will be ignored if speciesId is provided).

    .PARAMETER Since
        Alias for `from` parameter. Overrides period if passed.

    .PARAMETER Sort
        Alternative field to sort by [common_name / scientific_name / top] (default: top).
        Default value when not set: top

        Allowed values:
        'common_name', 'scientific_name', 'top'

    .PARAMETER SpeciesId
        Limit results to the given species.

        Valid range: 1 - 9223372036854775807

    .PARAMETER To
        Timestamp to filter detections to, in ISO8601 format. Overrides period if passed.
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER AllResults
        Returns all items from the endpoint by following the pagination

        When using this parameter there is no need to use the cursor or page parameters
        Unless the limit parameter is set, the largest page size is used

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTStationSpecies

        Returns the result of the /stations/{token}/species endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationSpecies -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .EXAMPLE
        Get-BirdWeatherRESTStationSpecies -Limit 10

        Returns the result of the /stations/{token}/species endpoint limited to 10 items

    .EXAMPLE
        Get-BirdWeatherRESTStationSpecies -AllResults

        Returns every item from the /stations/{token}/species endpoint by following the pagination

    .NOTES
        Endpoint : GET /stations/{token}/species

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Stations/Get-BirdWeatherRESTStationSpecies.html
#>

    [CmdletBinding()]
    [Alias('Get-BWRStationSpecies')]
    param (
        [Parameter(Mandatory = $false)]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $false)]
        [ValidateSet('avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect')]
        [string[]]$Classification,

        [Parameter(Mandatory = $false)]
        [datetime]$From,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 100)]
        [int64]$Limit,

        [Parameter(Mandatory = $false)]
        [string]$Locale,

        [Parameter(Mandatory = $false)]
        [ValidateSet('live', 'recorded', 'birdnetpi')]
        [string]$Mode,

        [Parameter(Mandatory = $false)]
        [ValidateSet('asc', 'desc')]
        [string]$Order,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$Page,

        [Parameter(Mandatory = $false)]
        [ValidateSet('day', 'week', 'month', 'all')]
        [string]$Period,

        [Parameter(Mandatory = $false)]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [string]$Since,

        [Parameter(Mandatory = $false)]
        [ValidateSet('common_name', 'scientific_name', 'top')]
        [string]$Sort,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [datetime]$To,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = '/stations/{token}/species'
        $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Classification', 'From', 'Limit', 'Locale', 'Mode', 'Order', 'Page', 'Period', 'Query', 'Since', 'Sort', 'SpeciesId', 'To'
        if ($AllResults -and -not $PSBoundParameters.ContainsKey('Limit')) { $UriParameters['limit'] = 100 }
        $ResultProperty = 'species'
        $Pagination = 'Page'

        $InvokeParams = @{
            Method          = 'GET'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            AllResults      = $AllResults
            Raw             = $Raw
            Token           = $Token
        }
        if ($Pagination) { $InvokeParams.Pagination = $Pagination }

        $DebugParams = $InvokeParams.Clone()
        if ($DebugParams.Token) { $DebugParams.Token = '*******' }
        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-BirdWeatherRequest -Api REST @InvokeParams

    }

    end {}

}
