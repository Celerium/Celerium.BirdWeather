function Get-BirdWeatherRESTStationDetections {
<#
    .SYNOPSIS
        List Detections / Detection Info

    .DESCRIPTION
        Parameter set [ List ] - The Get-BirdWeatherRESTStationDetections cmdlet invokes the GET method of the /stations/{token}/detections endpoint (List Detections)

        Lists all detections associated with this station in timestamp descending order. When the detections result is empty, a fallback list (unfiltered_detections) is included.

        Parameters should be provided as query parameters. Pagination is cursor-based using limit/offset params.

        Parameter set [ ById ] - The Get-BirdWeatherRESTStationDetections cmdlet invokes the GET method of the /stations/{token}/detections/{id} endpoint (Detection Info)

        Retrieves information for the detection with the given ID.

        Bat detections additionally include a `behavior` field (a human-readable label, e.g. `Chase`), a `behavior_key` field (the machine key, one of `bat_search_open`, `bat_search_clutter`, `bat_chase`, `bat_feeding_buzz`, `bat_approach`, `bat_pass`, `bat_social`), and a `behavior_confidence` float (0...1). These fields are omitted from the response when no behavior classification is available.

        When the detection has a shortlist, the response includes a `shortlist` array, ranked by `weight` descending. Each entry is an alternative candidate species the analyzer considered for the detection, with `speciesId`, `commonName`, `scientificName`, and a normalized `weight` (0...1). The field is omitted for detections without a shortlist, and is served only for stations on the `bat` edition - `standard_bat` beta units are capped to the `bat` identification rung and never expose the candidates behind that commit.

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Behavior
        Limit results to detections with the given bat behavior, or a comma-separated list (e.g. `bat_chase,bat_feeding_buzz`) [bat_search_open / bat_search_clutter / bat_chase / bat_feeding_buzz / bat_approach / bat_pass / bat_social]. `bat_approach` also matches `bat_chase`.

        Allowed values:
        'bat_search_open', 'bat_search_clutter', 'bat_chase', 'bat_feeding_buzz', 'bat_approach', 'bat_pass', 'bat_social'

    .PARAMETER Classification
        Limit results to species with the given classification, or a comma-separated list of classifications (e.g. `bat,mammal`) [avian / amphibian / reptile / mammal / bat / insect].

        Allowed values:
        'avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect'

    .PARAMETER Cursor
        The ID of the last detection to begin pagination from.

        Valid range: 1 - 9223372036854775807

    .PARAMETER From
        The timestamp in ISO8601 format to filter detections from (inclusive).
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Limit
        The maximum number of detections to return (max 100, default: 100).
        Default value when not set: 100

        Valid range: 1 - 100

    .PARAMETER Locale
        Language locale to use for search query.

    .PARAMETER Mode
        Limit results to detections with the given soundscape mode [live / recorded / birdnetpi].

        Allowed values:
        'live', 'recorded', 'birdnetpi'

    .PARAMETER Query
        Limit results to species that match the given query (will be ignored if speciesId is provided).

    .PARAMETER Shortlist
        Include the species shortlist for each detection that has one (default: false). Only honoured for stations on the `bat` edition; ignored for every other station, including `standard_bat` beta units. See Detection Info for the shortlist format.
        Default value when not set: false

    .PARAMETER SpeciesId
        List only detections for the given species.

        Valid range: 1 - 9223372036854775807

    .PARAMETER To
        The timestamp in ISO8601 format to filter detections to (inclusive).
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Id
        Detection ID

        Valid range: 1 - 9223372036854775807

    .PARAMETER AllResults
        Returns all items from the endpoint by following the pagination

        When using this parameter there is no need to use the cursor or page parameters
        Unless the limit parameter is set, the largest page size is used

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections

        Returns the result of the /stations/{token}/detections endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections -Limit 10

        Returns the result of the /stations/{token}/detections endpoint limited to 10 items

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections -AllResults

        Returns every item from the /stations/{token}/detections endpoint by following the pagination

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections -Id 12297900660

        Returns the result of the /stations/{token}/detections/{id} endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationDetections -Id 12297900660 -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : GET /stations/{token}/detections
        Endpoint : GET /stations/{token}/detections/{id}

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Detections/Get-BirdWeatherRESTStationDetections.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    [Alias('Get-BWRStationDetections', 'Get-BirdWeatherRESTStationDetectionsById', 'Get-BWRStationDetectionsById')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateSet('bat_search_open', 'bat_search_clutter', 'bat_chase', 'bat_feeding_buzz', 'bat_approach', 'bat_pass', 'bat_social')]
        [string[]]$Behavior,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateSet('avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect')]
        [string[]]$Classification,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$Cursor,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$From,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, 100)]
        [int64]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$Locale,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateSet('live', 'recorded', 'birdnetpi')]
        [string]$Mode,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$Query,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [bool]$Shortlist,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$SpeciesId,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$To,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateNotNullOrEmpty()]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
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

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/stations/{token}/detections/$([System.Uri]::EscapeDataString($Id))"
                $UriParameters = @{}
                $ResultProperty = 'detection'
                $Pagination = $null
            }
            default {
                $ResourceUri = '/stations/{token}/detections'
                $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Behavior', 'Classification', 'Cursor', 'From', 'Limit', 'Locale', 'Mode', 'Query', 'Shortlist', 'SpeciesId', 'To'
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('Limit')) { $UriParameters['limit'] = 100 }
                $ResultProperty = 'detections'
                $Pagination = 'Cursor'
            }
        }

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
