function Get-BirdWeatherGraphQLVariable {
<#
    .SYNOPSIS
        Gets the GraphQL variables from the parameters of a public function

    .DESCRIPTION
        The Get-BirdWeatherGraphQLVariable cmdlet converts the bound parameters of a public
        function into the GraphQL variables that are sent with a query

        Only the parameters that are bound & are in the map are used. Parameters that
        are part of a GraphQL input object, such as PeriodCount & PeriodUnit, are combined into
        one input object variable. A date is converted to the ISO 8601 format

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Map
        The list of variable definitions of the calling function
        Every definition is a hashtable with the following keys:
            Parameter   - The PowerShell parameter name (not used by input objects)
            Name        - The name of the GraphQL argument
            Variable    - The name of the GraphQL variable
            Type        - The GraphQL type, such as Int, ID!, or InputDuration
            Level       - The position in the field path that the argument belongs to
            Fields      - Input objects only, hashtable that maps the PowerShell parameter name to the GraphQL input field name
            Required    - Input objects only, the GraphQL input fields that are required when the object is used

    .EXAMPLE
        Get-BirdWeatherGraphQLVariable -BoundParameter $PSBoundParameters -Map $VariableMap

        Returns the variables for the bound parameters

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Get-BirdWeatherGraphQLVariable.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGVariable')]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [hashtable[]]$Map
    )

    begin {

        function ConvertTo-VariableValue {
            param ($Value)

            if ($Value -is [datetime]) {
                # Midnight is sent as a date, anything else is sent as a date-time
                if ($Value.TimeOfDay.Ticks -eq 0) { return $Value.ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture) }
                return $Value.ToString('yyyy-MM-ddTHH:mm:ssK', [System.Globalization.CultureInfo]::InvariantCulture)
            }

            if ($Value -is [System.Array]) { return , @($Value | ForEach-Object { ConvertTo-VariableValue -Value $_ }) }

            return $Value
        }

    }

    process {

        $Variables = [System.Collections.Generic.List[object]]::new()

        foreach ($Definition in $Map) {

            if ($Definition.ContainsKey('Fields')) {

                $InputObject = [ordered]@{}
                $Missing = [System.Collections.Generic.List[string]]::new()

                foreach ($ParameterName in $Definition.Fields.Keys) {
                    if ($BoundParameter.ContainsKey($ParameterName)) { $InputObject[$Definition.Fields[$ParameterName]] = ConvertTo-VariableValue -Value $BoundParameter[$ParameterName] }
                }

                if ($InputObject.Count -eq 0) { continue }

                foreach ($ParameterName in $Definition.Fields.Keys) {
                    if ($Definition.Required -contains $Definition.Fields[$ParameterName] -and -not $InputObject.Contains($Definition.Fields[$ParameterName])) { $Missing.Add($ParameterName) }
                }

                if ($Missing.Count -gt 0) {
                    throw "The parameter(s) [ $($Missing -join ', ') ] are required when [ $(@($Definition.Fields.Keys | Where-Object { $BoundParameter.ContainsKey($_) }) -join ', ') ] is used"
                }

                $Value = $InputObject

            }
            else {

                if (-not $BoundParameter.ContainsKey($Definition.Parameter)) { continue }
                $Value = ConvertTo-VariableValue -Value $BoundParameter[$Definition.Parameter]

            }

            $Variables.Add([PSCustomObject]@{
                Variable    = $Definition.Variable
                Name        = $Definition.Name
                Type        = $Definition.Type
                Level       = [int]$Definition.Level
                Value       = $Value
            })

        }

        return $Variables.ToArray()

    }

    end {}

}
