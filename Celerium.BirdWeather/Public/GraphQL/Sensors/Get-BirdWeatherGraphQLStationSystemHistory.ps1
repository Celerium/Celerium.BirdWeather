function Get-BirdWeatherGraphQLStationSystemHistory {
<#
    .SYNOPSIS
        System info reading history

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStationSystemHistory cmdlet invokes the station.sensors.systemHistory query of the BirdWeather GraphQL API

        System info reading history

        By default the following properties are returned, use the Property parameter to select other properties:
        batteryVoltage, firmware, powerSource, sdAvailable, sdCapacity, timestamp,
        uploadingCompleted, uploadingTotal, usbVoltage, wifiRssi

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
        The properties (GraphQL fields) of the SystemReading to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        batteryVoltage, firmware, powerSource, sdAvailable, sdCapacity, timestamp,
        uploadingCompleted, uploadingTotal, usbVoltage, wifiRssi

    .PARAMETER AllResults
        Returns all nodes by following the pagination cursor
        When using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data including the pageInfo & totalCount

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSystemHistory -StationId '21934'

        Returns the result of the station.sensors.systemHistory query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSystemHistory -StationId '21934' -PeriodCount 7 -PeriodUnit 'day'

        Returns the result for the last 7 days

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSystemHistory -StationId '21934' -Property 'batteryVoltage', 'firmware'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSystemHistory -StationId '21934' -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.station.sensors.systemHistory
        Returns : The nodes of the SystemReadingConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationSystemHistory.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStationSystemHistory')]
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

        $Path = @('station', 'sensors', 'systemHistory')

        $DefaultProperty = @(
            'batteryVoltage',
            'firmware',
            'powerSource',
            'sdAvailable',
            'sdCapacity',
            'timestamp',
            'uploadingCompleted',
            'uploadingTotal',
            'usbVoltage',
            'wifiRssi'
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
            OperationName   = 'StationSystemHistory'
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
