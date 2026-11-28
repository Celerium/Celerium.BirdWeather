function Invoke-BirdWeatherRESTRequest {
<#
    .SYNOPSIS
        Makes an API request to BirdWeather

    .DESCRIPTION
        The Invoke-BirdWeatherRESTRequest cmdlet invokes an API request to the BirdWeather REST API

        This is an internal function that is used by all public functions

        GET requests are read-only. Any other request is a write request and is never retried

        Station endpoints use the station token (or the station ID when an administrator token is used)
        as part of the resource path. Use the {token} placeholder in the ResourceURI and the Token
        parameter so that the token is never written to the verbose output, error messages, or the
        debug variable

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

    .PARAMETER ResourceURI
        Defines the resource uri (url) path to use when creating the API call

        The path is appended to the base URI defined by Add-BirdWeatherBaseURI
        The {token} placeholder is replaced with the Token parameter

    .PARAMETER UriFilter
        Hashtable of query string parameters to append to the resource uri

        Arrays are sent as comma separated lists, dates are converted to UTC,
        and booleans are sent as lowercase true\false values

    .PARAMETER MultiValueParameter
        Defines the names of the UriFilter keys that must be sent as repeated
        key\value pairs instead of a comma separated list

    .PARAMETER Headers
        Hashtable of additional request headers

        The Authorization header cannot be overwritten

    .PARAMETER Data
        Optional object to send as the JSON request body

        A string is sent as is and must already be JSON, any other object is converted to JSON
        Dates are converted to UTC ISO 8601 strings

    .PARAMETER InFile
        Optional path of a file to send as the binary request body

        Used with the ContentType parameter, such as when uploading a soundscape

    .PARAMETER ContentType
        Defines the content type of the InFile request body

        Default value: application/octet-stream

    .PARAMETER Token
        Defines the station token (or station ID with an administrator token) that replaces
        the {token} placeholder of the ResourceURI

        By default the API token defined by Add-BirdWeatherAPIKey is used

    .PARAMETER AllResults
        Returns all items from an endpoint by following the pagination

        Ignored for write requests

    .PARAMETER Pagination
        Defines how an endpoint is paged when using AllResults

            Cursor - the cursor parameter is set to the ID of the last item that was returned
            Page   - the page parameter is increased by one

        Allowed values:
        'Cursor', 'Page'

    .PARAMETER ResultProperty
        Defines the name of the property of the API response that contains the results,
        such as detections or species

        When not defined every property except success is returned

    .PARAMETER Raw
        Returns the full API response object instead of only the results

    .EXAMPLE
        Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -ResultProperty 'species'

        Returns the species with the ID 120

    .EXAMPLE
        Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/detections' -UriFilter @{ limit = 100 } -ResultProperty 'detections' -Pagination Cursor -AllResults

        Returns every detection of the station that is defined by the stored API token by following the pagination

    .EXAMPLE
        Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/stations/{token}/config' -Token 'abc123' -Data @{ name = 'My station' }

        Sends a write request with a JSON body

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Invoke-BirdWeatherRESTRequest.html
#>

    [CmdletBinding()]
    [Alias('Invoke-BWRRequest')]
    param (
        [Parameter()]
        [ValidateSet('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceURI,

        [Parameter()]
        [hashtable]$UriFilter,

        [Parameter()]
        [string[]]$MultiValueParameter,

        [Parameter()]
        [hashtable]$Headers,

        [Parameter()]
        $Data,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$InFile,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$ContentType = 'application/octet-stream',

        [Parameter()]
        [string]$Token,

        [Parameter()]
        [switch]$AllResults,

        [Parameter()]
        [ValidateSet('Cursor', 'Page')]
        [string]$Pagination,

        [Parameter()]
        [string]$ResultProperty,

        [Parameter()]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

        $IsWrite        = $Method -ne 'GET'
        $PageResults    = $AllResults -and $Pagination -and -not $IsWrite

        $BaseUri = Get-BirdWeatherBaseURI -Api REST -WarningAction SilentlyContinue
        if (-not $BaseUri) {
            throw "No base uri found, please run Add-BirdWeatherBaseURI to continue"
        }

        $ApiKey     = Get-BirdWeatherAPIKey -StationToken -AsPlainText -WarningAction SilentlyContinue
        $ApiKeyType = if ($BirdWeatherModuleStationTokenType) { $BirdWeatherModuleStationTokenType } else { 'Station' }

        $ResourceURI = '/' + $ResourceURI.TrimStart('/')

        # The station token is part of the path, an administrator token is sent in a header instead
        if ($ResourceURI.Contains('{token}')) {

            if (-not $Token) {
                if ($ApiKey -and $ApiKeyType -eq 'Station') { $Token = $ApiKey }
                elseif ($ApiKey) { throw "An administrator API token is in use, the -Token parameter must be set to the station ID - [ $ResourceURI ]" }
                else { throw "No station token found, use the -Token parameter or run Add-BirdWeatherAPIKey to continue - [ $ResourceURI ]" }
            }

        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $RequestHeaders = @{}
        foreach ($Key in $Headers.Keys) { $RequestHeaders[$Key] = $Headers[$Key] }
        $RequestHeaders['Accept'] = 'application/json'
        if ($ApiKey -and $ApiKeyType -eq 'Admin') { $RequestHeaders['Authorization'] = "Bearer $ApiKey" }
        else { $null = $RequestHeaders.Remove('Authorization') }

        function ConvertTo-BodyValue {
            param ($Value)
            if ($Value -is [datetime]) { return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) }
            return $Value
        }

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $AllResponseData    = [System.Collections.Generic.List[object]]::new()
        $LastResponse       = $null
        $Page               = 1
        $MorePages          = $false

        $Filter = @{}
        foreach ($Key in $UriFilter.Keys) { $Filter[$Key] = $UriFilter[$Key] }

        # Pages are as large as the limit that the caller asked for
        $PageSize = if ($Filter.ContainsKey('limit')) { [int]$Filter['limit'] } else { 100 }
        if ($PageResults -and $Pagination -eq 'Page' -and $Filter.ContainsKey('page')) { $Page = [int]$Filter['page'] }

        $RequestBody = $null
        if ($PSBoundParameters.ContainsKey('Data')) {
            if ($Data -is [string]) { $RequestBody = $Data }
            else {
                if ($Data -is [System.Collections.IDictionary]) {
                    $Converted = [ordered]@{}
                    foreach ($Key in $Data.Keys) { $Converted[$Key] = ConvertTo-BodyValue -Value $Data[$Key] }
                    $Data = $Converted
                }
                $RequestBody = ConvertTo-Json -InputObject $Data -Depth $BirdWeatherModuleJSONConversionDepth -Compress
            }
        }

        do {

            $QueryString    = ConvertTo-BirdWeatherRESTQueryString -UriFilter $Filter -MultiValueParameter $MultiValueParameter
            $Suffix         = if ($QueryString) { '?' + $QueryString } else { '' }
            $TargetUri      = $BaseUri + $ResourceURI.Replace('{token}', [System.Uri]::EscapeDataString($Token)) + $Suffix

            $InvokeParams = @{
                Method          = $Method
                Uri             = $TargetUri
                Headers         = $RequestHeaders
                UserAgent       = $BirdWeatherModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            if ($null -ne $RequestBody) {
                $InvokeParams.Body          = $RequestBody
                $InvokeParams.ContentType   = 'application/json; charset=utf-8'
            }
            elseif ($InFile) {
                $InvokeParams.InFile        = $InFile
                $InvokeParams.ContentType   = $ContentType
            }

            # Keeps the tokens out of the debug variable
            $DebugParams = @{} + $InvokeParams
            $DebugParams.Uri = $BaseUri + $ResourceURI + $Suffix
            $DebugParams.Headers = @{} + $RequestHeaders
            if ($DebugParams.Headers.ContainsKey('Authorization')) { $DebugParams.Headers['Authorization'] = 'Bearer *******' }
            Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false

            $RetryCount = 0
            $RetryMax   = 3
            $Response   = $null

            while ($null -eq $Response) {

                try {
                    $WebResponse = Invoke-WebRequest @InvokeParams

                    # Windows PowerShell decodes responses without a charset as ISO-8859-1
                    $Content        = [System.Text.Encoding]::UTF8.GetString($WebResponse.RawContentStream.ToArray())
                    $ResponseType   = "$($WebResponse.Headers['Content-Type'])"

                    if ($ResponseType -match 'json' -or $Content.TrimStart() -match '^[\{\[]') {
                        if ($Content) { $Response = $Content | ConvertFrom-Json }
                    }
                    else { $Response = $Content }

                    if ($null -eq $Response) { $Response = [PSCustomObject]@{} }
                }
                catch {

                    $ErrorRecord    = $_
                    $StatusCode     = $null
                    $RetryAfter     = $null

                    if ($ErrorRecord.Exception.Response) {
                        $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode
                        try {
                            $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                            if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                                if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                            }
                            elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                        }
                        catch { Write-Verbose "[ $FunctionName ] - Unable to read the Retry-After header" }
                    }

                    # Prefer the error detail returned by the API (message or a list of invalid fields)
                    $Detail = $ErrorRecord.Exception.Message
                    if ($ErrorRecord.ErrorDetails.Message) {
                        try {
                            $ApiError = $ErrorRecord.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                            if ($ApiError.message) { $Detail = "$($ApiError.message)" }
                            elseif ($ApiError.errors) {
                                $Detail = (@($ApiError.errors.PSObject.Properties | ForEach-Object { "$($_.Name) $(@($_.Value) -join ', ')" }) -join '; ')
                            }
                        }
                        catch { $Detail = $ErrorRecord.ErrorDetails.Message }
                    }

                    # A write request is never sent again because it could be applied twice
                    $Retryable = (-not $IsWrite) -and ( ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 502, 503, 504 ) )

                    if (-not $Retryable) {
                        Write-Warning "The [ Invoke_BirdWeatherRESTRequest_Parameters & CmdletName_Parameters ] variables can provide extra details"
                        switch ($StatusCode) {
                            401     { throw "Invoke-BirdWeatherRESTRequest : [ 401 ] Unauthorized, verify the API token - [ $ResourceURI ]" }
                            403     { throw "Invoke-BirdWeatherRESTRequest : [ 403 ] Access denied, verify the station token or the administrator token - [ $ResourceURI ]" }
                            404     { throw "Invoke-BirdWeatherRESTRequest : [ 404 ] $Detail - [ $ResourceURI ]" }
                            default { throw "Invoke-BirdWeatherRESTRequest : [ $StatusCode ] $Detail - [ $ResourceURI ]" }
                        }
                    }

                    $RetryCount++
                    if ($RetryCount -ge $RetryMax) {
                        throw "Invoke-BirdWeatherRESTRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail - [ $ResourceURI ]"
                    }

                    $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 5), 60 )
                    if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                    Write-Warning "Invoke-BirdWeatherRESTRequest : [ $StatusCode ] Retrying request [ $ResourceURI ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                    Start-Sleep -Seconds $WaitTime

                }

            }

            if ($Response -isnot [string] -and $Response.PSObject.Properties['success'] -and $Response.success -eq $false) {
                $Reason = if ($Response.message) { $Response.message } else { 'The API reported a failure' }
                throw "Invoke-BirdWeatherRESTRequest : $Reason - [ $ResourceURI ]"
            }

            $LastResponse   = $Response
            $MorePages      = $false

            if ($PageResults -and $ResultProperty -and $Response.PSObject.Properties[$ResultProperty]) {

                Write-Verbose "[ $FunctionName ] - Processing page [ $Page ]"
                $Items = @($Response.$ResultProperty)
                $AllResponseData.AddRange($Items)

                if ($Items.Count -ge $PageSize -and $Items.Count -gt 0) {

                    if ($Pagination -eq 'Cursor') {
                        $NextCursor = $Items[-1].id
                        if ($null -ne $NextCursor -and $NextCursor -ne $Filter['cursor']) { $Filter['cursor'] = $NextCursor; $MorePages = $true }
                    }
                    else {
                        $Page++
                        $Filter['page'] = $Page
                        $MorePages = $true
                    }

                }

            }

        } while ($MorePages)

        $WasPaged = $PageResults -and $ResultProperty -and $LastResponse.PSObject.Properties[$ResultProperty]

        if ($WasPaged -and $Raw) {
            return [PSCustomObject]@{ success = $true; $ResultProperty = $AllResponseData.ToArray() }
        }
        if ($WasPaged)  { return $AllResponseData.ToArray() }
        if ($Raw -or $LastResponse -is [string]) { return $LastResponse }

        if ($ResultProperty -and $LastResponse.PSObject.Properties[$ResultProperty]) { return $LastResponse.$ResultProperty }

        # Everything except the success flag
        $Result = [ordered]@{}
        foreach ($Property in $LastResponse.PSObject.Properties) { if ($Property.Name -ne 'success') { $Result[$Property.Name] = $Property.Value } }
        return [PSCustomObject]$Result

    }

    end {}

}
