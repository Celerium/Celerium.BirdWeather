function New-BirdWeatherRESTStationSoundscapes {
<#
    .SYNOPSIS
        Upload Soundscape

    .DESCRIPTION
        The New-BirdWeatherRESTStationSoundscapes cmdlet invokes the POST method of the /stations/{token}/soundscapes endpoint (Upload Soundscape)

        Uploads an audio file which can then be associated with a posted detection.

        The audio file should be submitted as the POST body with the `timestamp` specified as a query parameter in the URL in ISO8601 format.

        This is a write function. It changes data in BirdWeather. Use -WhatIf to see the request without sending it

    .PARAMETER Token
        Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used

        The PUC-21934 style name of a station is not accepted by the API

        By default the station token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER Path
        Defines the path of the file that is sent as the request body

    .PARAMETER Timestamp
        The timestamp of the start of the soundscape, in ISO8601 format
        Accepts a date, it is sent to the API in UTC (ISO 8601)

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        New-BirdWeatherRESTStationSoundscapes -Path '.\soundscape.flac' -Timestamp '2026-11-14T08:00:00Z' -WhatIf

        Shows the POST request to the /stations/{token}/soundscapes endpoint without sending it

    .EXAMPLE
        New-BirdWeatherRESTStationSoundscapes -Path '.\soundscape.flac' -Timestamp '2026-11-14T08:00:00Z' -Token 21934 -WhatIf

        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey

    .NOTES
        Endpoint : POST /stations/{token}/soundscapes

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Soundscapes/New-BirdWeatherRESTStationSoundscapes.html
#>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [Alias('New-BWRStationSoundscapes')]
    param (
        [Parameter(Mandatory = $false)]
        [Alias('StationToken', 'StationId')]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [Parameter(Mandatory = $true)]
        [Alias('FilePath')]
        [ValidateNotNullOrEmpty()]
        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [datetime]$Timestamp,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $RequestFile = $null

        $ResourceUri = '/stations/{token}/soundscapes'
        $UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Timestamp'
        $RequestFile = (Resolve-Path -LiteralPath $Path).ProviderPath
        $ResultProperty = 'soundscape'

        $InvokeParams = @{
            Method          = 'POST'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            Raw             = $Raw
            Token           = $Token
        }
        if ($RequestFile) { $InvokeParams.InFile = $RequestFile }

        $DebugParams = $InvokeParams.Clone()
        if ($DebugParams.Token) { $DebugParams.Token = '*******' }
        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        if ($PSCmdlet.ShouldProcess($ResourceUri, "$FunctionName (POST)")) {
            return Invoke-BirdWeatherRequest -Api REST @InvokeParams
        }

    }

    end {}

}
