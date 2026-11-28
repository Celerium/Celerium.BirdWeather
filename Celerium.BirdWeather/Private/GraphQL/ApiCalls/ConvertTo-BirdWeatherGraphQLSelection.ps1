function ConvertTo-BirdWeatherGraphQLSelection {
<#
    .SYNOPSIS
        Converts a list of property paths into a GraphQL selection set

    .DESCRIPTION
        The ConvertTo-BirdWeatherGraphQLSelection cmdlet converts a list of property paths
        into the selection set that is used in a GraphQL query

        Nested properties are defined with a dot, such as species.commonName
        The first letter of every property name is converted to lower case so that the
        PascalCase names, such as CommonName, can be used

        The names are validated so that only valid GraphQL names are used in the query
        This is an internal helper function that is used by all public functions

    .PARAMETER Property
        The property paths to select
        Multiple values can be separated with a comma

    .PARAMETER Default
        The property paths that are used when the Property parameter is not defined

    .EXAMPLE
        ConvertTo-BirdWeatherGraphQLSelection -Property 'id', 'Species.CommonName', 'species.scientificName'

        Returns 'id species { commonName scientificName }'

    .EXAMPLE
        ConvertTo-BirdWeatherGraphQLSelection -Default 'id', 'name'

        Returns 'id name'

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherGraphQLSelection.html
#>

    [CmdletBinding()]
    [Alias('ConvertTo-BWGSelection')]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $true)]
        [string[]]$Default
    )

    begin {

        # A tree of nodes is used instead of dictionaries because a dictionary treats a field named count as the Count property
        function ConvertTo-SelectionText {
            param ([System.Collections.Generic.List[object]]$Nodes)

            $Items = foreach ($Node in $Nodes) {
                if ($Node.Children.Count -gt 0) { "$($Node.Name) { $(ConvertTo-SelectionText -Nodes $Node.Children) }" }
                else { $Node.Name }
            }

            return ($Items -join ' ')
        }

    }

    process {

        $Paths = @(if ($Property) { $Property } else { $Default }) | ForEach-Object { $_ -split '[,\s]+' } | Where-Object { $_ }

        $Tree = [System.Collections.Generic.List[object]]::new()

        foreach ($Path in $Paths) {

            $Current = $Tree

            foreach ($Segment in ($Path -split '\.')) {

                if ($Segment -notmatch '^[_A-Za-z][_0-9A-Za-z]*$') {
                    throw "The property [ $Path ] is not valid, only letters, numbers, underscores, & dots can be used"
                }

                $Name = $Segment.Substring(0, 1).ToLowerInvariant() + $Segment.Substring(1)

                $Child = $Current | Where-Object { $_.Name -ceq $Name } | Select-Object -First 1
                if (-not $Child) {
                    $Child = [PSCustomObject]@{ Name = $Name; Children = [System.Collections.Generic.List[object]]::new() }
                    $Current.Add($Child)
                }

                $Current = $Child.Children

            }

        }

        return (ConvertTo-SelectionText -Nodes $Tree)

    }

    end {}

}
