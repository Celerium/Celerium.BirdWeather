function Get-BirdWeatherAPIKey {
<#
    .SYNOPSIS
        Gets the BirdWeather station token or API key

    .DESCRIPTION
        The Get-BirdWeatherAPIKey cmdlet gets the BirdWeather credentials from
        the global variables

        By default the GraphQL API key is returned. Use -StationToken to return the
        station token (REST API) instead

        The value is returned as a SecureString unless -AsPlainText is used

    .PARAMETER StationToken
        Returns the station token (or administrator API token) of the REST API instead of the GraphQL API key

    .PARAMETER AsPlainText
        Decrypt and return the value in plain text

    .PARAMETER Type
        Returns the type of the station token (Station or Admin) instead of the token

    .EXAMPLE
        Get-BirdWeatherAPIKey

        Gets the GraphQL API key and returns it as a SecureString

    .EXAMPLE
        Get-BirdWeatherAPIKey -StationToken -AsPlainText

        Gets the station token and returns it as plain text

    .EXAMPLE
        Get-BirdWeatherAPIKey -StationToken -Type

        Returns Station or Admin depending on the type of station token that is set

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Get-BirdWeatherAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-BWAPIKey')]
    Param (
        [Parameter(Mandatory = $false)]
        [switch]$StationToken,

        [Parameter(Mandatory = $false)]
        [switch]$AsPlainText,

        [Parameter(Mandatory = $false)]
        [switch]$Type
    )

    begin {}

    process {

        try {

            $Secret     = if ($StationToken) { $BirdWeatherModuleStationToken } else { $BirdWeatherModuleApiSecretKey }
            $SetCommand = if ($StationToken) { 'Add-BirdWeatherAPIKey -StationToken' } else { 'Add-BirdWeatherAPIKey -ApiKey' }
            $Label      = if ($StationToken) { 'station token' } else { 'API key' }

            if ($Secret) {

                if ($Type) { return $(if ($StationToken -and $BirdWeatherModuleStationTokenType) { $BirdWeatherModuleStationTokenType } else { 'Station' }) }

                if ($AsPlainText) {
                    $BSTR = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secret)
                    [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($BSTR)
                }
                else { $Secret }

            }
            else { Write-Warning "The BirdWeather $Label is not set. Run $SetCommand to set the $Label" }

        }
        catch {
            Write-Error $_
        }
        finally {
            if ($BSTR) { [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR) }
        }

    }

    end {}

}
