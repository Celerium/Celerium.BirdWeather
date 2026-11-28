function Get-BirdWeatherGraphQLStation {
<#
    .SYNOPSIS
        Get the station

    .DESCRIPTION
        The Get-BirdWeatherGraphQLStation cmdlet invokes the station query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
        edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
        locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
        portableDetections, source, state, timezone, type, videoUrl

    .PARAMETER StationId
        Station ID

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
        Get-BirdWeatherGraphQLStation -StationId '21934'

        Returns the result of the station query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStation -StationId '21934' -Property 'audioUrl', 'continent'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.station
        Returns : Station

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStation.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStation')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$StationId,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('station')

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
            @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 }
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
            OperationName   = 'Station'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
