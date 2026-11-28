function ConvertTo-BirdWeatherGraphQLQuery {
<#
    .SYNOPSIS
        Builds a GraphQL document from a field path

    .DESCRIPTION
        The ConvertTo-BirdWeatherGraphQLQuery cmdlet builds the GraphQL document that is sent to the
        BirdWeather GraphQL API

        The path is the list of fields that are nested in each other, such as station & detections. The
        variables are placed on the field of their level & declared on the operation. The selection
        is used for the last field of the path

        Connection fields return the nodes, the page information, & the total count
        This is an internal helper function that is used by the request function

    .PARAMETER Path
        The names of the nested fields, such as 'station', 'detections'

    .PARAMETER Variable
        The variables that were created by Get-BirdWeatherGraphQLVariable

    .PARAMETER Selection
        The selection set of the last field, such as 'id name'

    .PARAMETER Connection
        The last field is a GraphQL connection, the selection is used for the nodes

    .PARAMETER OperationType
        The type of the operation
        Allowed values:
        'Query', 'Mutation'

    .PARAMETER OperationName
        The name of the operation

    .EXAMPLE
        ConvertTo-BirdWeatherGraphQLQuery -Path 'station' -Selection 'id name'

        Returns 'query Station { station { id name } }'

    .EXAMPLE
        ConvertTo-BirdWeatherGraphQLQuery -Path 'stations' -Selection 'id' -Connection

        Returns the query with the nodes, pageInfo, & totalCount of the stations connection

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherGraphQLQuery.html
#>

    [CmdletBinding()]
    [Alias('ConvertTo-BWGQuery')]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string[]]$Path,

        [Parameter(Mandatory = $false)]
        [object[]]$Variable = @(),

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Selection,

        [Parameter(Mandatory = $false)]
        [switch]$Connection,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Query', 'Mutation')]
        [string]$OperationType = 'Query',

        [Parameter(Mandatory = $false)]
        [string]$OperationName
    )

    begin {}

    process {

        foreach ($Name in $Path) {
            if ($Name -notmatch '^[_A-Za-z][_0-9A-Za-z]*$') { throw "The field name [ $Name ] is not valid" }
        }

        if (-not $OperationName) {
            $OperationName = ($Path | ForEach-Object { $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) }) -join ''
        }
        if ($OperationName -notmatch '^[_A-Za-z][_0-9A-Za-z]*$') { throw "The operation name [ $OperationName ] is not valid" }

        $Body = if ($Connection) { "nodes { $Selection } pageInfo { hasNextPage endCursor } totalCount" } else { $Selection }

        # The query is built from the inside out so that every field can use its own arguments
        for ($Level = $Path.Count - 1; $Level -ge 0; $Level--) {

            $Arguments = @($Variable | Where-Object { $_.Level -eq $Level } | ForEach-Object { "$($_.Name): `$$($_.Variable)" })
            $FieldText = if ($Arguments.Count -gt 0) { "$($Path[$Level])($($Arguments -join ', '))" } else { $Path[$Level] }

            $Body = "$FieldText { $Body }"

        }

        $Declarations = @($Variable | ForEach-Object { "`$$($_.Variable): $($_.Type)" })
        $Header = if ($Declarations.Count -gt 0) { "$($OperationType.ToLowerInvariant()) $OperationName($($Declarations -join ', '))" } else { "$($OperationType.ToLowerInvariant()) $OperationName" }

        return "$Header { $Body }"

    }

    end {}

}
