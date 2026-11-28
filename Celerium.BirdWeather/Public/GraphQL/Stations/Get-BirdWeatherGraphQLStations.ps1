function Get-BirdWeatherGraphQLStations {
<#
    .SYNOPSIS
        List all public stations

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStations cmdlet invokes the stations query of the BirdWeather GraphQL API

        List all public stations.

        By default the following properties are returned, use the Property parameter to select other properties:
        audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
        edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
        locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
        portableDetections, source, state, type, videoUrl

    .PARAMETER After
        Returns the elements in the list that come after the specified cursor.

    .PARAMETER Before
        Returns the elements in the list that come before the specified cursor.

    .PARAMETER First
        Returns the first _n_ elements from the list.

    .PARAMETER Last
        Returns the last _n_ elements from the list.

    .PARAMETER Query
        Optional search query

    .PARAMETER PeriodCount
        Time period for query - Number of units of time

    .PARAMETER PeriodUnit
        Time period for query - Unit of time (minute/hour/day/week/month/year)

        Allowed values:
        'minute', 'hour', 'day', 'week', 'month', 'year'

    .PARAMETER PeriodFrom
        Time period for query - From date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTo
        Time period for query - To date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTimezone
        Time period for query - Timezone for from/to dates (and date-times without an offset)

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER Bats
        Restrict to bat-edition stations (bat-edition hardware or admin-enabled bat support)

    .PARAMETER Property
        The properties (GraphQL fields) of the Station to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
        edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
        locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
        portableDetections, source, state, type, videoUrl

    .PARAMETER AllResults
        Returns all nodes by following the pagination cursor
        When using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data including the pageInfo & totalCount

    .EXAMPLE
        Get-BirdWeatherGraphQLStations

        Returns the result of the stations query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStations -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLStations -Property 'audioUrl', 'continent'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLStations -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.stations
        Returns : The nodes of the StationConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStations.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStations')]
    param (
        [Parameter(Mandatory = $false)]
        [string]$After,

        [Parameter(Mandatory = $false)]
        [string]$Before,

        [Parameter(Mandatory = $false)]
        [int]$First,

        [Parameter(Mandatory = $false)]
        [int]$Last,

        [Parameter(Mandatory = $false)]
        [string]$Query,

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
        [bool]$Bats,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$AllResults,

        [Parameter(Mandatory = $false)]
        [ValidateRange(0, [int]::MaxValue)]
        [int]$MaxResults,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('stations')

        $DefaultProperty = @(
            'audioUrl',
            'continent',
            'coords.lat',
            'coords.lon',
            'country',
            'earliestDetectionAt',
            'eclipse',
            'edition',
            'hasProbabilities',
            'id',
            'latestDetectionAt',
            'location',
            'locationPrivacy',
            'locationPrivacyRadius',
            'minConfidence',
            'minProbability',
            'minScore',
            'name',
            'notes',
            'openWeather',
            'portableDetections',
            'source',
            'state',
            'type',
            'videoUrl'
        )

        $VariableMap = @(
            @{ Parameter = 'After'; Name = 'after'; Variable = 'after'; Type = 'String'; Level = 0 },
            @{ Parameter = 'Before'; Name = 'before'; Variable = 'before'; Type = 'String'; Level = 0 },
            @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'Last'; Name = 'last'; Variable = 'last'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'Query'; Name = 'query'; Variable = 'query'; Type = 'String'; Level = 0 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 0; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 0; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Parameter = 'Bats'; Name = 'bats'; Variable = 'bats'; Type = 'Boolean'; Level = 0 }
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
            OperationName   = 'Stations'
            Connection      = $true
            AllResults      = $AllResults
            MaxResults      = $MaxResults
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
