function Get-BirdWeatherModuleSettings {
<#
    .SYNOPSIS
        Gets the saved BirdWeather configuration settings

    .DESCRIPTION
        The Get-BirdWeatherModuleSettings cmdlet gets the saved BirdWeather configuration settings
        from the local system

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER BirdWeatherConfigPath
        Define the location to store the BirdWeather configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER BirdWeatherConfigFile
        Define the name of the BirdWeather configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the BirdWeather configuration file

    .EXAMPLE
        Get-BirdWeatherModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-BirdWeatherModuleSettings

        The default location of the BirdWeather configuration file is:
            $env:USERPROFILE\Celerium.BirdWeather\config.psd1

    .EXAMPLE
        Get-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -BirdWeatherConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the BirdWeather configuration file in this example is:
            C:\Celerium.BirdWeather\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Get-BirdWeatherModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-BWModuleSettings')]
    Param (
        [Parameter()]
        [string]$BirdWeatherConfigPath = $(Join-Path -Path $Home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.BirdWeather"}else{".Celerium.BirdWeather"}) ),

        [Parameter()]
        [string]$BirdWeatherConfigFile = 'config.psd1',

        [Parameter()]
        [switch]$OpenConfigFile
    )

    begin {
        $BirdWeatherConfig = Join-Path -Path $BirdWeatherConfigPath -ChildPath $BirdWeatherConfigFile
    }

    process {

        if (Test-Path -Path $BirdWeatherConfig) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $BirdWeatherConfig
            }
            else {
                Import-LocalizedData -BaseDirectory $BirdWeatherConfigPath -FileName $BirdWeatherConfigFile
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $BirdWeatherConfig ]"
        }

    }

    end {}

}
