function Get-BirdWeatherGraphQLStationDetections {
<#
    .SYNOPSIS
        Get the detections of a station

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStationDetections cmdlet invokes the station.detections query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
        eclipse, id, mode, probability, ref, score, species.id, species.commonName,
        species.scientificName, speciesId, station.id, station.name, timestamp

    .PARAMETER StationId
        Station ID

    .PARAMETER After
        Returns the elements in the list that come after the specified cursor.

    .PARAMETER Before
        Returns the elements in the list that come before the specified cursor.

    .PARAMETER First
        Returns the first _n_ elements from the list.

    .PARAMETER Last
        Returns the last _n_ elements from the list.

    .PARAMETER PeriodCount
        Time period for query (defaults to the station's full history) - Number of units of time

    .PARAMETER PeriodUnit
        Time period for query (defaults to the station's full history) - Unit of time (minute/hour/day/week/month/year)

        Allowed values:
        'minute', 'hour', 'day', 'week', 'month', 'year'

    .PARAMETER PeriodFrom
        Time period for query (defaults to the station's full history) - From date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTo
        Time period for query (defaults to the station's full history) - To date, or an exact ISO 8601 date-time

    .PARAMETER PeriodTimezone
        Time period for query (defaults to the station's full history) - Timezone for from/to dates (and date-times without an offset)

    .PARAMETER SpeciesId
        Species ID (optional)

    .PARAMETER SpeciesIds
        Array of species IDs to filter on (optional)

    .PARAMETER Classifications
        Array of species classifications to filter on (optional)

    .PARAMETER RecordingModes
        Array of recording modes to filter on (optional)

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
        Minimum (>=) time of day

    .PARAMETER TimeOfDayLte
        Maximum (<=) time of day

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER Vote
        Filter detections with up- or down-votes (1 or -1)

    .PARAMETER SortBy
        The SortBy value of the station.detections query

    .PARAMETER ValidSoundscape
        Only return detections with a valid soundscape

    .PARAMETER OverrideStationFilters
        Include detections below the station's confidence/score/probability thresholds (default: false)

    .PARAMETER Property
        The properties (GraphQL fields) of the Detection to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
        eclipse, id, mode, probability, ref, score, species.id, species.commonName,
        species.scientificName, speciesId, station.id, station.name, timestamp

    .PARAMETER AllResults
        Returns all nodes by following the pagination cursor
        When using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data including the pageInfo & totalCount

    .EXAMPLE
        Get-BirdWeatherGraphQLStationDetections -StationId '21934'

        Returns the result of the station.detections query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStationDetections -StationId '21934' -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLStationDetections -StationId '21934' -Property 'behavior', 'behaviorCode'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLStationDetections -StationId '21934' -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.station.detections
        Returns : The nodes of the DetectionConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStationDetections.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStationDetections')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$StationId,

        [Parameter(Mandatory = $false)]
        [string]$After,

        [Parameter(Mandatory = $false)]
        [string]$Before,

        [Parameter(Mandatory = $false)]
        [int]$First,

        [Parameter(Mandatory = $false)]
        [int]$Last,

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
        [string[]]$SpeciesIds,

        [Parameter(Mandatory = $false)]
        [string[]]$Classifications,

        [Parameter(Mandatory = $false)]
        [string[]]$RecordingModes,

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
        [int]$Vote,

        [Parameter(Mandatory = $false)]
        [string]$SortBy,

        [Parameter(Mandatory = $false)]
        [bool]$ValidSoundscape,

        [Parameter(Mandatory = $false)]
        [bool]$OverrideStationFilters,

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

        $Path = @('station', 'detections')

        $DefaultProperty = @(
            'behavior',
            'behaviorCode',
            'behaviorConfidence',
            'certainty',
            'confidence',
            'coords.lat',
            'coords.lon',
            'eclipse',
            'id',
            'mode',
            'probability',
            'ref',
            'score',
            'species.id',
            'species.commonName',
            'species.scientificName',
            'speciesId',
            'station.id',
            'station.name',
            'timestamp'
        )

        $VariableMap = @(
            @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Parameter = 'After'; Name = 'after'; Variable = 'after'; Type = 'String'; Level = 1 },
            @{ Parameter = 'Before'; Name = 'before'; Variable = 'before'; Type = 'String'; Level = 1 },
            @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 1 },
            @{ Parameter = 'Last'; Name = 'last'; Variable = 'last'; Type = 'Int'; Level = 1 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 1; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'SpeciesId'; Name = 'speciesId'; Variable = 'speciesId'; Type = 'ID'; Level = 1 },
            @{ Parameter = 'SpeciesIds'; Name = 'speciesIds'; Variable = 'speciesIds'; Type = '[ID!]'; Level = 1 },
            @{ Parameter = 'Classifications'; Name = 'classifications'; Variable = 'classifications'; Type = '[String!]'; Level = 1 },
            @{ Parameter = 'RecordingModes'; Name = 'recordingModes'; Variable = 'recordingModes'; Type = '[String!]'; Level = 1 },
            @{ Parameter = 'ScoreGt'; Name = 'scoreGt'; Variable = 'scoreGt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ScoreLt'; Name = 'scoreLt'; Variable = 'scoreLt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ScoreGte'; Name = 'scoreGte'; Variable = 'scoreGte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ScoreLte'; Name = 'scoreLte'; Variable = 'scoreLte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ConfidenceGt'; Name = 'confidenceGt'; Variable = 'confidenceGt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ConfidenceLt'; Name = 'confidenceLt'; Variable = 'confidenceLt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ConfidenceGte'; Name = 'confidenceGte'; Variable = 'confidenceGte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ConfidenceLte'; Name = 'confidenceLte'; Variable = 'confidenceLte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ProbabilityGt'; Name = 'probabilityGt'; Variable = 'probabilityGt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ProbabilityLt'; Name = 'probabilityLt'; Variable = 'probabilityLt'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ProbabilityGte'; Name = 'probabilityGte'; Variable = 'probabilityGte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'ProbabilityLte'; Name = 'probabilityLte'; Variable = 'probabilityLte'; Type = 'Float'; Level = 1 },
            @{ Parameter = 'TimeOfDayGte'; Name = 'timeOfDayGte'; Variable = 'timeOfDayGte'; Type = 'Int'; Level = 1 },
            @{ Parameter = 'TimeOfDayLte'; Name = 'timeOfDayLte'; Variable = 'timeOfDayLte'; Type = 'Int'; Level = 1 },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 1; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 1; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Parameter = 'Vote'; Name = 'vote'; Variable = 'vote'; Type = 'Int'; Level = 1 },
            @{ Parameter = 'SortBy'; Name = 'sortBy'; Variable = 'sortBy'; Type = 'String'; Level = 1 },
            @{ Parameter = 'ValidSoundscape'; Name = 'validSoundscape'; Variable = 'validSoundscape'; Type = 'Boolean'; Level = 1 },
            @{ Parameter = 'OverrideStationFilters'; Name = 'overrideStationFilters'; Variable = 'overrideStationFilters'; Type = 'Boolean'; Level = 1 }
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
            OperationName   = 'StationDetections'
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
