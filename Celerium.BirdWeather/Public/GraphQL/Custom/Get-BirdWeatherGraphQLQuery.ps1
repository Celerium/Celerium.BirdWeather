function Get-BirdWeatherGraphQLQuery {
<#
    .SYNOPSIS
        Sends a custom GraphQL query to the BirdWeather GraphQL API

    .DESCRIPTION
        The Get-BirdWeatherGraphQLQuery cmdlet sends a GraphQL document to the BirdWeather GraphQL API
        as is. Use this cmdlet when none of the other functions return the data that you need,
        such as combining a station & the species of the station in one request

        The BirdWeather GraphQL schema is stored in the docs\BirdWeatherGraphQL.json file of the project and
        the online documentation is hosted at https://app.birdweather.com/api/index.html

        Only the data of the response is returned by default, GraphQL errors are reported as errors

    .PARAMETER Query
        The GraphQL document to send

    .PARAMETER Variable
        Hashtable of the variables that are used by the GraphQL document

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the data

    .EXAMPLE
        Get-BirdWeatherGraphQLQuery -Query 'query { counts { stations species detections } }'

        Returns the counts of the stations, species, & detections

    .EXAMPLE
        Get-BirdWeatherGraphQLQuery -Query 'query($id: ID!) { station(id: $id) { name coords { lat lon } } }' -Variable @{ id = '21934' }

        Returns the name & the coordinates of a station using a GraphQL variable

    .NOTES
        GraphQL : Query (any)

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Custom/Get-BirdWeatherGraphQLQuery.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGQuery')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [hashtable]$Variable,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        # This function is read-only
        if ($Query -match '(?im)^\s*(mutation|subscription)\b') {
            throw "Only GraphQL queries are supported by $FunctionName"
        }

        $InvokeParams = @{
            Query   = $Query
            Raw     = $Raw
        }
        if ($PSBoundParameters.ContainsKey('Variable')) { $InvokeParams.QueryVariable = $Variable }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
