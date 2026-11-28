function Get-BirdWeatherGraphQLStationCounts {
<#
    .SYNOPSIS
        Get the counts of a station

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStationCounts cmdlet invokes the station.counts query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        detections, species

    .PARAMETER StationId
        Station ID

    .PARAMETER PeriodCount
        Time period for query (defaults to last 24 hours) - Number of units of time

    .PARAMETER PeriodUnit
        Time period for query (defaults to last 24 hours) - Unit of time (minute/hour/day/week/month/year)

        Allowed values:
        'minute', 'hour', 'day', 'week', 'month', 'year'

    .PARAMETER PeriodFrom
        Time period for query (defaults to last 24 hours) - From date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTo
        Time period for query (defaults to last 24 hours) - To date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTimezone
        Time period for query (defaults to last 24 hours) - Timezone for from/to dates (and date-times without an offset)

    .PARAMETER Property
        The properties (GraphQL fields) of the StationCounts to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        detections, species

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLStationCounts -StationId '21934'

        Returns the result of the station.counts query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStationCounts -StationId '21934' -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLStationCounts -StationId '21934' -Property 'detections', 'species'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.station.counts
        Returns : StationCounts

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStationCounts.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStationCounts')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$StationId,

        [Parameter(Mandatory = $false)]
        [int]$PeriodCount,

        [Parameter(Mandatory = $false)]
        [ValidateSet('minute', 'hour', 'day', 'week', 'month', 'year')]
        [string]$PeriodUnit,

        [Parameter(Mandatory = $false)]
        [datetime]$PeriodFrom,

        [Parameter(Mandatory = $false)]
        [datetime]$PeriodTo,

        [Parameter(Mandatory = $false)]
        [string]$PeriodTimezone,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('station', 'counts')

        $DefaultProperty = @(
            'detections',
            'species'
        )

        $VariableMap = @(
            @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 1; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() }
        )

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $Variables = @(Get-BirdWeatherGraphQLVariable -BoundParameter $PSBoundParameters -Map $VariableMap)
        $Selection = ConvertTo-BirdWeatherGraphQLSelection -Property $Property -Default $DefaultProperty

        $InvokeParams = @{
            Path            = $Path
            Variable        = $Variables
            Selection       = $Selection
            OperationType   = 'Query'
            OperationName   = 'StationCounts'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
