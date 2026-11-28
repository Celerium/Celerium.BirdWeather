function Get-BirdWeatherGraphQLSpeciesTopDetections {
<#
    .SYNOPSIS
        List top detection for each station the species was detected at

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesTopDetections cmdlet invokes the species.topDetections query of the BirdWeather GraphQL API

        List top detection for each station the species was detected at

        By default the following properties are returned, use the Property parameter to select other properties:
        behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
        eclipse, id, mode, probability, ref, score, species.id, species.commonName,
        species.scientificName, speciesId, station.id, station.name, timestamp

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER After
        Returns the elements in the list that come after the specified cursor.

    .PARAMETER Before
        Returns the elements in the list that come before the specified cursor.

    .PARAMETER First
        Returns the first _n_ elements from the list.

    .PARAMETER Last
        Returns the last _n_ elements from the list.

    .PARAMETER HasSoundscape
        Only return detections whose clip is still available (drops rows whose top clip was purged with no playable fallback)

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
        Get-BirdWeatherGraphQLSpeciesTopDetections -SpeciesId '123'

        Returns the result of the species.topDetections query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesTopDetections -SpeciesId '123' -Property 'behavior', 'behaviorCode'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesTopDetections -SpeciesId '123' -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.species.topDetections
        Returns : The nodes of the SpeciesTopDetectionsConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesTopDetections.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesTopDetections')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [string]$After,

        [Parameter(Mandatory = $false)]
        [string]$Before,

        [Parameter(Mandatory = $false)]
        [int]$First,

        [Parameter(Mandatory = $false)]
        [int]$Last,

        [Parameter(Mandatory = $false)]
        [bool]$HasSoundscape,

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

        $Path = @('species', 'topDetections')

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
            @{ Parameter = 'After'; Name = 'after'; Variable = 'after'; Type = 'String'; Level = 1 },
            @{ Parameter = 'Before'; Name = 'before'; Variable = 'before'; Type = 'String'; Level = 1 },
            @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 1 },
            @{ Parameter = 'Last'; Name = 'last'; Variable = 'last'; Type = 'Int'; Level = 1 },
            @{ Parameter = 'HasSoundscape'; Name = 'hasSoundscape'; Variable = 'hasSoundscape'; Type = 'Boolean'; Level = 1 }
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
            OperationName   = 'SpeciesTopDetections'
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
