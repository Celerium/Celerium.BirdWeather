function Test-BirdWeatherAPIKey {
<#
    .SYNOPSIS
        Test the BirdWeather connection & credentials

    .DESCRIPTION
        The Test-BirdWeatherAPIKey cmdlet tests the base URI & the station token or API key that
        are defined by the Add-BirdWeatherBaseURI & Add-BirdWeatherAPIKey cmdlets

        Helpful when needing to validate general functionality or when using
        RMM deployment tools

        The REST API is tested when a station token is defined (or -Token is used), otherwise the
        GraphQL API is tested. Use -Api to choose the API

            REST    - makes a single GET request to the /stations/{token}/stats endpoint which only
                      returns the detection & species counts of the station
            GraphQL - makes a single request that only asks for the type name of the root query. The
                      API key is optional because the public data can be read without one

    .PARAMETER BaseURI
        Define the base URI (the host) for the BirdWeather API connection
        using BirdWeather's URI or a custom URI. A REST or GraphQL url is converted to the host

        By default the value used is the one defined by the
        Add-BirdWeatherBaseURI function

    .PARAMETER Token
        Define the station token to test with the REST API

        By default the station token defined by Add-BirdWeatherAPIKey is used
        When an administrator API token is in use, this must be the station ID

    .PARAMETER Api
        Define the API to test

        By default REST is tested when a station token is available, otherwise GraphQL

        Allowed values:
            'REST', 'GraphQL'

    .EXAMPLE
        Test-BirdWeatherAPIKey

        Tests the base URI & credentials that are defined by the
        Add-BirdWeatherBaseURI & Add-BirdWeatherAPIKey cmdlets

    .EXAMPLE
        Test-BirdWeatherAPIKey -BaseURI https://myapi.gateway.celerium.org

        Tests the defined base URI & the credentials that were defined by
        the Add-BirdWeatherAPIKey cmdlet

        The full test uri in this example is:
            https://myapi.gateway.celerium.org/api/v1/stations/{token}/stats

    .EXAMPLE
        Test-BirdWeatherAPIKey -Token 21934

        Tests the REST API with the station ID 21934

    .EXAMPLE
        Test-BirdWeatherAPIKey -Api GraphQL

        Tests the GraphQL API
        The full test uri is:
            https://app.birdweather.com/graphql

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Test-BirdWeatherAPIKey.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Test')]
    [Alias('Test-BWAPIKey')]
    Param (
        [parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = $BirdWeatherModuleBaseUri,

        [parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Token,

        [parameter(Mandatory = $false)]
        [ValidateSet('REST', 'GraphQL')]
        [string]$Api
    )

    begin {}

    process {

        if ([bool]$BaseURI -eq $false) {
            Write-Error "The BaseURI is not set. Please run the Add-BirdWeatherBaseURI cmdlet before running this function"
            return
        }

        $BaseURI = ConvertTo-BirdWeatherBaseUri -BaseURI $BaseURI

        $StationKey     = Get-BirdWeatherAPIKey -StationToken -AsPlainText -WarningAction SilentlyContinue
        $StationType    = Get-BirdWeatherAPIKey -StationToken -Type -WarningAction SilentlyContinue
        $ApiKey         = Get-BirdWeatherAPIKey -AsPlainText -WarningAction SilentlyContinue

        if (-not $Api) {
            $Api = if ($Token -or $StationKey) { 'REST' } else { 'GraphQL' }
        }

        # The values that are masked in the error message. A foreach loop is used because Windows PowerShell drops the
        # values of an array that has empty (AutomationNull) elements when it is piped
        $Secrets = @(foreach ($Item in @($StationKey, $ApiKey, $Token)) { if ($Item) { $Item } })

        try {

            $Headers = @{ 'Accept' = 'application/json' }

            switch ($Api) {

                'REST' {

                    if (-not $Token) {
                        if ($StationKey -and $StationType -eq 'Station') { $Token = $StationKey }
                        else {
                            Write-Error "A station token is required, use the -Token parameter or run the Add-BirdWeatherAPIKey cmdlet before running this function"
                            return
                        }
                    }

                    $ResourceUri    = '/stations/{token}/stats'
                    $TargetUri      = $BaseURI + '/api/v1' + $ResourceUri.Replace('{token}', [System.Uri]::EscapeDataString($Token))
                    $ShownUri       = $BaseURI + '/api/v1' + $ResourceUri

                    if ($StationKey -and $StationType -eq 'Admin') { $Headers['Authorization'] = "Bearer $StationKey" }

                    $Parameters = @{
                        'Method'            = 'GET'
                        'Uri'               = $TargetUri
                        'Headers'           = $Headers
                        'UserAgent'         = $BirdWeatherModuleUserAgent
                        'UseBasicParsing'   = $true
                    }

                }

                'GraphQL' {

                    $TargetUri      = $BaseURI + '/graphql'
                    $ShownUri       = $TargetUri

                    if ($ApiKey) { $Headers['Authorization'] = "Bearer $ApiKey" }

                    $Parameters = @{
                        'Method'            = 'POST'
                        'Uri'               = $TargetUri
                        'Headers'           = $Headers
                        'Body'              = [System.Text.Encoding]::UTF8.GetBytes('{"query":"query { __typename }"}')
                        'ContentType'       = 'application/json; charset=utf-8'
                        'UserAgent'         = $BirdWeatherModuleUserAgent
                        'UseBasicParsing'   = $true
                    }

                }

            }

            Write-Verbose "Testing the $Api connection against [ $ShownUri ]"

            $RestOutput = Invoke-WebRequest @Parameters -ErrorAction Stop

        }
        catch {

            # Windows PowerShell exposes StatusDescription, PowerShell Core exposes ReasonPhrase
            $Description = if ($PSEdition -eq 'Desktop') { $_.Exception.Response.StatusDescription } else { $_.Exception.Response.ReasonPhrase }

            $Message = $_.Exception.Message
            foreach ($Secret in $Secrets) { $Message = $Message -replace [regex]::Escape($Secret), '*******' }

            # The method is written out for each API so that the requests of the function can be verified
            if ($Api -eq 'GraphQL') {
                [PSCustomObject]@{
                    Method              = 'POST'
                    StatusCode          = [int]$_.Exception.Response.StatusCode
                    StatusDescription   = $Description
                    Message             = $Message
                    URI                 = $ShownUri
                }
            }
            else {
                [PSCustomObject]@{
                    Method              = 'GET'
                    StatusCode          = [int]$_.Exception.Response.StatusCode
                    StatusDescription   = $Description
                    Message             = $Message
                    URI                 = $ShownUri
                }
            }

        }
        finally {
            $Headers = $null
        }

        if ($RestOutput) {

            if ($Api -eq 'GraphQL') {

                $Body = [System.Text.Encoding]::UTF8.GetString($RestOutput.RawContentStream.ToArray())
                $ApiErrors = try { ($Body | ConvertFrom-Json).errors } catch { $null }

                if ($ApiErrors) {
                    [PSCustomObject]@{
                        Method              = 'POST'
                        StatusCode          = [int]$RestOutput.StatusCode
                        StatusDescription   = $RestOutput.StatusDescription
                        Message             = ($ApiErrors | ForEach-Object { $_.message }) -join '; '
                        URI                 = $ShownUri
                    }
                    return
                }

            }

            [PSCustomObject]@{
                StatusCode          = [int]$RestOutput.StatusCode
                StatusDescription   = $RestOutput.StatusDescription
                URI                 = $ShownUri
            }

        }

    }

    end {}

}
