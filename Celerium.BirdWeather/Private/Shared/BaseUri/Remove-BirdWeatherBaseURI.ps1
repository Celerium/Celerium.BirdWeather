function Remove-BirdWeatherBaseURI {
<#
    .SYNOPSIS
        Removes the BirdWeather base URI global variable

    .DESCRIPTION
        The Remove-BirdWeatherBaseURI cmdlet removes the BirdWeather base URI from
        the global variable

    .EXAMPLE
        Remove-BirdWeatherBaseURI

        Removes the BirdWeather base URI value from the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-BWBaseURI')]
    Param ()

    begin {}

    process {

        switch ([bool]$BirdWeatherModuleBaseUri) {
            $true   {
                if ($PSCmdlet.ShouldProcess('BirdWeatherModuleBaseUri')) {
                    Remove-Variable -Name "BirdWeatherModuleBaseUri" -Scope Global -Force
                }
            }
            $false  { Write-Warning "The BirdWeather base URI variable is not set. Nothing to remove" }
        }

    }

    end {}

}
