function ConvertTo-BirdWeatherBaseUri {
<#
    .SYNOPSIS
        Converts a BirdWeather url to the base URI that the module uses

    .DESCRIPTION
        The ConvertTo-BirdWeatherBaseUri cmdlet validates a BirdWeather url & returns the
        base URI (the host) that is shared by the REST & the GraphQL API

        The url must be an absolute https url. A trailing /api/v1 (REST) or /graphql (GraphQL)
        path is removed, a query string, a fragment, & trailing slashes are removed as well

        This is an internal function that is used by the base URI & settings functions

    .PARAMETER BaseURI
        The BirdWeather host, the REST url (https://app.birdweather.com/api/v1), or the
        GraphQL url (https://app.birdweather.com/graphql)

    .EXAMPLE
        ConvertTo-BirdWeatherBaseUri -BaseURI 'https://app.birdweather.com/api/v1/'

        Returns https://app.birdweather.com

    .EXAMPLE
        ConvertTo-BirdWeatherBaseUri -BaseURI 'https://app.birdweather.com/graphql'

        Returns https://app.birdweather.com

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherBaseUri.html
#>

    [CmdletBinding()]
    [Alias('ConvertTo-BWBaseUri')]
    [OutputType([string])]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI
    )

    begin {}

    process {

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseURI.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseURI ] is not valid, it must be an absolute https url such as https://app.birdweather.com"
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Path).TrimEnd('/')
        $NormalizedUri = $NormalizedUri -replace '(?i)/(api/v1|graphql)$', ''

        return $NormalizedUri.TrimEnd('/')

    }

    end {}

}
