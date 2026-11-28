function New-BirdWeatherRESTStationDetections {
<#
    .SYNOPSIS
        Post Detection

    .DESCRIPTION
        The New-BirdWeatherRESTStationDetections cmdlet invokes the POST method of the /stations/{token}/detections endpoint (Post Detection)

        Registers a detection that has previously been analyzed by BirdNET or a compatible soundscape analyzer.

        This is a write function. It changes data in BirdWeather. Use -WhatIf to see the request without sending it

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Timestamp
        The timestamp of the start of the detection, in ISO8601 format.
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER CommonName
        The species' common name.

    .PARAMETER ScientificName
        The species' scientific name.

    .PARAMETER Lat
        Latitude for the detection (will use the station's latitude if not specified).

    .PARAMETER Lon
        Longitude for the detection (will use the station's longitude if not specified).

    .PARAMETER Confidence
        Confidence as detected by BirdNET.

    .PARAMETER SoundscapeId
        ID of a previously uploaded soundscape.

        Valid range: 1 - 9223372036854775807

    .PARAMETER SoundscapeStartTime
        Start time (in seconds) of the detection within the soundscape audio file.

    .PARAMETER SoundscapeEndTime
        End time (in seconds) of the detection within the soundscape audio file.

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        New-BirdWeatherRESTStationDetections -Timestamp '2026-11-14T08:00:00Z' -CommonName 'Black-capped Chickadee' -ScientificName 'Poecile atricapillus' -WhatIf

        Shows the POST request to the /stations/{token}/detections endpoint without sending it

    .EXAMPLE
        New-BirdWeatherRESTStationDetections -Timestamp '2026-11-14T08:00:00Z' -CommonName 'Black-capped Chickadee' -ScientificName 'Poecile atricapillus' -Token 21934 -WhatIf

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : POST /stations/{token}/detections

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Detections/New-BirdWeatherRESTStationDetections.html
#>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [Alias('New-BWRStationDetections')]
    param (
        [Parameter(Mandatory = $false)]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $true)]
        [datetime]$Timestamp,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$CommonName,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ScientificName,

        [Parameter(Mandatory = $false)]
        [double]$Lat,

        [Parameter(Mandatory = $false)]
        [double]$Lon,

        [Parameter(Mandatory = $false)]
        [double]$Confidence,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$SoundscapeId,

        [Parameter(Mandatory = $false)]
        [double]$SoundscapeStartTime,

        [Parameter(Mandatory = $false)]
        [double]$SoundscapeEndTime,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $HasData = $false
        $RequestData = $null

        $ResourceUri = '/stations/{token}/detections'
        $UriParameters = @{}
        $HasData = $true
        $RequestData = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Timestamp', 'CommonName', 'ScientificName', 'Lat', 'Lon', 'Confidence', 'SoundscapeId', 'SoundscapeStartTime', 'SoundscapeEndTime'
        $ResultProperty = 'detection'

        $InvokeParams = @{
            Method          = 'POST'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            Raw             = $Raw
            Token           = $Token
        }
        if ($HasData) { $InvokeParams.Data = $RequestData }

        $DebugParams = $InvokeParams.Clone()
        if ($DebugParams.Token) { $DebugParams.Token = '*******' }
        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        if ($PSCmdlet.ShouldProcess($ResourceUri, "$FunctionName (POST)")) {
            return Invoke-BirdWeatherRequest -Api REST @InvokeParams
        }

    }

    end {}

}
