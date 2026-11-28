function Get-BirdWeatherRESTStationStats {
<#
    .SYNOPSIS
        Fetch Stats

    .DESCRIPTION
        The Get-BirdWeatherRESTStationStats cmdlet invokes the GET method of the /stations/{token}/stats endpoint (Fetch Stats)

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Classification
        Limit results to species with the given classification, or a comma-separated list of classifications (e.g. `bat,mammal`) [avian / amphibian / reptile / mammal / bat / insect].

        Allowed values:
        'avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect'

    .PARAMETER Mode
        Limit results to detections with the given soundscape mode [live / recorded / birdnetpi].

        Allowed values:
        'live', 'recorded', 'birdnetpi'

    .PARAMETER Period
        The time period to filter detections [day / week / month / all] (default: day).
        Default value when not set: day

        Allowed values:
        'day', 'week', 'month', 'all'

    .PARAMETER Since
        Timestamp to filter detections from, in ISO8601 format. Overrides period if passed.
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTStationStats

        Returns the result of the /stations/{token}/stats endpoint

    .EXAMPLE
        Get-BirdWeatherRESTStationStats -Token 21934

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : GET /stations/{token}/stats

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Stations/Get-BirdWeatherRESTStationStats.html
#>

    [CmdletBinding()]
    [Alias('Get-BWRStationStats')]
    param (
        [Parameter(Mandatory = $false)]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $false)]
        [ValidateSet('avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect')]
        [string[]]$Classification,

        [Parameter(Mandatory = $false)]
        [ValidateSet('live', 'recorded', 'birdnetpi')]
        [string]$Mode,

        [Parameter(Mandatory = $false)]
        [ValidateSet('day', 'week', 'month', 'all')]
        [string]$Period,

        [Parameter(Mandatory = $false)]
        [datetime]$Since,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = '/stations/{token}/stats'
        $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Classification', 'Mode', 'Period', 'Since'
        $ResultProperty = $null

        $InvokeParams = @{
            Method          = 'GET'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            Raw             = $Raw
            Token           = $Token
        }

        $DebugParams = $InvokeParams.Clone()
        if ($DebugParams.Token) { $DebugParams.Token = '*******' }
        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-BirdWeatherRequest -Api REST @InvokeParams

    }

    end {}

}
