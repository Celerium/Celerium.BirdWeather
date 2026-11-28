function Get-BirdWeatherGraphQLSpeciesTranslations {
<#
    .SYNOPSIS
        Get the translations of a species

    .DESCRIPTION
        The Get-BirdWeatherGraphQLSpeciesTranslations cmdlet invokes the species.translations query of the BirdWeather GraphQL API

        By default the following properties are returned, use the Property parameter to select other properties:
        commonName, locale, wikipediaSummary, wikipediaUrl

    .PARAMETER SpeciesId
        Species ID

    .PARAMETER Locale
        The Locale value of the species.translations query

    .PARAMETER Property
        The properties (GraphQL fields) of the SpeciesTranslation to return
        Nested properties are defined with a dot, such as species.commonName
        Default values:
        commonName, locale, wikipediaSummary, wikipediaUrl

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesTranslations -SpeciesId '123'

        Returns the result of the species.translations query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLSpeciesTranslations -SpeciesId '123' -Property 'commonName', 'locale'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.species.translations
        Returns : SpeciesTranslation

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesTranslations.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGSpeciesTranslations')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$SpeciesId,

        [Parameter(Mandatory = $false)]
        [string]$Locale,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('species', 'translations')

        $DefaultProperty = @(
            'commonName',
            'locale',
            'wikipediaSummary',
            'wikipediaUrl'
        )

        $VariableMap = @(
            @{ Parameter = 'SpeciesId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Parameter = 'Locale'; Name = 'locale'; Variable = 'locale'; Type = 'String'; Level = 1 }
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
            OperationName   = 'SpeciesTranslations'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
