function Get-BirdWeatherGraphQLTimeOfDayDetectionCounts {
<#
    .SYNOPSIS
        Get the time of day detection counts

    .DESCRIPTION
        The Get-BirdWeatherGraphQLTimeOfDayDetectionCounts cmdlet invokes the timeOfDayDetectionCounts query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        bins.count, bins.key, count, species.id, species.commonName, species.scientificName,
        speciesId

    .PARAMETER SpeciesId
        Species ID (optional)

    .PARAMETER StationIds
        Array of station IDs to filter on (optional)

    .PARAMETER ScoreGt
        Minimum (>) score

    .PARAMETER ScoreLt
        Maximum (<) score

    .PARAMETER ScoreGte
        Minimum (>=) score

    .PARAMETER ScoreLte
        Maximum (<=) score

    .PARAMETER ConfidenceGt
        Minimum (>) confidence

    .PARAMETER ConfidenceLt
        Maximum (<) confidence

    .PARAMETER ConfidenceGte
        Minimum (>=) confidence

    .PARAMETER ConfidenceLte
        Maximum (<=) confidence

    .PARAMETER ProbabilityGt
        Minimum (>) probability

    .PARAMETER ProbabilityLt
        Maximum (<) probability

    .PARAMETER ProbabilityGte
        Minimum (>=) probability

    .PARAMETER ProbabilityLte
        Maximum (<=) probability

    .PARAMETER TimeOfDayGte
        Minimum (>=) station-local time of day as HHMM (e.g. 2214)

    .PARAMETER TimeOfDayLte
        Maximum (<=) station-local time of day as HHMM (e.g. 2224)

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER PeriodCount
        Time period for query (DEPRECATED: limited to last 24 hours) - Number of units of time

    .PARAMETER PeriodUnit
        Time period for query (DEPRECATED: limited to last 24 hours) - Unit of time (minute/hour/day/week/month/year)

        Allowed values:
        'minute', 'hour', 'day', 'week', 'month', 'year'

    .PARAMETER PeriodFrom
        Time period for query (DEPRECATED: limited to last 24 hours) - From date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTo
        Time period for query (DEPRECATED: limited to last 24 hours) - To date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTimezone
        Time period for query (DEPRECATED: limited to last 24 hours) - Timezone for from/to dates (and date-times without an offset)

    .PARAMETER Property
        The properties (GraphQL fields) of the BinnedSpeciesCount to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        bins.count, bins.key, count, species.id, species.commonName, species.scientificName,
        speciesId

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLTimeOfDayDetectionCounts

        Returns the result of the timeOfDayDetectionCounts query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLTimeOfDayDetectionCounts -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLTimeOfDayDetectionCounts -Property 'bins.count', 'bins.key'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.timeOfDayDetectionCounts
        Returns : BinnedSpeciesCount

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Detections/Get-BirdWeatherGraphQLTimeOfDayDetectionCounts.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGTimeOfDayDetectionCounts')]
    param (
        [Parameter(Mandatory = $false)]
        [string]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [string[]]$StationIds,

        [Parameter(Mandatory = $false)]
        [double]$ScoreGt,

        [Parameter(Mandatory = $false)]
        [double]$ScoreLt,

        [Parameter(Mandatory = $false)]
        [double]$ScoreGte,

        [Parameter(Mandatory = $false)]
        [double]$ScoreLte,

        [Parameter(Mandatory = $false)]
        [double]$ConfidenceGt,

        [Parameter(Mandatory = $false)]
        [double]$ConfidenceLt,

        [Parameter(Mandatory = $false)]
        [double]$ConfidenceGte,

        [Parameter(Mandatory = $false)]
        [double]$ConfidenceLte,

        [Parameter(Mandatory = $false)]
        [double]$ProbabilityGt,

        [Parameter(Mandatory = $false)]
        [double]$ProbabilityLt,

        [Parameter(Mandatory = $false)]
        [double]$ProbabilityGte,

        [Parameter(Mandatory = $false)]
        [double]$ProbabilityLte,

        [Parameter(Mandatory = $false)]
        [int]$TimeOfDayGte,

        [Parameter(Mandatory = $false)]
        [int]$TimeOfDayLte,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-90, 90)]
        [double]$NorthEastLat,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-180, 180)]
        [double]$NorthEastLon,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-90, 90)]
        [double]$SouthWestLat,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-180, 180)]
        [double]$SouthWestLon,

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

        $Path = @('timeOfDayDetectionCounts')

        $DefaultProperty = @(
            'bins.count',
            'bins.key',
            'count',
            'species.id',
            'species.commonName',
            'species.scientificName',
            'speciesId'
        )

        $VariableMap = @(
            @{ Parameter = 'SpeciesId'; Name = 'speciesId'; Variable = 'speciesId'; Type = 'ID'; Level = 0 },
            @{ Parameter = 'StationIds'; Name = 'stationIds'; Variable = 'stationIds'; Type = '[ID!]'; Level = 0 },
            @{ Parameter = 'ScoreGt'; Name = 'scoreGt'; Variable = 'scoreGt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ScoreLt'; Name = 'scoreLt'; Variable = 'scoreLt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ScoreGte'; Name = 'scoreGte'; Variable = 'scoreGte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ScoreLte'; Name = 'scoreLte'; Variable = 'scoreLte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ConfidenceGt'; Name = 'confidenceGt'; Variable = 'confidenceGt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ConfidenceLt'; Name = 'confidenceLt'; Variable = 'confidenceLt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ConfidenceGte'; Name = 'confidenceGte'; Variable = 'confidenceGte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ConfidenceLte'; Name = 'confidenceLte'; Variable = 'confidenceLte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ProbabilityGt'; Name = 'probabilityGt'; Variable = 'probabilityGt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ProbabilityLt'; Name = 'probabilityLt'; Variable = 'probabilityLt'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ProbabilityGte'; Name = 'probabilityGte'; Variable = 'probabilityGte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'ProbabilityLte'; Name = 'probabilityLte'; Variable = 'probabilityLte'; Type = 'Float'; Level = 0 },
            @{ Parameter = 'TimeOfDayGte'; Name = 'timeOfDayGte'; Variable = 'timeOfDayGte'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'TimeOfDayLte'; Name = 'timeOfDayLte'; Variable = 'timeOfDayLte'; Type = 'Int'; Level = 0 },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 0; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 0; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() }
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
            OperationName   = 'TimeOfDayDetectionCounts'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
