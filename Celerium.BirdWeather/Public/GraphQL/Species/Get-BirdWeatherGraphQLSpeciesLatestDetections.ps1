function Get-BirdWeatherGraphQLSpeciesLatestDetections {
<#
    .SYNOPSIS
        Most recent valid detection per station (one per station), newest first

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesLatestDetections cmdlet invokes the species.latestDetections query of the BirdWeather GraphQL API

        Most recent valid detection per station (one per station), newest first

        By default the following properties are returned, use the Property parameter to select other properties:
        behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
        eclipse, id, mode, probability, ref, score, species.id, species.commonName,
        species.scientificName, speciesId, station.id, station.name, timestamp

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER Limit
        Maximum number of stations to return (default 20, max 50)

    .PARAMETER Property
        The properties (GraphQL fields) of the Detection to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
        eclipse, id, mode, probability, ref, score, species.id, species.commonName,
        species.scientificName, speciesId, station.id, station.name, timestamp

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesLatestDetections -SpeciesId '123'

        Returns the result of the species.latestDetections query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesLatestDetections -SpeciesId '123' -Property 'behavior', 'behaviorCode'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species.latestDetections
        Returns : Detection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesLatestDetections.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesLatestDetections')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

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

        $Path = @('species', 'latestDetections')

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
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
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
            OperationName   = 'SpeciesLatestDetections'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
