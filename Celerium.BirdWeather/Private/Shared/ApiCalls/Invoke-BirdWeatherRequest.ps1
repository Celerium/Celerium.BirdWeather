function Invoke-BirdWeatherRequest {
<#
    .SYNOPSIS
        Makes an API request to BirdWeather

    .DESCRIPTION
        The Invoke-BirdWeatherRequest cmdlet invokes an API request to the BirdWeather REST API or
        the BirdWeather GraphQL API

        This is an internal function that is used by all public functions. The Api parameter selects
        the API. The remaining parameters are passed on to the request function of that API:

            REST    - Invoke-BirdWeatherRESTRequest
            GraphQL - Invoke-BirdWeatherGraphQLRequest

        The parameters of each API belong to their own parameter set, parameters of the other API
        can not be used together with them

    .PARAMETER Api
        Defines the API that is used

        Allowed values:
        'REST', 'GraphQL'

    .PARAMETER Method
        REST - Defines the type of API method to use

        Allowed values:
        'GET', 'POST', 'PUT', 'PATCH', 'DELETE'

    .PARAMETER ResourceURI
        REST - Defines the resource uri (url) path to use when creating the API call

        Required when the Api parameter is REST

    .PARAMETER UriFilter
        REST - Hashtable of query string parameters to append to the resource uri

    .PARAMETER MultiValueParameter
        REST - Defines the names of the UriFilter keys that must be sent as repeated
        key\value pairs instead of a comma separated list

    .PARAMETER Headers
        REST - Hashtable of additional request headers

    .PARAMETER Data
        REST - Optional object to send as the JSON request body

    .PARAMETER InFile
        REST - Optional path of a file to send as the binary request body

    .PARAMETER ContentType
        REST - Defines the content type of the InFile request body

    .PARAMETER Token
        REST - Defines the station token (or station ID with an administrator token) that replaces
        the {token} placeholder of the ResourceURI

    .PARAMETER Pagination
        REST - Defines how an endpoint is paged when using AllResults

        Allowed values:
        'Cursor', 'Page'

    .PARAMETER ResultProperty
        REST - Defines the name of the property of the API response that contains the results

    .PARAMETER Path
        GraphQL - The names of the nested fields to query, such as 'station', 'detections'

        Required together with Selection unless Query is used

    .PARAMETER Variable
        GraphQL - The variables that were created by Get-BirdWeatherGraphQLVariable

    .PARAMETER Selection
        GraphQL - The selection set of the last field, such as 'id name'

    .PARAMETER Connection
        GraphQL - The last field is a GraphQL connection

    .PARAMETER OperationType
        GraphQL - The type of the operation

        Allowed values:
        'Query', 'Mutation'

    .PARAMETER OperationName
        GraphQL - The name of the operation

    .PARAMETER Query
        GraphQL - A GraphQL document that is sent as is

    .PARAMETER QueryVariable
        GraphQL - Hashtable of the variables that are used by the GraphQL document

    .PARAMETER MaxResults
        GraphQL - The maximum number of nodes that are returned when using AllResults

    .PARAMETER AllResults
        Returns all items from an endpoint by following the pagination

    .PARAMETER Raw
        Returns the full API response object instead of only the results

    .EXAMPLE
        Invoke-BirdWeatherRequest -Api REST -ResourceURI '/species/120' -ResultProperty 'species'

        Returns the species with the ID 120 from the REST API

    .EXAMPLE
        Invoke-BirdWeatherRequest -Api GraphQL -Query 'query { counts { stations species } }'

        Sends the GraphQL document as is

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Invoke-BirdWeatherRequest.html
#>

    [CmdletBinding(DefaultParameterSetName = 'REST')]
    [Alias('Invoke-BWRequest')]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = 'REST')]
        [Parameter(Mandatory = $true, ParameterSetName = 'GraphQL')]
        [ValidateSet('REST', 'GraphQL')]
        [string]$Api,

        # REST
        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [ValidateSet('GET', 'POST', 'PUT', 'PATCH', 'DELETE')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceURI,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [hashtable]$UriFilter,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [string[]]$MultiValueParameter,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [hashtable]$Headers,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        $Data,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [ValidateNotNullOrEmpty()]
        [string]$InFile,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [ValidateNotNullOrEmpty()]
        [string]$ContentType,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [string]$Token,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [ValidateSet('Cursor', 'Page')]
        [string]$Pagination,

        [Parameter(Mandatory = $false, ParameterSetName = 'REST')]
        [string]$ResultProperty,

        # GraphQL
        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [string[]]$Path,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [object[]]$Variable,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [string]$Selection,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [switch]$Connection,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [ValidateSet('Query', 'Mutation')]
        [string]$OperationType,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [string]$OperationName,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [string]$Query,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [hashtable]$QueryVariable,

        [Parameter(Mandatory = $false, ParameterSetName = 'GraphQL')]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$MaxResults,

        # Both
        [Parameter(Mandatory = $false)]
        [switch]$AllResults,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {}

    process {

        # The parameter set of the API must match the Api parameter, such as -Api GraphQL -ResourceURI '/species'
        if ($PSCmdlet.ParameterSetName -ne $Api) {
            throw "The parameters that were used belong to the [ $($PSCmdlet.ParameterSetName) ] API but the Api parameter is [ $Api ]"
        }

        # The required values are checked here so that the request functions never prompt for a missing value
        if ($Api -eq 'REST' -and -not $ResourceURI) { throw "The ResourceURI parameter is required when the Api parameter is [ REST ]" }
        if ($Api -eq 'GraphQL' -and -not $Query -and -not ($Path -and $Selection)) { throw "The Query parameter, or the Path & Selection parameters, are required when the Api parameter is [ GraphQL ]" }

        # The Api parameter is only used to select the request function
        $RequestParams = @{}
        foreach ($Key in $PSBoundParameters.Keys) { if ($Key -ne 'Api') { $RequestParams[$Key] = $PSBoundParameters[$Key] } }

        switch ($Api) {
            'REST'      { return Invoke-BirdWeatherRESTRequest @RequestParams }
            'GraphQL'   { return Invoke-BirdWeatherGraphQLRequest @RequestParams }
        }

    }

    end {}

}
