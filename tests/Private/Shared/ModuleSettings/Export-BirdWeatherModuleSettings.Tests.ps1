<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Export-BirdWeatherModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Export, Import, Get, & Remove BirdWeatherModuleSettings functions

.DESCRIPTION
    Pester tests for the module settings functions

    The SecureString encryption cmdlets are mocked so that the tests behave the same on
    Windows, Linux, & macOS. A real DPAPI round trip is only tested on Windows

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.BirdWeather',

    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory=$true)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget
)

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $ExportPath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "Celerium.BirdWeather_Test_$([guid]::NewGuid().ToString('N'))"
}

AfterAll {
    if (Test-Path -Path $ExportPath) { Remove-Item -Path $ExportPath -Recurse -Force }
    Remove-TestModule -ModuleName $ModuleName
}

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $IsWindowsPlatform = ($PSEdition -eq 'Desktop' -or $IsWindows)
}

Describe "Testing the module settings functions with [ $PesterTestName ]" -Tag @('moduleSettings') {

    BeforeEach {
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
        Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
        if (Test-Path -Path $ExportPath) { Remove-Item -Path $ExportPath -Recurse -Force }

        Mock ConvertFrom-SecureString -ModuleName $ModuleName { 'ENCRYPTEDVALUE' }
        Mock ConvertTo-SecureString -ModuleName $ModuleName { Microsoft.PowerShell.Security\ConvertTo-SecureString @PesterBoundParameters }
        Mock ConvertTo-SecureString -ModuleName $ModuleName -ParameterFilter { -not $AsPlainText } {
            Microsoft.PowerShell.Security\ConvertTo-SecureString -String 'restored-token' -AsPlainText -Force
        }
    }

    Context "[ Export-BirdWeatherModuleSettings ] testing function" {

        It "Throws when the required settings are not set" {
            { Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue } | Should -Throw '*not set*'
            Test-Path -Path $ExportPath | Should -BeFalse
        }

        It "Should export successfully" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue
            Join-Path -Path $ExportPath -ChildPath 'config.psd1' | Should -Exist
        }

        It "Configuration directory should be hidden on Windows" -Skip:(-not $IsWindowsPlatform) {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue
            (Get-Item -Path $ExportPath -Force).Attributes | Should -BeLike '*Hidden*'
        }

        It "Configuration file should contain required values & no plain text token" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken 'plain-text-token'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue

            $ConfigFile = Import-PowerShellDataFile -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1')
            $ConfigFile.BirdWeatherModuleBaseUri                | Should -Be 'https://example.birdweather.com'
            $ConfigFile.BirdWeatherModuleStationToken           | Should -Be 'ENCRYPTEDVALUE'
            $ConfigFile.BirdWeatherModuleStationTokenType             | Should -Be 'Station'
            $ConfigFile.BirdWeatherModuleJSONConversionDepth    | Should -Not -BeNullOrEmpty

            Get-Content -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1') -Raw | Should -Not -Match 'plain-text-token'
        }

        It "Stores the type of an administrator token" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken 'admin-token' -IsAdminToken
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue

            (Import-PowerShellDataFile -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1')).BirdWeatherModuleStationTokenType | Should -Be 'Admin'
        }

        It "Uses a custom configuration file name" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -BirdWeatherConfigFile 'MyConfig.psd1' -WarningAction SilentlyContinue
            Join-Path -Path $ExportPath -ChildPath 'MyConfig.psd1' | Should -Exist
        }

    }

    Context "[ Get-BirdWeatherModuleSettings ] testing function" {

        It "Returns nothing when there is no configuration file" {
            Get-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath | Should -BeNullOrEmpty
        }

        It "Returns the stored configuration" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue

            (Get-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath).BirdWeatherModuleBaseUri | Should -Be 'https://example.birdweather.com'
        }

    }

    Context "[ Import-BirdWeatherModuleSettings ] testing function" {

        It "Sets the user agent, JSON depth, & default base uri when there is no configuration file" {
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath
            $BirdWeatherModuleUserAgent | Should -Match '^Celerium.BirdWeather/'
            $BirdWeatherModuleJSONConversionDepth | Should -Be 100
            Get-BirdWeatherBaseURI | Should -Be 'https://app.birdweather.com'
        }

        It "Imports the stored configuration" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345' -IsAdminToken
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue

            Remove-BirdWeatherAPIKey
            Remove-BirdWeatherBaseURI
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath

            Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'restored-token'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
        }

        It "Warns instead of failing when the configuration file is corrupt" {
            New-Item -Path $ExportPath -ItemType Directory -Force > $null
            Set-Content -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1') -Value 'this is not a data file'
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningVariable ImportWarning -WarningAction SilentlyContinue
            $ImportWarning | Should -Not -BeNullOrEmpty
        }

        It "Uses the station token & base uri environment variables" {
            $SavedBase  = $env:BIRDWEATHER_BASE_URI
            $SavedKey   = $env:BIRDWEATHER_STATION_TOKEN
            $SavedAdmin = $env:BIRDWEATHER_ADMIN_TOKEN
            try {
                $env:BIRDWEATHER_BASE_URI       = 'https://env.birdweather.com/api/v1/'
                $env:BIRDWEATHER_STATION_TOKEN        = 'env-token'
                $env:BIRDWEATHER_ADMIN_TOKEN    = $null
                Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath

                Get-BirdWeatherBaseURI | Should -Be 'https://env.birdweather.com'
                Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'env-token'
                Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Station'
            }
            finally {
                $env:BIRDWEATHER_BASE_URI       = $SavedBase
                $env:BIRDWEATHER_STATION_TOKEN        = $SavedKey
                $env:BIRDWEATHER_ADMIN_TOKEN    = $SavedAdmin
            }
        }

        It "Uses the administrator token environment variable before the station token" {
            $SavedKey   = $env:BIRDWEATHER_STATION_TOKEN
            $SavedAdmin = $env:BIRDWEATHER_ADMIN_TOKEN
            try {
                $env:BIRDWEATHER_STATION_TOKEN        = 'env-token'
                $env:BIRDWEATHER_ADMIN_TOKEN    = 'env-admin-token'
                Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath

                Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'env-admin-token'
                Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
            }
            finally {
                $env:BIRDWEATHER_STATION_TOKEN        = $SavedKey
                $env:BIRDWEATHER_ADMIN_TOKEN    = $SavedAdmin
            }
        }

        It "Warns when the base uri environment variable is not valid & uses the default base uri" {
            $SavedBase = $env:BIRDWEATHER_BASE_URI
            try {
                $env:BIRDWEATHER_BASE_URI = 'http://insecure.example.org'
                Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningVariable EnvWarning -WarningAction SilentlyContinue
                $EnvWarning | Should -Not -BeNullOrEmpty
                Get-BirdWeatherBaseURI | Should -Be 'https://app.birdweather.com'
            }
            finally { $env:BIRDWEATHER_BASE_URI = $SavedBase }
        }

    }

    Context "[ Remove-BirdWeatherModuleSettings ] testing function" {

        It "Warns when the configuration folder does not exist" {
            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningVariable RemoveWarning -WarningAction SilentlyContinue
            $RemoveWarning | Should -Not -BeNullOrEmpty
        }

        It "Honors -WhatIf" {
            New-Item -Path $ExportPath -ItemType Directory -Force > $null
            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WhatIf
            Test-Path -Path $ExportPath | Should -BeTrue
        }

        It "Does not remove the folder or call the variable removal functions with -WhatIf & -AndVariables" {
            $WhatIfPath = Join-Path -Path $TestDrive -ChildPath 'WhatIfSettings'
            New-Item -Path $WhatIfPath -ItemType Directory -Force > $null
            Mock Remove-BirdWeatherAPIKey -ModuleName $ModuleName { }
            Mock Remove-BirdWeatherBaseURI -ModuleName $ModuleName { }

            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $WhatIfPath -AndVariables -WhatIf *> $null

            $WhatIfPath | Should -Exist
            Should -Invoke Remove-BirdWeatherAPIKey -ModuleName $ModuleName -Times 0 -Exactly
            Should -Invoke Remove-BirdWeatherBaseURI -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Removes the folder & calls the variable removal functions with -AndVariables" {
            $RemovePath = Join-Path -Path $TestDrive -ChildPath 'RemoveSettings'
            New-Item -Path $RemovePath -ItemType Directory -Force > $null
            Mock Remove-BirdWeatherAPIKey -ModuleName $ModuleName { }
            Mock Remove-BirdWeatherBaseURI -ModuleName $ModuleName { }

            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $RemovePath -AndVariables | Out-Null

            $RemovePath | Should -Not -Exist
            Should -Invoke Remove-BirdWeatherAPIKey -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Remove-BirdWeatherBaseURI -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Removes the configuration folder" {
            New-Item -Path $ExportPath -ItemType Directory -Force > $null
            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath | Out-Null
            Test-Path -Path $ExportPath | Should -BeFalse
        }

        It "Removes the module variables with -AndVariables" {
            Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
            Add-BirdWeatherAPIKey -StationToken '12345'
            New-Item -Path $ExportPath -ItemType Directory -Force > $null

            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -AndVariables | Out-Null

            Get-BirdWeatherBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            Get-BirdWeatherAPIKey -StationToken -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

}

Describe "Testing the module settings round trip using the Windows Data Protection API with [ $PesterTestName ]" -Tag @('moduleSettings') -Skip:(-not $IsWindowsPlatform) {

    BeforeEach {
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
        Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
        if (Test-Path -Path $ExportPath) { Remove-Item -Path $ExportPath -Recurse -Force }
    }

    It "Encrypts & restores the API token without mocks" {
        Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com'
        Add-BirdWeatherAPIKey -StationToken 'dpapi-token'

        Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath -WarningAction SilentlyContinue
        Get-Content -Path (Join-Path -Path $ExportPath -ChildPath 'config.psd1') -Raw | Should -Not -Match 'dpapi-token'

        Remove-BirdWeatherAPIKey
        Remove-BirdWeatherBaseURI
        Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ExportPath

        Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'dpapi-token'
        Get-BirdWeatherBaseURI | Should -Be 'https://example.birdweather.com'
    }

}

Describe "Testing the shared settings, API key, & environment variables with [ $PesterTestName ]" -Tag @('moduleSettings') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

        $EnvironmentNames = @(
            'BIRDWEATHER_BASE_URI', 'BIRDWEATHER_STATION_TOKEN', 'BIRDWEATHER_ADMIN_TOKEN', 'BIRDWEATHER_API_KEY'
            'BIRDWEATHERREST_BASE_URI', 'BIRDWEATHERREST_API_KEY', 'BIRDWEATHERREST_ADMIN_TOKEN'
            'BIRDWEATHERGRAPHQL_BASE_URI', 'BIRDWEATHERGRAPHQL_API_KEY'
        )
        $SavedEnvironment = @{}
        foreach ($Name in $EnvironmentNames) { $SavedEnvironment[$Name] = [Environment]::GetEnvironmentVariable($Name) }
    }

    AfterAll {
        foreach ($Name in $EnvironmentNames) { [Environment]::SetEnvironmentVariable($Name, $SavedEnvironment[$Name]) }
    }

    BeforeEach {
        foreach ($Name in $EnvironmentNames) { [Environment]::SetEnvironmentVariable($Name, $null) }

        Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue

        $ConfigPath = Join-Path -Path $TestDrive -ChildPath 'BirdWeatherConfig'
        $ConfigFile = 'config.psd1'
        $Missing    = Join-Path -Path $TestDrive -ChildPath 'Missing'
    }

    Context "[ Export-BirdWeatherModuleSettings ] station token & API key" {

        It "Exports the station token, the API key, the base URI, & the JSON depth" {
            Add-BirdWeatherBaseURI -BaseURI 'https://myapi.gateway.celerium.org'
            Add-BirdWeatherAPIKey -StationToken 'station-secret' -ApiKey 'graphql-secret'

            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath $ConfigFile)
            $Config.BirdWeatherModuleBaseUri                | Should -Be 'https://myapi.gateway.celerium.org'
            $Config.BirdWeatherModuleStationToken           | Should -Not -BeNullOrEmpty
            $Config.BirdWeatherModuleStationTokenType       | Should -Be 'Station'
            $Config.BirdWeatherModuleApiSecretKey           | Should -Not -BeNullOrEmpty
            $Config.BirdWeatherModuleJSONConversionDepth    | Should -Not -BeNullOrEmpty
        }

        It "Does not store the secrets as plain text on Windows" -Skip:($PSEdition -ne 'Desktop' -and -not $IsWindows) {
            Add-BirdWeatherBaseURI
            Add-BirdWeatherAPIKey -StationToken 'station-secret' -ApiKey 'graphql-secret'

            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            $Text = Get-Content -Path (Join-Path -Path $ConfigPath -ChildPath $ConfigFile) -Raw
            $Text | Should -Not -BeLike '*station-secret*'
            $Text | Should -Not -BeLike '*graphql-secret*'
        }

        It "Exports the configuration without any secret" {
            Add-BirdWeatherBaseURI

            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath $ConfigFile)
            $Config.BirdWeatherModuleStationToken   | Should -BeNullOrEmpty
            $Config.BirdWeatherModuleApiSecretKey   | Should -BeNullOrEmpty
        }

        It "Exports only the API key of the GraphQL API" {
            Add-BirdWeatherBaseURI
            Add-BirdWeatherAPIKey -ApiKey 'abc123'

            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            $Config = Import-PowerShellDataFile -Path (Join-Path -Path $ConfigPath -ChildPath $ConfigFile)
            $Config.BirdWeatherModuleStationToken   | Should -BeNullOrEmpty
            $Config.BirdWeatherModuleApiSecretKey   | Should -Not -BeNullOrEmpty
        }

        It "Does not stop the session" {
            Add-BirdWeatherBaseURI

            { Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue } | Should -Not -Throw
            { Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue } | Should -Not -Throw
        }

    }

    Context "[ Import-BirdWeatherModuleSettings ] station token & API key" {

        It "Imports both secrets of the exported configuration" {
            Add-BirdWeatherBaseURI -BaseURI 'https://myapi.gateway.celerium.org'
            Add-BirdWeatherAPIKey -StationToken 'station-secret' -ApiKey 'graphql-secret' -IsAdminToken
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            Remove-BirdWeatherBaseURI
            Remove-BirdWeatherAPIKey

            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile

            Get-BirdWeatherBaseURI | Should -Be 'https://myapi.gateway.celerium.org'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station-secret'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql-secret'
        }

        It "Imports a configuration that only has an API key" {
            Add-BirdWeatherBaseURI
            Add-BirdWeatherAPIKey -ApiKey 'graphql-secret'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            Remove-BirdWeatherAPIKey
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql-secret'
            Get-BirdWeatherAPIKey -StationToken -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Uses the public BirdWeather uri when nothing is configured" {
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherBaseURI | Should -Be 'https://app.birdweather.com'
            Get-BirdWeatherBaseURI -Api REST | Should -Be 'https://app.birdweather.com/api/v1'
            Get-BirdWeatherBaseURI -Api GraphQL | Should -Be 'https://app.birdweather.com/graphql'
        }

        It "Uses the default config folder & file names of this module" {
            $Command = Get-Command -Name Import-BirdWeatherModuleSettings
            $Param   = $Command.ScriptBlock.Ast.Body.ParamBlock.Parameters | Where-Object { $_.Name.VariablePath.UserPath -eq 'BirdWeatherConfigPath' }
            $Param.DefaultValue.Extent.Text | Should -BeLike '*"Celerium.BirdWeather"*'
            $Param.DefaultValue.Extent.Text | Should -Not -BeLike '*BirdWeatherREST*'
            $Param.DefaultValue.Extent.Text | Should -Not -BeLike '*BirdWeatherGraphQL*'
        }

    }

    Context "[ Import-BirdWeatherModuleSettings ] environment variables" {

        It "Uses the new environment variables <Variable>" -ForEach @(
            @{ Variable = 'BIRDWEATHER_BASE_URI' }
        ) {
            [Environment]::SetEnvironmentVariable($Variable, 'https://env.celerium.org')
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherBaseURI | Should -Be 'https://env.celerium.org'
        }

        It "Uses the station token variable" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_STATION_TOKEN', 'station-env')
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station-env'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Station'
            Get-BirdWeatherAPIKey -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Uses the administrator token variable before the station token variable" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_STATION_TOKEN', 'station-env')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_ADMIN_TOKEN', 'admin-env')
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'admin-env'
            Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin'
        }

        It "Uses BIRDWEATHER_API_KEY as the API key of the GraphQL API" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_API_KEY', 'graphql-env')
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql-env'
            Get-BirdWeatherAPIKey -StationToken -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It "Uses both secrets from the environment variables" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_STATION_TOKEN', 'station-env')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_API_KEY', 'graphql-env')
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'station-env'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'graphql-env'
        }

        It "Uses the environment variables before the configuration file" {
            Add-BirdWeatherBaseURI -BaseURI 'https://myapi.gateway.celerium.org'
            Add-BirdWeatherAPIKey -StationToken 'file-station' -ApiKey 'file-graphql'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            [Environment]::SetEnvironmentVariable('BIRDWEATHER_BASE_URI', 'https://env.celerium.org')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_STATION_TOKEN', 'env-station')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_API_KEY', 'env-graphql')

            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile

            Get-BirdWeatherBaseURI | Should -Be 'https://env.celerium.org'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'env-station'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'env-graphql'
        }

        It "Converts a REST or GraphQL url in the base URI variable to the host" -ForEach @(
            @{ Url = 'https://env.celerium.org/api/v1/' }
            @{ Url = 'https://env.celerium.org/graphql' }
        ) {
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_BASE_URI', $Url)
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherBaseURI | Should -Be 'https://env.celerium.org'
        }

        It "Still reads the old environment variable <Old> as <New>" -ForEach @(
            @{ Old = 'BIRDWEATHERREST_BASE_URI';        New = 'base';       Value = 'https://old-rest.celerium.org/api/v1';     Expected = 'https://old-rest.celerium.org' }
            @{ Old = 'BIRDWEATHERGRAPHQL_BASE_URI';     New = 'base';       Value = 'https://old-graphql.celerium.org';         Expected = 'https://old-graphql.celerium.org' }
            @{ Old = 'BIRDWEATHERREST_API_KEY';         New = 'station';    Value = 'old-station';                              Expected = 'old-station' }
            @{ Old = 'BIRDWEATHERREST_ADMIN_TOKEN';     New = 'admin';      Value = 'old-admin';                                Expected = 'old-admin' }
            @{ Old = 'BIRDWEATHERGRAPHQL_API_KEY';      New = 'graphql';    Value = 'old-graphql-key';                          Expected = 'old-graphql-key' }
        ) {
            [Environment]::SetEnvironmentVariable($Old, $Value)
            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            switch ($New) {
                'base'      { Get-BirdWeatherBaseURI | Should -Be $Expected }
                'station'   { Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be $Expected; Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Station' }
                'admin'     { Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be $Expected; Get-BirdWeatherAPIKey -StationToken -Type | Should -Be 'Admin' }
                'graphql'   { Get-BirdWeatherAPIKey -AsPlainText | Should -Be $Expected }
            }
        }

        It "Prefers the new environment variables over the old names" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHERREST_BASE_URI', 'https://old-rest.celerium.org')
            [Environment]::SetEnvironmentVariable('BIRDWEATHERGRAPHQL_BASE_URI', 'https://old-graphql.celerium.org')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_BASE_URI', 'https://new.celerium.org')
            [Environment]::SetEnvironmentVariable('BIRDWEATHERREST_API_KEY', 'old-station')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_STATION_TOKEN', 'new-station')
            [Environment]::SetEnvironmentVariable('BIRDWEATHERGRAPHQL_API_KEY', 'old-graphql-key')
            [Environment]::SetEnvironmentVariable('BIRDWEATHER_API_KEY', 'new-graphql-key')

            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherBaseURI | Should -Be 'https://new.celerium.org'
            Get-BirdWeatherAPIKey -StationToken -AsPlainText | Should -Be 'new-station'
            Get-BirdWeatherAPIKey -AsPlainText | Should -Be 'new-graphql-key'
        }

        It "Prefers the old REST base URI variable over the old GraphQL one" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHERREST_BASE_URI', 'https://old-rest.celerium.org')
            [Environment]::SetEnvironmentVariable('BIRDWEATHERGRAPHQL_BASE_URI', 'https://old-graphql.celerium.org')

            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing

            Get-BirdWeatherBaseURI | Should -Be 'https://old-rest.celerium.org'
        }

        It "Warns when an environment variable is not a valid base URI & uses the public uri" {
            [Environment]::SetEnvironmentVariable('BIRDWEATHERGRAPHQL_BASE_URI', 'http://not-https.celerium.org')

            Import-BirdWeatherModuleSettings -BirdWeatherConfigPath $Missing -WarningVariable Warnings -WarningAction SilentlyContinue

            "$Warnings" | Should -BeLike '*BIRDWEATHERGRAPHQL_BASE_URI*not valid*'
            Get-BirdWeatherBaseURI | Should -Be 'https://app.birdweather.com'
        }

    }

    Context "[ Remove-BirdWeatherModuleSettings ] station token & API key" {

        It "Also removes both secrets with -AndVariables" {
            Add-BirdWeatherBaseURI
            Add-BirdWeatherAPIKey -StationToken 'station-secret' -ApiKey 'graphql-secret'
            Export-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -BirdWeatherConfigFile $ConfigFile -WarningAction SilentlyContinue

            Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath $ConfigPath -AndVariables > $null

            $ConfigPath | Should -Not -Exist
            Get-Variable -Name 'BirdWeatherModuleBaseUri' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleStationToken' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
            Get-Variable -Name 'BirdWeatherModuleApiSecretKey' -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

    }

}
