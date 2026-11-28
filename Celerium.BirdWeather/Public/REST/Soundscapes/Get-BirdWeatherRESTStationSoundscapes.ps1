function Get-BirdWeatherRESTStationSoundscapes {
<#
    .SYNOPSIS
        List Soundscapes / Soundscape Info

    .DESCRIPTION
        Parameter set [ List ] - The Get-BirdWeatherRESTStationSoundscapes cmdlet invokes the GET method of the /stations/{token}/soundscapes endpoint (List Soundscapes)

        Lists all soundscapes associated with this station in timestamp descending order.

        Parameters should be provided as query parameters. Pagination is cursor-based using limit/offset params.

        Parameter set [ ById ] - The Get-BirdWeatherRESTStationSoundscapes cmdlet invokes the GET method of the /stations/{token}/soundscapes/{id} endpoint (Soundscape Info)

        Retrieves information for the soundscape with the given ID.

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Cursor
        The ID of the last soundscape to begin pagination from.

        Valid range: 1 - 9223372036854775807

    .PARAMETER Detections
        Optionally include soundscape detections in JSON response (default: false).
        Default value when not set: false

    .PARAMETER From
        The timestamp in ISO8601 format to filter soundscapes from (inclusive).
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Limit
        The maximum number of soundscapes to return (max 100, default: 100).
        Default value when not set: 100

        Valid range: 1 - 100

    .PARAMETER SpeciesId
        List only soundscapes with detections for the given species.

        Valid range: 1 - 9223372036854775807

    .PARAMETER To
        The timestamp in ISO8601 format to filter soundscapes to (inclusive).
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Id
        Soundscape ID.

        Valid range: 1 - 9223372036854775807

    .PARAMETER AllResults
        Returns all items from the endpoint by following the pagination

        When using this parameter there is no need to use the cursor or page parameters
        Unless the limit parameter is set, the largest page size is used

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes

        Returns the result of the /stations/{token}/soundscapes endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes -Limit 10

        Returns the result of the /stations/{token}/soundscapes endpoint limited to 10 items

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes -AllResults

        Returns every item from the /stations/{token}/soundscapes endpoint by following the pagination

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes -Id 12297900660

        Returns the result of the /stations/{token}/soundscapes/{id} endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationSoundscapes -Id 12297900660 -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : GET /stations/{token}/soundscapes
        Endpoint : GET /stations/{token}/soundscapes/{id}

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Soundscapes/Get-BirdWeatherRESTStationSoundscapes.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    [Alias('Get-BWRStationSoundscapes', 'Get-BirdWeatherRESTStationSoundscapesById', 'Get-BWRStationSoundscapesById')]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$Cursor,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [bool]$Detections,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [datetime]$From,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, 100)]
        [int64]$Limit,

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
                $ResourceUri = "/stations/{token}/soundscapes/$([System.Uri]::EscapeDataString($Id))"
                $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Detections'
                $ResultProperty = 'soundscape'
                $Pagination = $null
            }
            default {
                $ResourceUri = '/stations/{token}/soundscapes'
                $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Cursor', 'Detections', 'From', 'Limit', 'SpeciesId', 'To'
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('Limit')) { $UriParameters['limit'] = 100 }
                $ResultProperty = 'soundscapes'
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
