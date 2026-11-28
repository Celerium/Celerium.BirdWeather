function New-BirdWeatherRESTStationConfig {
<#
    .SYNOPSIS
        Update Station Config

    .DESCRIPTION
        The New-BirdWeatherRESTStationConfig cmdlet invokes the POST method of the /stations/{token}/config endpoint (Update Station Config)

        Updates the configuration for the given station.

        This is a write function. It changes data in BirdWeather. Use -WhatIf to see the request without sending it

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Name
        The new name for the station.

    .PARAMETER LocationPrivacy
        Toggle location privacy.

    .PARAMETER MinConfidence
        Set minimum confidence for a valid detection (0.35 ... 1.0).

        Valid range: 0.35 - 1

    .PARAMETER MinProbability
        Set minimum probability for a valid detection (0.0 ... 1.0).

        Valid range: 0 - 1

    .PARAMETER MinScore
        Set minimum score for a valid detection (0.0 ... 10.0).

        Valid range: 0 - 10

    .PARAMETER MinHumanConfidence
        Set minimum confidence for flagging human detections (0.01 ... 0.25) [default: 0.04]. A lower value is more sensitive and will result in more soundscapes being auto-purged.
        Default value when not set: 0.04

        Valid range: 0.01 - 0.25

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        New-BirdWeatherRESTStationConfig -WhatIf

        Shows the POST request to the /stations/{token}/config endpoint without sending it

    .EXAMPLE
        New-BirdWeatherRESTStationConfig -Token 21934 -WhatIf

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : POST /stations/{token}/config

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Stations/New-BirdWeatherRESTStationConfig.html
#>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [Alias('New-BWRStationConfig')]
    param (
        [Parameter(Mandatory = $false)]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $false)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [bool]$LocationPrivacy,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0.35, 1)]
        [double]$MinConfidence,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 1)]
        [double]$MinProbability,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, 10)]
        [double]$MinScore,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0.01, 0.25)]
        [double]$MinHumanConfidence,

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

        $ResourceUri = '/stations/{token}/config'
        $UriParameters = @{}
        $HasData = $true
        $RequestData = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Name', 'LocationPrivacy', 'MinConfidence', 'MinProbability', 'MinScore', 'MinHumanConfidence'
        $ResultProperty = 'station'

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
