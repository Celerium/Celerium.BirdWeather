function Get-BirdWeatherGraphQLSpecies {
<#
    .SYNOPSIS
        Fetch species by ID or exact scientific name

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpecies cmdlet invokes the species query of the BirdWeather GraphQL API

        Fetch species by ID or exact scientific name

        By default the following properties are returned, use the Property parameter to select other properties:
        alpha, alpha6, birdweatherUrl, classification, color, commonName, ebirdCode, ebirdUrl, id,
        imageCredit, imageLicense, imageLicenseUrl, imageUrl, mlUrl, rangeUrl, scientificName,
        stationCount, thumbnailUrl, wikipediaUrl

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER ScientificName
        Species scientific name

    .PARAMETER Property
        The properties (GraphQL fields) of the Species to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        alpha, alpha6, birdweatherUrl, classification, color, commonName, ebirdCode, ebirdUrl, id,
        imageCredit, imageLicense, imageLicenseUrl, imageUrl, mlUrl, rangeUrl, scientificName,
        stationCount, thumbnailUrl, wikipediaUrl

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpecies -SpeciesId '123'

        Returns the result of the species query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpecies -SpeciesId '123' -Property 'alpha', 'alpha6'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species
        Returns : Species

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpecies.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ById')]
    [Alias('Get-BWGSpecies')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $true, ParameterSetName = 'ByScientificName')]
        [ValidateNotNullOrEmpty()]
        [string]$ScientificName,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('species')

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
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID'; Level = 0 },
            @{ Parameter = 'ScientificName'; Name = 'scientificName'; Variable = 'scientificName'; Type = 'String'; Level = 0 }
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
            OperationName   = 'Species'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
