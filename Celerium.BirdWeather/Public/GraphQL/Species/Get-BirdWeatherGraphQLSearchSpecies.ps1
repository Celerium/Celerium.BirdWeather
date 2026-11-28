function Get-BirdWeatherGraphQLSearchSpecies {
<#
    .SYNOPSIS
        Search for species by common or scientific name

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSearchSpecies cmdlet invokes the searchSpecies query of the BirdWeather GraphQL API

        Search for species by common or scientific name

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

    .PARAMETER Query
        Search query string

    .PARAMETER SearchLocale
        Locale code to use for search (ISO 639-1)

    .PARAMETER Classifications
        Array of species classifications to filter on (optional)

    .PARAMETER Limit
        Maximum number of results to return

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
        Get-BirdWeatherGraphQLSearchSpecies

        Returns the result of the searchSpecies query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSearchSpecies -Property 'alpha', 'alpha6'

        Only returns the defined properties

    .EXAMPLE
        Get-BirdWeatherGraphQLSearchSpecies -AllResults -MaxResults 100

        Returns up to 100 nodes by following the pagination cursor

    .NOTES
        GraphQL : Query.searchSpecies
        Returns : The nodes of the SpeciesConnection connection

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSearchSpecies.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSearchSpecies')]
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
        [string]$SearchLocale,

        [Parameter(Mandatory = $false)]
        [string[]]$Classifications,

        [Parameter(Mandatory = $false)]
        [int]$Limit,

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

        $Path = @('searchSpecies')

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
            @{ Parameter = 'Query'; Name = 'query'; Variable = 'query'; Type = 'String'; Level = 0 },
            @{ Parameter = 'SearchLocale'; Name = 'searchLocale'; Variable = 'searchLocale'; Type = 'String'; Level = 0 },
            @{ Parameter = 'Classifications'; Name = 'classifications'; Variable = 'classifications'; Type = '[String!]'; Level = 0 },
            @{ Parameter = 'Limit'; Name = 'limit'; Variable = 'limit'; Type = 'Int'; Level = 0 }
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
            OperationName   = 'SearchSpecies'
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
