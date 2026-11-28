function Get-BirdWeatherGraphQLSpeciesDetectionCounts {
<#
    .SYNOPSIS
        Get the detection counts of a species

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesDetectionCounts cmdlet invokes the species.detectionCounts query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        bins.count, bins.key, count, speciesId

    .PARAMETER SpeciesId
        Species ID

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

    .PARAMETER Group
        Timestamp grouping (in minutes)

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER StationIds
        Array of station IDs to filter on (optional)

    .PARAMETER Property
        The properties (GraphQL fields) of the BinnedSpeciesCount to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        bins.count, bins.key, count, speciesId

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesDetectionCounts -SpeciesId '123'

        Returns the result of the species.detectionCounts query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesDetectionCounts -SpeciesId '123' -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesDetectionCounts -SpeciesId '123' -Property 'bins.count', 'bins.key'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species.detectionCounts
        Returns : BinnedSpeciesCount

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesDetectionCounts.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesDetectionCounts')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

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
        [int]$Group,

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
        [string[]]$StationIds,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('species', 'detectionCounts')

        $DefaultProperty = @(
            'bins.count',
            'bins.key',
            'count',
            'speciesId'
        )

        $VariableMap = @(
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 1; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'Group'; Name = 'group'; Variable = 'group'; Type = 'Int'; Level = 1 },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 1; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 1; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Parameter = 'StationIds'; Name = 'stationIds'; Variable = 'stationIds'; Type = '[ID!]'; Level = 1 }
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
            OperationName   = 'SpeciesDetectionCounts'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
