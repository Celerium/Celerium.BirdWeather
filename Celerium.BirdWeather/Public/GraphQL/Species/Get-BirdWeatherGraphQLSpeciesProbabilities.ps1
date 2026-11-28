function Get-BirdWeatherGraphQLSpeciesProbabilities {
<#
    .SYNOPSIS
        Get the probabilities of a species

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesProbabilities cmdlet invokes the species.probabilities query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        locations.coords.lat, locations.coords.lon, locations.probabilities, precision

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER Model
        Model to use for probabilities

        Allowed values:
        'BIRDNET', 'FOGLEMAN', 'INATURALIST', 'BIRDWEATHER'

    .PARAMETER NorthEastLat
        North-east bounding box coordinates - Latitude

    .PARAMETER NorthEastLon
        North-east bounding box coordinates - Longitude

    .PARAMETER SouthWestLat
        South-west bounding box coordinates - Latitude

    .PARAMETER SouthWestLon
        South-west bounding box coordinates - Longitude

    .PARAMETER Property
        The properties (GraphQL fields) of the SpeciesProbabilities to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        locations.coords.lat, locations.coords.lon, locations.probabilities, precision

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesProbabilities -SpeciesId '123' -Model 'BIRDNET'

        Returns the result of the species.probabilities query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesProbabilities -SpeciesId '123' -Model 'BIRDNET' -Property 'locations.coords.lat', 'locations.coords.lon'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species.probabilities
        Returns : SpeciesProbabilities

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesProbabilities.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesProbabilities')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [ValidateSet('BIRDNET', 'FOGLEMAN', 'INATURALIST', 'BIRDWEATHER')]
        [string]$Model,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-90, 90)]
        [double]$NorthEastLat,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-180, 180)]
        [double]$NorthEastLon,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-90, 90)]
        [double]$SouthWestLat,

        [Parameter(Mandatory = $false)]
        [ValidateRange(-180, 180)]
        [double]$SouthWestLon,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('species', 'probabilities')

        $DefaultProperty = @(
            'locations.coords.lat',
            'locations.coords.lon',
            'locations.probabilities',
            'precision'
        )

        $VariableMap = @(
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Parameter = 'Model'; Name = 'model'; Variable = 'model'; Type = 'ProbabilityModel!'; Level = 1 },
            @{ Name = 'ne'; Variable = 'ne'; Type = 'InputLocation'; Level = 1; Fields = @{ NorthEastLat = 'lat'; NorthEastLon = 'lon' }; Required = @('lat', 'lon') },
            @{ Name = 'sw'; Variable = 'sw'; Type = 'InputLocation'; Level = 1; Fields = @{ SouthWestLat = 'lat'; SouthWestLon = 'lon' }; Required = @('lat', 'lon') }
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
            OperationName   = 'SpeciesProbabilities'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
