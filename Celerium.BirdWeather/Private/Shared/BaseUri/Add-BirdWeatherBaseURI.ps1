function Add-BirdWeatherBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the BirdWeather API connections

    .DESCRIPTION
        The Add-BirdWeatherBaseURI cmdlet sets the base URI which is used to construct the
        full URI for all REST & GraphQL API calls

        The base URI is the host. The REST URI (/api/v1) & the GraphQL URI (/graphql) are
        created from it, a REST or GraphQL url is accepted & is converted to the host

        By default the BirdWeather production API is used:
            https://app.birdweather.com

    .PARAMETER BaseURI
        Sets the base URI for the BirdWeather API connections

        The base URI must be an absolute https url, a trailing slash, /api/v1, & /graphql are removed

        Default value: https://app.birdweather.com

    .EXAMPLE
        Add-BirdWeatherBaseURI

        The base URI will use https://app.birdweather.com

    .EXAMPLE
        Add-BirdWeatherBaseURI -BaseURI 'https://myapi.gateway.celerium.org/'

        The base URI will use https://myapi.gateway.celerium.org

    .EXAMPLE
        'https://app.birdweather.com/api/v1' | Add-BirdWeatherBaseURI

        The base URI is passed in from the pipeline & is converted to https://app.birdweather.com

    .NOTES
        The Add-BirdWeatherRESTBaseURI & Add-BirdWeatherGraphQLBaseURI cmdlets of the
        Celerium.BirdWeatherREST & Celerium.BirdWeatherGraphQL modules are aliases of this cmdlet

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Add-BirdWeatherBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'CustomUri')]
    [Alias('Set-BirdWeatherBaseURI', 'Add-BWBaseURI', 'Set-BWBaseURI', 'Add-BirdWeatherRESTBaseURI', 'Add-BirdWeatherGraphQLBaseURI', 'Add-BWRBaseURI', 'Add-BWGBaseURI')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = 'https://app.birdweather.com'
    )

    begin {}

    process {

        $NormalizedUri = ConvertTo-BirdWeatherBaseUri -BaseURI $BaseURI

        Write-Verbose "Using URI: [ $NormalizedUri ]"

        Set-Variable -Name 'BirdWeatherModuleBaseUri' -Value $NormalizedUri -Option ReadOnly -Scope Global -Force

    }

    end {}

}
