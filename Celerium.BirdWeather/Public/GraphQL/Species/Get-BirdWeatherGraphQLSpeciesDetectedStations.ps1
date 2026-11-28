function Get-BirdWeatherGraphQLSpeciesDetectedStations {
<#
    .SYNOPSIS
        Stations with a valid detection of this species, most recently active first. Capped (default/max 5000)

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesDetectedStations cmdlet invokes the species.detectedStations query of the BirdWeather GraphQL API

        Stations with a valid detection of this species, most recently active first. Capped (default/max 5000).

        By default the following properties are returned, use the Property parameter to select other properties:
        audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
        edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
        locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
        portableDetections, source, state, timezone, type, videoUrl

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER SinceCount
        Only include stations active within this look-back window (defaults to all time) - Number of units of time

    .PARAMETER SinceUnit
        Only include stations active within this look-back window (defaults to all time) - Unit of time (minute/hour/day/week/month/year)

        Allowed values:
        'minute', 'hour', 'day', 'week', 'month', 'year'

    .PARAMETER SinceFrom
        Only include stations active within this look-back window (defaults to all time) - From date, or an exact ISO 8601 date-time

    .PARAMETER SinceTo
        Only include stations active within this look-back window (defaults to all time) - To date, or an exact ISO 8601 date-time

    .PARAMETER SinceTimezone
        Only include stations active within this look-back window (defaults to all time) - Timezone for from/to dates (and date-times without an offset)

    .PARAMETER Limit
        Maximum number of stations to return (default 5000, max 5000)

    .PARAMETER Property
        The properties (GraphQL fields) of the Station to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
        edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
        locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
        portableDetections, source, state, timezone, type, videoUrl

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesDetectedStations -SpeciesId '123'

        Returns the result of the species.detectedStations query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesDetectedStations -SpeciesId '123' -Property 'audioUrl', 'continent'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species.detectedStations
        Returns : Station

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesDetectedStations.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesDetectedStations')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [int]$SinceCount,

        [Parameter(Mandatory = $false)]
        [ValidateSet('minute', 'hour', 'day', 'week', 'month', 'year')]
        [string]$SinceUnit,

        [Parameter(Mandatory = $false)]
        [datetime]$SinceFrom,

        [Parameter(Mandatory = $false)]
        [datetime]$SinceTo,

        [Parameter(Mandatory = $false)]
        [string]$SinceTimezone,

        [Parameter(Mandatory = $false)]
        [int]$Limit,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('species', 'detectedStations')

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
            'timezone',
            'type',
            'videoUrl'
        )

        $VariableMap = @(
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Name = 'since'; Variable = 'since'; Type = 'InputDuration'; Level = 1; Fields = @{ SinceCount = 'count'; SinceUnit = 'unit'; SinceFrom = 'from'; SinceTo = 'to'; SinceTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'Limit'; Name = 'limit'; Variable = 'limit'; Type = 'Int'; Level = 1 }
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
            OperationName   = 'SpeciesDetectedStations'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
