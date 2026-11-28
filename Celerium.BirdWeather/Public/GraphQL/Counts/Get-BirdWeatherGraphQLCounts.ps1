function Get-BirdWeatherGraphQLCounts {
<#
    .SYNOPSIS
        Get the counts

    .DESCRIPTION
        The Get-BirdWeatherGraphQLCounts cmdlet invokes the counts query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        birdnet, breakdown.stations.count, breakdown.stations.type, detections, species, stations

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

    .PARAMETER SpeciesId
        Species ID (optional)

    .PARAMETER StationIds
        Array of station IDs to filter on (optional)

    .PARAMETER StationTypes
        Array of station types to filter on (optional). One or more of: puc, puc:standard, puc:bat, birdnetpi, stream_youtube, stream_audio, app. puc:standard and puc:bat partition puc and never overlap; a PUC with no recorded edition counts as standard.

    .PARAMETER Classifications
        Array of species classifications to filter on (optional)

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER Property
        The properties (GraphQL fields) of the Counts to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        birdnet, breakdown.stations.count, breakdown.stations.type, detections, species, stations

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLCounts

        Returns the result of the counts query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLCounts -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLCounts -Property 'birdnet', 'breakdown.stations.count'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.counts
        Returns : Counts

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Counts/Get-BirdWeatherGraphQLCounts.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGCounts')]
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
        [string]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [string[]]$StationIds,

        [Parameter(Mandatory = $false)]
        [string[]]$StationTypes,

        [Parameter(Mandatory = $false)]
        [string[]]$Classifications,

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
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('counts')

        $DefaultProperty = @(
            'birdnet',
            'breakdown.stations.count',
            'breakdown.stations.type',
            'detections',
            'species',
            'stations'
        )

        $VariableMap = @(
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'SpeciesId'; Name = 'speciesId'; Variable = 'speciesId'; Type = 'ID'; Level = 0 },
            @{ Parameter = 'StationIds'; Name = 'stationIds'; Variable = 'stationIds'; Type = '[ID!]'; Level = 0 },
            @{ Parameter = 'StationTypes'; Name = 'stationTypes'; Variable = 'stationTypes'; Type = '[String!]'; Level = 0 },
            @{ Parameter = 'Classifications'; Name = 'classifications'; Variable = 'classifications'; Type = '[String!]'; Level = 0 },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 0; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 0; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') }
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
            OperationName   = 'Counts'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
