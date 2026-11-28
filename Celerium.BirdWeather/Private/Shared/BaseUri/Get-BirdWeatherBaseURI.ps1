function Get-BirdWeatherBaseURI {
<#
    .SYNOPSIS
        Shows the BirdWeather base URI

    .DESCRIPTION
        The Get-BirdWeatherBaseURI cmdlet shows the BirdWeather base URI from
        the global variable

        By default the base URI (the host) is returned. The Api parameter returns the
        full URI of the REST or the GraphQL API

    .PARAMETER Api
        Returns the full URI of an API instead of the base URI

        Allowed values:
            'REST' (base URI + /api/v1), 'GraphQL' (base URI + /graphql)

    .EXAMPLE
        Get-BirdWeatherBaseURI

        Shows the BirdWeather base URI value defined in the global variable

    .EXAMPLE
        Get-BirdWeatherBaseURI -Api GraphQL

        Shows the full URI of the GraphQL API, such as https://app.birdweather.com/graphql

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Get-BirdWeatherBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-BWBaseURI')]
    Param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('REST', 'GraphQL')]
        [string]$Api
    )

    begin {}

    process {

        if ([bool]$BirdWeatherModuleBaseUri) {

            switch ($Api) {
                'REST'      { $BirdWeatherModuleBaseUri + '/api/v1' }
                'GraphQL'   { $BirdWeatherModuleBaseUri + '/graphql' }
                default     { $BirdWeatherModuleBaseUri }
            }

        }
        else { Write-Warning "The BirdWeather base URI is not set. Run Add-BirdWeatherBaseURI to set the base URI." }

    }

    end {}

}
