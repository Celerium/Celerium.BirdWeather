function Get-BirdWeatherGraphQLTopBirdnetSpecies {
<#
    .SYNOPSIS
        Get the top birdnet species

    .DESCRIPTION
        The Get-BirdWeatherGraphQLTopBirdnetSpecies cmdlet invokes the topBirdnetSpecies query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        averageProbability, breakdown.almostCertain, breakdown.uncertain, breakdown.unlikely,
        breakdown.veryLikely, count, species.id, species.commonName, species.scientificName,
        speciesId

    .PARAMETER Limit
        Maximum number of results to return

    .PARAMETER Offset
        Initial offset of first result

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

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER Property
        The properties (GraphQL fields) of the SpeciesCount to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        averageProbability, breakdown.almostCertain, breakdown.uncertain, breakdown.unlikely,
        breakdown.veryLikely, count, species.id, species.commonName, species.scientificName,
        speciesId

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLTopBirdnetSpecies

        Returns the result of the topBirdnetSpecies query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLTopBirdnetSpecies -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLTopBirdnetSpecies -Property 'averageProbability', 'breakdown.almostCertain'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.topBirdnetSpecies
        Returns : SpeciesCount

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLTopBirdnetSpecies.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGTopBirdnetSpecies')]
    param (
        [Parameter(Mandatory = $false)]
        [int]$Limit,

        [Parameter(Mandatory = $false)]
        [int]$Offset,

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

        $Path = @('topBirdnetSpecies')

        $DefaultProperty = @(
            'averageProbability',
            'breakdown.almostCertain',
            'breakdown.uncertain',
            'breakdown.unlikely',
            'breakdown.veryLikely',
            'count',
            'species.id',
            'species.commonName',
            'species.scientificName',
            'speciesId'
        )

        $VariableMap = @(
            @{ Parameter = 'Limit'; Name = 'limit'; Variable = 'limit'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'Offset'; Name = 'offset'; Variable = 'offset'; Type = 'Int'; Level = 0 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'SpeciesId'; Name = 'speciesId'; Variable = 'speciesId'; Type = 'ID'; Level = 0 },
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
            OperationName   = 'TopBirdnetSpecies'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
