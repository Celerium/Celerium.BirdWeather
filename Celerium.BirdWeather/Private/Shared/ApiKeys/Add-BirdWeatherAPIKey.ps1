function Add-BirdWeatherAPIKey {
<#
    .SYNOPSIS
        Sets your station token & API key used to authenticate API calls

    .DESCRIPTION
        The Add-BirdWeatherAPIKey cmdlet sets the credentials that are used to authenticate
        API calls made to BirdWeather. The values are stored in memory as a SecureString

        There are two credentials, one or both can be set:
            Station token - the token of your station, used by the REST API. It is the default -Token of
                            every station function (Get-BirdWeatherRESTStationStats ...)
            API key       - the optional Bearer API key of the GraphQL API. The public data of the
                            GraphQL API can be read without one

        A station token can also be an administrator API token (use -IsAdminToken) that is obtained from
        the BirdWeather admin. It is sent in the Authorization header of REST requests & grants full access
        to every station. When it is used, the -Token parameter of the station functions must be set to the
        station ID. Treat an administrator API token like a password

        When no value is defined the cmdlet prompts for the station token

    .PARAMETER StationToken
        Plain text station token (or administrator API token) of the REST API

        Values from the pipeline are used as the station token

    .PARAMETER StationTokenSecureString
        Input a SecureString object containing the station token

    .PARAMETER IsAdminToken
        Defines that the station token is an administrator API token instead of a station token

    .PARAMETER ApiKey
        Plain text Bearer API key of the GraphQL API

    .PARAMETER ApiKeySecureString
        Input a SecureString object containing the GraphQL API key

    .EXAMPLE
        Add-BirdWeatherAPIKey

        Prompts to enter in the station token which will be stored as a SecureString

    .EXAMPLE
        Add-BirdWeatherAPIKey -StationToken '12345'

        Converts the string to a SecureString and stores it as the station token of the REST API

    .EXAMPLE
        '12345' | Add-BirdWeatherAPIKey

        The station token is passed in from the pipeline

    .EXAMPLE
        Add-BirdWeatherAPIKey -ApiKey 'abcde'

        Stores the Bearer API key of the GraphQL API

    .EXAMPLE
        Add-BirdWeatherAPIKey -StationToken '12345' -ApiKey 'abcde'

        Stores both the station token (REST) & the API key (GraphQL)

    .EXAMPLE
        Add-BirdWeatherAPIKey -StationTokenSecureString (Read-Host -AsSecureString) -IsAdminToken

        Stores an existing SecureString object as an administrator API token

    .NOTES
        In Celerium.BirdWeatherREST the -ApiKey parameter was the station token & in
        Celerium.BirdWeatherGraphQL it was the GraphQL API key. In this module -StationToken is the
        station token & -ApiKey is the GraphQL API key

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Add-BirdWeatherAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Set-BirdWeatherAPIKey', 'Add-BWAPIKey', 'Set-BWAPIKey')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [AllowEmptyString()]
        [string]$StationToken,

        [Parameter(Mandatory = $false)]
        [securestring]$StationTokenSecureString,

        [Parameter(Mandatory = $false)]
        [switch]$IsAdminToken,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$ApiKey,

        [Parameter(Mandatory = $false)]
        [securestring]$ApiKeySecureString
    )

    begin {}

    process {

        if ($StationToken -and $StationTokenSecureString) { throw "Use either -StationToken or -StationTokenSecureString, not both" }
        if ($ApiKey -and $ApiKeySecureString) { throw "Use either -ApiKey or -ApiKeySecureString, not both" }

        $StationSecret  = $null
        $ApiSecret      = $null

        if ($StationTokenSecureString)  { $StationSecret = $StationTokenSecureString }
        elseif ($StationToken)          { $StationSecret = ConvertTo-SecureString $StationToken -AsPlainText -Force }

        if ($ApiKeySecureString)        { $ApiSecret = $ApiKeySecureString }
        elseif ($ApiKey)                { $ApiSecret = ConvertTo-SecureString $ApiKey -AsPlainText -Force }

        # Without any value the station token is requested
        if (-not $StationSecret -and -not $ApiSecret) {
            $StationSecret = Read-Host -Prompt 'Please enter your station token' -AsSecureString
        }

        if ($IsAdminToken -and -not $StationSecret) { throw "-IsAdminToken requires a station token (-StationToken or -StationTokenSecureString)" }

        if ($StationSecret) {
            $KeyType = if ($IsAdminToken) { 'Admin' } else { 'Station' }
            Set-Variable -Name 'BirdWeatherModuleStationToken'      -Value $StationSecret   -Option ReadOnly -Scope Global -Force
            Set-Variable -Name 'BirdWeatherModuleStationTokenType'  -Value $KeyType         -Option ReadOnly -Scope Global -Force
        }

        if ($ApiSecret) {
            Set-Variable -Name 'BirdWeatherModuleApiSecretKey' -Value $ApiSecret -Option ReadOnly -Scope Global -Force
        }

    }

    end {}

}
