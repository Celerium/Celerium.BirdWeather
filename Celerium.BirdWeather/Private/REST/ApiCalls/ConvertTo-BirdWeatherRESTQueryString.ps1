function ConvertTo-BirdWeatherRESTQueryString {
<#
    .SYNOPSIS
        Converts uri filter parameters into a query string

    .DESCRIPTION
        The ConvertTo-BirdWeatherRESTQueryString cmdlet converts & formats a hashtable
        of parameters into a url encoded query string that is later appended to
        the resource uri of an API call

        This is an internal helper function that is used by Invoke-BirdWeatherRESTRequest

        Conversion rules:
            - $null values are skipped
            - Arrays are sent as comma separated lists
            - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ (ISO 8601)
            - Booleans are sent as lowercase true\false
            - Hashtables & objects are sent as compressed JSON

    .PARAMETER UriFilter
        Hashtable of query string parameters

    .PARAMETER MultiValueParameter
        Defines the names of the UriFilter keys that must be sent as repeated
        key\value pairs instead of a comma separated list

    .EXAMPLE
        ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ limit = 10; classification = 'bat','mammal' }

        Returns 'classification=bat,mammal&limit=10'

    .EXAMPLE
        ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ classification = 'bat','mammal' } -MultiValueParameter 'classification'

        Returns 'classification=bat&classification=mammal'

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherRESTQueryString.html
#>

    [CmdletBinding()]
    [Alias('ConvertTo-BWRQueryString')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [hashtable]$UriFilter,

        [Parameter(Mandatory = $false)]
        [string[]]$MultiValueParameter
    )

    begin {

        function ConvertTo-QueryValue {
            param ($Value)

            if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }

            if ($Value -is [datetime]) {
                return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture)
            }

            if ($Value -is [System.Collections.IDictionary] -or $Value -is [System.Management.Automation.PSCustomObject]) {
                return (ConvertTo-Json -InputObject $Value -Compress -Depth 10)
            }

            return [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
        }

    }

    process {

        if (-not $UriFilter -or $UriFilter.Count -eq 0) { return '' }

        $Pairs = foreach ($Key in ($UriFilter.Keys | Sort-Object)) {

            $Value = $UriFilter[$Key]
            if ($null -eq $Value) { continue }

            $EncodedKey = [System.Uri]::EscapeDataString($Key)

            if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string] -and $Value -isnot [System.Collections.IDictionary]) {

                $Items = @($Value | Where-Object { $null -ne $_ } | ForEach-Object { [System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $_) ) })
                if ($Items.Count -eq 0) { continue }

                if ($MultiValueParameter -contains $Key) { foreach ($Item in $Items) { "$EncodedKey=$Item" } }
                else { "$EncodedKey=$($Items -join ',')" }

            }
            else {
                "$EncodedKey=$([System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $Value) ))"
            }

        }

        return ($Pairs -join '&')

    }

    end {}

}
