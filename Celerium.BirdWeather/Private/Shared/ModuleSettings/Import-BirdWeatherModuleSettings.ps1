function Import-BirdWeatherModuleSettings {
<#
    .SYNOPSIS
        Imports the BirdWeather BaseURI, station token, API key, & JSON configuration information to the current session

    .DESCRIPTION
        The Import-BirdWeatherModuleSettings cmdlet imports the BirdWeather BaseURI, station token, API key, & JSON
        configuration information stored in the BirdWeather configuration file to the users current session

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.BirdWeather

        Environment variables are also supported and take precedence over the values stored in the configuration file:

            BIRDWEATHER_BASE_URI        - the BirdWeather host (a REST or GraphQL url is converted to the host)
            BIRDWEATHER_STATION_TOKEN   - the station token of the REST API
            BIRDWEATHER_ADMIN_TOKEN     - an administrator API token of the REST API, used instead of the station token
            BIRDWEATHER_API_KEY         - the Bearer API key of the GraphQL API

        The environment variables of the Celerium.BirdWeatherREST & Celerium.BirdWeatherGraphQL modules are read
        when the new variable is not defined:

            BIRDWEATHERREST_BASE_URI & BIRDWEATHERGRAPHQL_BASE_URI
            BIRDWEATHERREST_API_KEY (station token)
            BIRDWEATHERREST_ADMIN_TOKEN
            BIRDWEATHERGRAPHQL_API_KEY

        When no base URI is configured the BirdWeather production API is used:
            https://app.birdweather.com

    .PARAMETER BirdWeatherConfigPath
        Define the location to store the BirdWeather configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.BirdWeather

    .PARAMETER BirdWeatherConfigFile
        Define the name of the BirdWeather configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-BirdWeatherModuleSettings

        Validates that the configuration file created with the Export-BirdWeatherModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the BirdWeather configuration file is:
            $env:USERPROFILE\Celerium.BirdWeather\config.psd1

    .EXAMPLE
        Import-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -BirdWeatherConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-BirdWeatherModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the BirdWeather configuration file in this example is:
            C:\Celerium.BirdWeather\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Import-BirdWeatherModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Import-BWModuleSettings')]
    Param (
        [Parameter()]
        [string]$BirdWeatherConfigPath = $(Join-Path -Path $Home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.BirdWeather"}else{".Celerium.BirdWeather"}) ),

        [Parameter()]
        [string]$BirdWeatherConfigFile = 'config.psd1'
    )

    begin {

        $BirdWeatherConfig = Join-Path -Path $BirdWeatherConfigPath -ChildPath $BirdWeatherConfigFile

        $ModuleVersion = if ($MyInvocation.MyCommand.Module.Version) { $MyInvocation.MyCommand.Module.Version.ToString() } else { '1.0.0' }

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.BirdWeather/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.BirdWeather/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.BirdWeather/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name "BirdWeatherModuleUserAgent"            -Value $UserAgent -Scope Global -Force
        Set-Variable -Name "BirdWeatherModuleJSONConversionDepth"  -Value 100 -Scope Global -Force

        if (Test-Path -Path $BirdWeatherConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $BirdWeatherConfig -ErrorAction Stop

                if ($TempConfig.BirdWeatherModuleBaseUri) {
                    Add-BirdWeatherBaseURI -BaseURI $TempConfig.BirdWeatherModuleBaseUri
                }

                if ($TempConfig.BirdWeatherModuleJSONConversionDepth) {
                    Set-Variable -Name "BirdWeatherModuleJSONConversionDepth" -Value ([int]$TempConfig.BirdWeatherModuleJSONConversionDepth) -Scope Global -Force
                }

                if ($TempConfig.BirdWeatherModuleStationToken) {
                    $StationSecret  = ConvertTo-SecureString $TempConfig.BirdWeatherModuleStationToken
                    $StationType    = if ($TempConfig.BirdWeatherModuleStationTokenType -eq 'Admin') { 'Admin' } else { 'Station' }
                    Set-Variable -Name "BirdWeatherModuleStationToken"      -Value $StationSecret   -Option ReadOnly -Scope Global -Force
                    Set-Variable -Name "BirdWeatherModuleStationTokenType"  -Value $StationType     -Option ReadOnly -Scope Global -Force
                }

                if ($TempConfig.BirdWeatherModuleApiSecretKey) {
                    $ApiSecret = ConvertTo-SecureString $TempConfig.BirdWeatherModuleApiSecretKey
                    Set-Variable -Name "BirdWeatherModuleApiSecretKey" -Value $ApiSecret -Option ReadOnly -Scope Global -Force
                }

                Write-Verbose "Celerium.BirdWeather Module configuration loaded successfully from [ $BirdWeatherConfig ]"
            }
            catch {
                Write-Warning "The Celerium.BirdWeather Module configuration at [ $BirdWeatherConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name "TempConfig" -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $BirdWeatherConfig ] run Add-BirdWeatherAPIKey & Add-BirdWeatherBaseURI to get started"
        }

        # Environment variables take precedence & are the recommended method for CI\CD, Linux, & macOS
        # The names of the Celerium.BirdWeatherREST & Celerium.BirdWeatherGraphQL modules are still read when the new names are not defined
        function Get-EnvironmentVariableName {
            param ([string[]]$Name)
            foreach ($Item in $Name) { if ([Environment]::GetEnvironmentVariable($Item)) { return $Item } }
        }

        $EnvBaseUriName     = Get-EnvironmentVariableName -Name 'BIRDWEATHER_BASE_URI', 'BIRDWEATHERREST_BASE_URI', 'BIRDWEATHERGRAPHQL_BASE_URI'
        $EnvAdminName       = Get-EnvironmentVariableName -Name 'BIRDWEATHER_ADMIN_TOKEN', 'BIRDWEATHERREST_ADMIN_TOKEN'
        $EnvStationName     = Get-EnvironmentVariableName -Name 'BIRDWEATHER_STATION_TOKEN', 'BIRDWEATHERREST_API_KEY'
        $EnvApiKeyName      = Get-EnvironmentVariableName -Name 'BIRDWEATHER_API_KEY', 'BIRDWEATHERGRAPHQL_API_KEY'

        if ($EnvBaseUriName) {
            try { Add-BirdWeatherBaseURI -BaseURI ([Environment]::GetEnvironmentVariable($EnvBaseUriName)) }
            catch { Write-Warning "The $EnvBaseUriName environment variable is not valid - $($_.Exception.Message)" }
        }

        # The public BirdWeather API is used when nothing else is configured
        if (-not (Get-Variable -Name 'BirdWeatherModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue)) {
            Add-BirdWeatherBaseURI
        }

        if ($EnvAdminName) { Add-BirdWeatherAPIKey -StationToken ([Environment]::GetEnvironmentVariable($EnvAdminName)) -IsAdminToken }
        elseif ($EnvStationName) { Add-BirdWeatherAPIKey -StationToken ([Environment]::GetEnvironmentVariable($EnvStationName)) }

        if ($EnvApiKeyName) { Add-BirdWeatherAPIKey -ApiKey ([Environment]::GetEnvironmentVariable($EnvApiKeyName)) }

    }

    end {}

}
