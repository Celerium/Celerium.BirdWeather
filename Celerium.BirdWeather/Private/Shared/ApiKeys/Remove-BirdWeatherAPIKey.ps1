function Remove-BirdWeatherAPIKey {
<#
    .SYNOPSIS
        Removes the station token & API key from the global variables

    .DESCRIPTION
        The Remove-BirdWeatherAPIKey cmdlet removes the station token (REST) & the
        API key (GraphQL) from the global variables

        Use -StationToken or -ApiKey to only remove one of them

    .PARAMETER StationToken
        Only removes the station token (and its type)

    .PARAMETER ApiKey
        Only removes the GraphQL API key

    .EXAMPLE
        Remove-BirdWeatherAPIKey

        Removes the station token & the API key from the global variables

    .EXAMPLE
        Remove-BirdWeatherAPIKey -ApiKey

        Only removes the GraphQL API key

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-BWAPIKey')]
    Param (
        [Parameter(Mandatory = $false)]
        [switch]$StationToken,

        [Parameter(Mandatory = $false)]
        [switch]$ApiKey
    )

    begin {}

    process {

        $RemoveStation  = $StationToken -or -not $ApiKey
        $RemoveApi      = $ApiKey -or -not $StationToken
        $Removed        = $false

        if ($RemoveStation -and [bool]$BirdWeatherModuleStationToken) {
            if ($PSCmdlet.ShouldProcess('BirdWeatherModuleStationToken')) {
                Remove-Variable -Name 'BirdWeatherModuleStationToken' -Scope Global -Force
                Remove-Variable -Name 'BirdWeatherModuleStationTokenType' -Scope Global -Force -ErrorAction SilentlyContinue
            }
            $Removed = $true
        }

        if ($RemoveApi -and [bool]$BirdWeatherModuleApiSecretKey) {
            if ($PSCmdlet.ShouldProcess('BirdWeatherModuleApiSecretKey')) {
                Remove-Variable -Name 'BirdWeatherModuleApiSecretKey' -Scope Global -Force
            }
            $Removed = $true
        }

        if (-not $Removed) { Write-Warning "The BirdWeather station token or API key is not set. Nothing to remove" }

    }

    end {}

}
