function Get-BirdWeatherGraphQLEbirdSightings {
<#
    .SYNOPSIS
        Get the ebird sightings

    .DESCRIPTION
        The Get-BirdWeatherGraphQLEbirdSightings cmdlet invokes the ebirdSightings query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        coords.lat, coords.lon, species.id, species.commonName, species.scientificName, speciesId,
        timestamp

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
        Species ID (required)

    .PARAMETER CenterLat
        Center coordinates for search - Latitude

    .PARAMETER CenterLon
        Center coordinates for search - Longitude

    .PARAMETER Property
        The properties (GraphQL fields) of the Sighting to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        coords.lat, coords.lon, species.id, species.commonName, species.scientificName, speciesId,
        timestamp

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLEbirdSightings -SpeciesId '123' -CenterLat 44.15 -CenterLon -103.34

        Returns the result of the ebirdSightings query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLEbirdSightings -SpeciesId '123' -CenterLat 44.15 -CenterLon -103.34 -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLEbirdSightings -SpeciesId '123' -CenterLat 44.15 -CenterLon -103.34 -Property 'coords.lat', 'coords.lon'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.ebirdSightings
        Returns : Sighting

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Sightings/Get-BirdWeatherGraphQLEbirdSightings.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGEbirdSightings')]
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

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $true)]
        [ValidateRange(-90, 90)]
        [double]$CenterLat,

        [Parameter(Mandatory = $true)]
        [ValidateRange(-180, 180)]
        [double]$CenterLon,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('ebirdSightings')

        $DefaultProperty = @(
            'coords.lat',
            'coords.lon',
            'species.id',
            'species.commonName',
            'species.scientificName',
            'speciesId',
            'timestamp'
        )

        $VariableMap = @(
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 0; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() },
            @{ Parameter = 'SpeciesId'; Name = 'speciesId'; Variable = 'speciesId'; Type = 'ID!'; Level = 0 },
            @{ Name = 'center'; Variable = 'center'; Type = 'InputLocation!'; Level = 0; Fields = @{ CenterLat = 'lat'; CenterLon = 'lon' }; Required = @('lat', 'lon') }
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
            OperationName   = 'EbirdSightings'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
