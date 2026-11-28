function Invoke-BirdWeatherGraphQLRequest {
<#
    .SYNOPSIS
        Makes an API request to BirdWeather GraphQL

    .DESCRIPTION
        The Invoke-BirdWeatherGraphQLRequest cmdlet invokes an API request to the BirdWeather GraphQL API

        This is an internal function that is used by all public functions

        A request is either built from a field path (Path, Variable, & Selection) or is a
        GraphQL document that is sent as is (Query & QueryVariable)

        Queries are retried when the API is rate limiting or is not available. A mutation is
        never retried because it could be applied twice

    .PARAMETER Path
        The names of the nested fields to query, such as 'station', 'detections'
        The last field is the one that is returned

    .PARAMETER Variable
        The variables that were created by Get-BirdWeatherGraphQLVariable

    .PARAMETER Selection
        The selection set of the last field, such as 'id name'

    .PARAMETER Connection
        The last field is a GraphQL connection. The nodes are returned & the AllResults
        parameter can be used

    .PARAMETER OperationType
        The type of the operation
        Allowed values:
        'Query', 'Mutation'

    .PARAMETER OperationName
        The name of the operation

    .PARAMETER Query
        A GraphQL document that is sent as is

    .PARAMETER QueryVariable
        Hashtable of the variables that are used by the GraphQL document

    .PARAMETER AllResults
        Returns all nodes of a connection by following the pagination cursor
        Ignored for mutations

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Invoke-BirdWeatherGraphQLRequest -Path 'station' -Variable $Variables -Selection 'id name'

        Returns the id & name of a station

    .EXAMPLE
        Invoke-BirdWeatherGraphQLRequest -Path 'stations' -Selection 'id name' -Connection -AllResults -MaxResults 500

        Returns the first 500 stations by following the pagination cursor

    .EXAMPLE
        Invoke-BirdWeatherGraphQLRequest -Query 'query { counts { stations species } }'

        Sends the GraphQL document as is

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Invoke-BirdWeatherGraphQLRequest.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Built')]
    [Alias('Invoke-BWGRequest')]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = 'Built')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Path,

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [object[]]$Variable = @(),

        [Parameter(Mandatory = $true, ParameterSetName = 'Built')]
        [ValidateNotNullOrEmpty()]
        [string]$Selection,

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [switch]$Connection,

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [ValidateSet('Query', 'Mutation')]
        [string]$OperationType = 'Query',

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [string]$OperationName,

        [Parameter(Mandatory = $true, ParameterSetName = 'Document')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false, ParameterSetName = 'Document')]
        [hashtable]$QueryVariable,

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'Built')]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$MaxResults = 0,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $BaseUri = Get-BirdWeatherBaseURI -Api GraphQL -WarningAction SilentlyContinue
        $ApiKey  = Get-BirdWeatherAPIKey -AsPlainText -WarningAction SilentlyContinue

        if (-not $BaseUri) {
            throw "No base uri found, please run Add-BirdWeatherBaseURI to continue"
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $JsonDepth = if ($BirdWeatherModuleJSONConversionDepth) { $BirdWeatherModuleJSONConversionDepth } else { 100 }

        # PowerShell 7.5+ can keep dates as strings which matches Windows PowerShell
        $JsonParameters = @{}
        if ((Get-Command -Name ConvertFrom-Json).Parameters.ContainsKey('DateKind')) { $JsonParameters.DateKind = 'String' }

        $RequestHeaders = @{
            'Accept' = 'application/json'
        }
        # The public data of the API does not need a token
        if ($ApiKey) { $RequestHeaders['Authorization'] = "Bearer $ApiKey" }

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $IsBuilt    = $PSCmdlet.ParameterSetName -eq 'Built'
        # A GraphQL document that contains a mutation is a write, even when it is sent as is
        $IsWrite    = if ($IsBuilt) { $OperationType -eq 'Mutation' } else { $Query -match '(?im)^\s*mutation\b' }
        $PageResults= $IsBuilt -and $Connection -and $AllResults -and -not $IsWrite

        if ($IsBuilt) {

            $VariableList = [System.Collections.Generic.List[object]]::new()
            foreach ($Item in $Variable) { $VariableList.Add($Item) }

            if ($PageResults) {

                $Level = $Path.Count - 1

                # Every page needs a cursor & a page size
                if (-not ($VariableList | Where-Object { $_.Level -eq $Level -and $_.Name -eq 'after' })) {
                    $VariableList.Add([PSCustomObject]@{ Variable = 'after'; Name = 'after'; Type = 'String'; Level = $Level; Value = $null })
                }
                if (-not ($VariableList | Where-Object { $_.Level -eq $Level -and $_.Name -eq 'first' })) {
                    $PageSize = if ($MaxResults -gt 0) { [Math]::Min($MaxResults, 100) } else { 100 }
                    $VariableList.Add([PSCustomObject]@{ Variable = 'first'; Name = 'first'; Type = 'Int'; Level = $Level; Value = $PageSize })
                }

            }

            $QueryParams = @{
                Path         = $Path
                Variable        = $VariableList.ToArray()
                Selection       = $Selection
                Connection      = $Connection
                OperationType   = $OperationType
            }
            if ($OperationName) { $QueryParams.OperationName = $OperationName }

            $Document   = ConvertTo-BirdWeatherGraphQLQuery @QueryParams
            $Values     = [ordered]@{}
            foreach ($Item in $VariableList) { $Values[$Item.Variable] = $Item.Value }

        }
        else {

            $Document   = $Query
            $Values     = if ($QueryVariable) { $QueryVariable } else { @{} }

        }

        $ResultNodes    = [System.Collections.Generic.List[object]]::new()
        $LastResponse   = $null
        $Page           = 1
        $PreviousCursor = $null
        $MorePages      = $false

        do {

            $Body = ConvertTo-Json -InputObject ([ordered]@{ query = $Document; variables = $Values }) -Depth $JsonDepth -Compress

            $InvokeParams = @{
                Method          = 'POST'
                Uri             = $BaseUri
                Headers         = $RequestHeaders
                Body            = [System.Text.Encoding]::UTF8.GetBytes($Body)
                ContentType     = 'application/json; charset=utf-8'
                UserAgent       = $BirdWeatherModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            # Keeps the API token out of the debug variable
            $DebugParams = @{} + $InvokeParams
            $DebugParams.Body = $Body
            $DebugParams.Headers = @{} + $RequestHeaders
            if ($ApiKey) { $DebugParams.Headers['Authorization'] = 'Bearer *******' }
            Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false

            $RetryCount = 0
            $RetryMax   = 3
            $Response   = $null

            while ($null -eq $Response) {

                try {

                    $WebResponse = Invoke-WebRequest @InvokeParams

                    # Windows PowerShell decodes responses without a charset as ISO-8859-1
                    $Content = [System.Text.Encoding]::UTF8.GetString($WebResponse.RawContentStream.ToArray())

                    $Response = if ($Content) { $Content | ConvertFrom-Json @JsonParameters } else { $null }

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

                    # Prefer the error detail returned by the API
                    $Detail = $ErrorRecord.Exception.Message
                    if ($ErrorRecord.ErrorDetails.Message) {
                        try {
                            $ApiError = $ErrorRecord.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                            if ($ApiError.errors) { $Detail = ($ApiError.errors | ForEach-Object { $_.message }) -join '; ' }
                        }
                        catch { Write-Verbose "[ $FunctionName ] - The error response is not JSON" }
                    }

                    # A mutation is never sent again because it could be applied twice
                    $Retryable = (-not $IsWrite) -and ( ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 502, 503, 504 ) )

                    if (-not $Retryable) {

                        Write-Warning "The [ $ParameterName ] variable can provide extra details"

                        switch ($StatusCode) {
                            401     { throw "Invoke-BirdWeatherGraphQLRequest : [ 401 ] Unauthorized, verify the API token" }
                            403     { throw "Invoke-BirdWeatherGraphQLRequest : [ 403 ] Forbidden, the API token is missing permissions" }
                            404     { throw "Invoke-BirdWeatherGraphQLRequest : [ 404 ] Not found, the API returns this when a requested station or species does not exist" }
                            default { throw "Invoke-BirdWeatherGraphQLRequest : [ $StatusCode ] $Detail" }
                        }

                    }

                    $RetryCount++

                    if ($RetryCount -ge $RetryMax) {
                        throw "Invoke-BirdWeatherGraphQLRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail"
                    }

                    $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 5), 60 )
                    if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                    Write-Warning "Invoke-BirdWeatherGraphQLRequest : [ $StatusCode ] Retrying request in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                    Start-Sleep -Seconds $WaitTime

                }

            }

            $LastResponse   = $Response
            $MorePages      = $false

            if ($Response.errors) {

                $ErrorText = ($Response.errors | ForEach-Object { if ($_.path) { "$($_.message) ($($_.path -join '.'))" } else { $_.message } }) -join '; '

                if ($null -eq $Response.data -and -not $Raw) {
                    throw "Invoke-BirdWeatherGraphQLRequest : GraphQL error - $ErrorText"
                }
                elseif ($null -ne $Response.data) {
                    Write-Warning "Invoke-BirdWeatherGraphQLRequest : GraphQL error - $ErrorText"
                }

            }

            if ($PageResults) {

                $Node = $Response.data
                foreach ($Segment in $Path) { if ($null -ne $Node) { $Node = $Node.$Segment } }

                if ($null -eq $Node) { break }

                Write-Verbose "[ $FunctionName ] - Processing page [ $Page ]"

                foreach ($Item in @($Node.nodes)) { if ($null -ne $Item) { $ResultNodes.Add($Item) } }

                $NextCursor = $Node.pageInfo.endCursor
                $ReachedMax = $MaxResults -gt 0 -and $ResultNodes.Count -ge $MaxResults

                if ($Node.pageInfo.hasNextPage -and $NextCursor -and $NextCursor -ne $PreviousCursor -and -not $ReachedMax) {

                    $Cursor = $VariableList | Where-Object { $_.Level -eq ($Path.Count - 1) -and $_.Name -eq 'after' } | Select-Object -First 1
                    $Values[$Cursor.Variable] = $NextCursor

                    $PreviousCursor = $NextCursor
                    $MorePages      = $true
                    $Page++

                }

            }

        } while ($MorePages)

        if ($PageResults -and $MaxResults -gt 0 -and $ResultNodes.Count -gt $MaxResults) {
            $ResultNodes.RemoveRange($MaxResults, $ResultNodes.Count - $MaxResults)
        }

        if (-not $IsBuilt) {
            if ($Raw) { return $LastResponse }
            return $LastResponse.data
        }

        $Node = $LastResponse.data
        foreach ($Segment in $Path) { if ($null -ne $Node) { $Node = $Node.$Segment } }

        if ($Raw) {

            # The combined nodes replace the nodes of the last page
            if ($PageResults -and $null -ne $Node) {
                $Node | Add-Member -MemberType NoteProperty -Name 'nodes' -Value $ResultNodes.ToArray() -Force
                if ($Node.pageInfo) { $Node.pageInfo.hasNextPage = $false }
            }

            return $LastResponse

        }

        if ($PageResults) { return $ResultNodes.ToArray() }
        if ($Connection -and $null -ne $Node) {
            # A node is null when the API could not return one of its required fields
            return @($Node.nodes | Where-Object { $null -ne $_ })
        }

        return $Node

    }

    end {}

}
