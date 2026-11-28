function Get-BirdWeatherGraphQLStationLightHistory {
<#
    .SYNOPSIS
        Light sensor data reading history

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStationLightHistory cmdlet invokes the station.sensors.lightHistory query of the BirdWeather GraphQL API

        Light sensor data reading history

        By default the following properties are returned, use the Property parameter to select other properties:
        clear, f1, f2, f3, f4, f5, f6, f7, f8, nir, timestamp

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
        The properties (GraphQL fields) of the LightReading to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        clear, f1, f2, f3, f4, f5, f6, f7, f8, nir, timestamp

    .PARAMETER AllResults
        Returns all nodes by following the pagination cursor
        When using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data including the pageInfo & totalCount

    .EXAMPLE
        Get-BirdWeatherGraphQLStationLightHistory -StationId '21934'

        Returns the result of the station.sensors.lightHistory query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStationLightHistory -StationId '21934' -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLStationLightHistory -StationId '21934' -Property 'clear', 'f1'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLStationLightHistory -StationId '21934' -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.station.sensors.lightHistory
        Returns : The nodes of the LightReadingConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationLightHistory.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStationLightHistory')]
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

        $Path = @('station', 'sensors', 'lightHistory')

        $DefaultProperty = @(
            'clear',
            'f1',
            'f2',
            'f3',
            'f4',
            'f5',
            'f6',
            'f7',
            'f8',
            'nir',
            'timestamp'
        )

        $VariableMap = @(
            @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Parameter = 'After'; Name = 'after'; Variable = 'after'; Type = 'String'; Level = 2 },
            @{ Parameter = 'Before'; Name = 'before'; Variable = 'before'; Type = 'String'; Level = 2 },
            @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 2 },
            @{ Parameter = 'Last'; Name = 'last'; Variable = 'last'; Type = 'Int'; Level = 2 },
            @{ Name = 'period'; Variable = 'period'; Type = 'InputDuration'; Level = 2; Fields = @{ PeriodCount = 'count'; PeriodUnit = 'unit'; PeriodFrom = 'from'; PeriodTo = 'to'; PeriodTimezone = 'timezone' }; Required = @() }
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
            OperationName   = 'StationLightHistory'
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
