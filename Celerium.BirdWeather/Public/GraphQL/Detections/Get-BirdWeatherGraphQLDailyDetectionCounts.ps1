function Get-BirdWeatherGraphQLDailyDetectionCounts {
<#
    .SYNOPSIS
        Get the daily detection counts

    .DESCRIPTION
        The Get-BirdWeatherGraphQLDailyDetectionCounts cmdlet invokes the dailyDetectionCounts query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        counts.count, counts.species.id, counts.species.commonName, counts.species.scientificName,
        counts.speciesId, date, dayOfYear, total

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

    .PARAMETER SpeciesIds
        Array of species IDs to filter on (optional)

    .PARAMETER StationIds
        Array of station IDs to filter on (optional)

    .PARAMETER StationTypes
        Array of station types to filter on (optional). One or more of: puc, puc:standard, puc:bat, birdnetpi, stream_youtube, stream_audio, app. puc:standard and puc:bat partition puc and never overlap; a PUC with no recorded edition counts as standard.

    .PARAMETER Property
        The properties (GraphQL fields) of the BinnedSpeciesSummaryCount to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        counts.count, counts.species.id, counts.species.commonName, counts.species.scientificName,
        counts.speciesId, date, dayOfYear, total

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLDailyDetectionCounts

        Returns the result of the dailyDetectionCounts query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLDailyDetectionCounts -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLDailyDetectionCounts -Property 'counts.count', 'counts.species.id'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.dailyDetectionCounts
        Returns : BinnedSpeciesSummaryCount

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Detections/Get-BirdWeatherGraphQLDailyDetectionCounts.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGDailyDetectionCounts')]
    param (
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
        [string[]]$SpeciesIds,

        [Parameter(Mandatory = $false)]
        [string[]]$StationIds,

        [Parameter(Mandatory = $false)]
        [string[]]$StationTypes,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('dailyDetectionCounts')

        $DefaultProperty = @(
            'counts.count',
            'counts.species.id',
            'counts.species.commonName',
            'counts.species.scientificName',
            'counts.speciesId',
            'date',
            'dayOfYear',
            'total'
        )

        $VariableMap = @(
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'SpeciesIds'; Name = 'speciesIds'; Variable = 'speciesIds'; Type = '[ID!]'; Level = 0 },
            @{ Parameter = 'StationIds'; Name = 'stationIds'; Variable = 'stationIds'; Type = '[ID!]'; Level = 0 },
            @{ Parameter = 'StationTypes'; Name = 'stationTypes'; Variable = 'stationTypes'; Type = '[String!]'; Level = 0 }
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
            OperationName   = 'DailyDetectionCounts'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
