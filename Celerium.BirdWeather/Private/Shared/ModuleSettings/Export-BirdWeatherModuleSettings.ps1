function Export-BirdWeatherModuleSettings {
<#
    .SYNOPSIS
        Exports the BirdWeather BaseURI, station token, API key, & JSON configuration information to file

    .DESCRIPTION
        The Export-BirdWeatherModuleSettings cmdlet exports the BirdWeather BaseURI, API, & JSON configuration information to file

        Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your station token & API key in a format
        that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
        This means that you cannot copy your configuration file to another computer or user account and expect it to work

        On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the BIRDWEATHER_BASE_URI,
        BIRDWEATHER_STATION_TOKEN, & BIRDWEATHER_API_KEY environment variables or a secret store instead

    .PARAMETER BirdWeatherConfigPath
        Define the location to store the BirdWeather configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER BirdWeatherConfigFile
        Define the name of the BirdWeather configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-BirdWeatherModuleSettings

        Validates that the BaseURI and JSON depth are set then exports their values
        to the current user's BirdWeather configuration file located at:
            $env:USERPROFILE\Celerium.BirdWeather\config.psd1

    .EXAMPLE
        Export-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -BirdWeatherConfigFile MyConfig.psd1

        Validates that the BaseURI and JSON depth are set then exports their values
        to the current user's BirdWeather configuration file located at:
            C:\Celerium.BirdWeather\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Export-BirdWeatherModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Export-BWModuleSettings')]
    Param (
        [Parameter()]
        [string]$BirdWeatherConfigPath = $(Join-Path -Path $Home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.BirdWeather"}else{".Celerium.BirdWeather"}) ),

        [Parameter()]
        [string]$BirdWeatherConfigFile = 'config.psd1'
    )

    begin {}

    process {

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            Write-Verbose "Secrets are stored using the Windows Data Protection API (DPAPI)"
        }
        else {
            Write-Warning "DPAPI provides user context encryption in Windows but NOT in other operating systems like Linux or UNIX. It is recommended to use the BIRDWEATHER_BASE_URI, BIRDWEATHER_STATION_TOKEN, & BIRDWEATHER_API_KEY environment variables or a more secure & cross-platform storage method"
        }

        $BirdWeatherConfig = Join-Path -Path $BirdWeatherConfigPath -ChildPath $BirdWeatherConfigFile

        # The station token & the API key are optional, the other variables are always set when the module is imported
        $GlobalModuleVariables = @('BirdWeatherModuleBaseUri', 'BirdWeatherModuleJSONConversionDepth')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export BirdWeather Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $StationSecureString    = if ($BirdWeatherModuleStationToken) { $BirdWeatherModuleStationToken | ConvertFrom-SecureString } else { '' }
        $StationTokenType       = if ($BirdWeatherModuleStationTokenType) { $BirdWeatherModuleStationTokenType } else { 'Station' }
        $ApiSecureString        = if ($BirdWeatherModuleApiSecretKey) { $BirdWeatherModuleApiSecretKey | ConvertFrom-SecureString } else { '' }

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $BirdWeatherConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $BirdWeatherConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    BirdWeatherModuleBaseUri             = '$($BirdWeatherModuleBaseUri -replace "'","''")'
    BirdWeatherModuleStationToken        = '$StationSecureString'
    BirdWeatherModuleStationTokenType    = '$StationTokenType'
    BirdWeatherModuleApiSecretKey        = '$ApiSecureString'
    BirdWeatherModuleJSONConversionDepth = '$BirdWeatherModuleJSONConversionDepth'
}
"@ | Out-File -FilePath $BirdWeatherConfig -Force -Encoding utf8

    }

    end {}

}
