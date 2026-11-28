function Get-BirdWeatherGraphQLAllSpecies {
<#
    .SYNOPSIS
        Lookup multiple species by IDs

    .DESCRIPTION
        The Get-BirdWeatherGraphQLAllSpecies cmdlet invokes the allSpecies query of the BirdWeather GraphQL API

        Lookup multiple species by IDs

        By default the following properties are returned, use the Property parameter to select other properties:
        alpha, alpha6, birdweatherUrl, classification, color, commonName, ebirdCode, ebirdUrl, id,
        imageCredit, imageLicense, imageLicenseUrl, imageUrl, mlUrl, rangeUrl, scientificName,
        stationCount, thumbnailUrl, wikipediaUrl

    .PARAMETER After
        Returns the elements in the list that come after the specified cursor.

    .PARAMETER Before
        Returns the elements in the list that come before the specified cursor.

    .PARAMETER First
        Returns the first _n_ elements from the list.

    .PARAMETER Last
        Returns the last _n_ elements from the list.

    .PARAMETER Ids
        Array of species IDs

    .PARAMETER Property
        The properties (GraphQL fields) of the Species to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        alpha, alpha6, birdweatherUrl, classification, color, commonName, ebirdCode, ebirdUrl, id,
        imageCredit, imageLicense, imageLicenseUrl, imageUrl, mlUrl, rangeUrl, scientificName,
        stationCount, thumbnailUrl, wikipediaUrl

    .PARAMETER AllResults
        Returns all nodes by following the pagination cursor
        When using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)

    .PARAMETER MaxResults
        The maximum number of nodes that are returned when using AllResults
        By default all nodes are returned

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data including the pageInfo & totalCount

    .EXAMPLE
        Get-BirdWeatherGraphQLAllSpecies -Ids '123', '456'

        Returns the result of the allSpecies query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLAllSpecies -Ids '123', '456' -Property 'alpha', 'alpha6'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLAllSpecies -Ids '123', '456' -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.allSpecies
        Returns : The nodes of the SpeciesConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLAllSpecies.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGAllSpecies')]
    param (
        [Parameter(Mandatory = $false)]
        [string]$After,

        [Parameter(Mandatory = $false)]
        [string]$Before,

        [Parameter(Mandatory = $false)]
        [int]$First,

        [Parameter(Mandatory = $false)]
        [int]$Last,

        [Parameter(Mandatory = $true)]
        [string[]]$Ids,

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

        $Path = @('allSpecies')

        $DefaultProperty = @(
            'alpha',
            'alpha6',
            'birdweatherUrl',
            'classification',
            'color',
            'commonName',
            'ebirdCode',
            'ebirdUrl',
            'id',
            'imageCredit',
            'imageLicense',
            'imageLicenseUrl',
            'imageUrl',
            'mlUrl',
            'rangeUrl',
            'scientificName',
            'stationCount',
            'thumbnailUrl',
            'wikipediaUrl'
        )

        $VariableMap = @(
            @{ Parameter = 'After'; Name = 'after'; Variable = 'after'; Type = 'String'; Level = 0 },
            @{ Parameter = 'Before'; Name = 'before'; Variable = 'before'; Type = 'String'; Level = 0 },
            @{ Parameter = 'First'; Name = 'first'; Variable = 'first'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'Last'; Name = 'last'; Variable = 'last'; Type = 'Int'; Level = 0 },
            @{ Parameter = 'Ids'; Name = 'ids'; Variable = 'ids'; Type = '[ID!]!'; Level = 0 }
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
            OperationName   = 'AllSpecies'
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
