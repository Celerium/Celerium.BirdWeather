function Remove-BirdWeatherModuleSettings {
<#
    .SYNOPSIS
        Removes the stored BirdWeather configuration folder

    .DESCRIPTION
        The Remove-BirdWeatherModuleSettings cmdlet removes the BirdWeather folder and its files
        This cmdlet also has the option to remove sensitive BirdWeather variables as well

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER BirdWeatherConfigPath
        Define the location of the BirdWeather configuration folder

        By default the configuration folder is located at:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER AndVariables
        Define if sensitive BirdWeather variables should be removed as well

        By default the variables are not removed

    .EXAMPLE
        Remove-BirdWeatherModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does

        The default location of the BirdWeather configuration folder is:
            $env:USERPROFILE\Celerium.BirdWeather

    .EXAMPLE
        Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does
        If sensitive BirdWeather variables exist then they are removed as well

        The location of the BirdWeather configuration folder in this example is:
            C:\Celerium.BirdWeather

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    [Alias('Remove-BWModuleSettings')]
    Param (
        [Parameter()]
        [string]$BirdWeatherConfigPath = $(Join-Path -Path $Home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.BirdWeather"}else{".Celerium.BirdWeather"}) ),

        [Parameter()]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path -Path $BirdWeatherConfigPath) {

            if ($PSCmdlet.ShouldProcess($BirdWeatherConfigPath, 'Remove the Celerium.BirdWeather configuration folder')) {

                try {
                    Remove-Item -Path $BirdWeatherConfigPath -Recurse -Force -ErrorAction Stop
                }
                catch {
                    Write-Error "The Celerium.BirdWeather configuration folder could not be removed from [ $BirdWeatherConfigPath ]: $($_.Exception.Message)"
                    return
                }

                if ($AndVariables) {
                    Remove-BirdWeatherAPIKey
                    Remove-BirdWeatherBaseURI
                }

                if (-not (Test-Path -Path $BirdWeatherConfigPath)) {
                    Write-Output "The Celerium.BirdWeather configuration folder has been removed successfully from [ $BirdWeatherConfigPath ]"
                }
                else {
                    Write-Error "The Celerium.BirdWeather configuration folder could not be removed from [ $BirdWeatherConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $BirdWeatherConfigPath ]"
        }

    }

    end {}

}
