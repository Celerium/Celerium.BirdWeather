function Get-BirdWeatherRESTUriParameter {
<#
    .SYNOPSIS
        Gets the query string or request body parameters from a public function

    .DESCRIPTION
        The Get-BirdWeatherRESTUriParameter cmdlet filters the bound parameters of a public
        function down to only the ones that are sent as query string parameters or as
        request body properties

        PowerShell common parameters, module switches (AllResults & Raw), and any
        parameter used elsewhere in the request (such as path parameters) are removed

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Exclude
        Names of parameters that are not sent

    .PARAMETER Include
        Names of the only parameters that are sent

        When defined, every other parameter is ignored

    .PARAMETER NameMap
        Hashtable that maps a PowerShell parameter name to the API parameter name

        Parameters that are not in the NameMap are sent to the API with the first letter in lower case
        Example: The SpeciesId parameter is sent as speciesId

    .EXAMPLE
        Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Exclude 'Token'

        Returns a hashtable of all bound parameters except common parameters & Token

    .EXAMPLE
        Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'CommonName', 'Lat'

        Returns a hashtable with only the CommonName & Lat parameters, sent as commonName & lat

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/Internal/Get-BirdWeatherRESTUriParameter.html
#>

    [CmdletBinding()]
    [Alias('Get-BWRUriParameter')]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [string[]]$Exclude = @(),

        [Parameter(Mandatory = $false)]
        [string[]]$Include,

        [Parameter(Mandatory = $false)]
        [hashtable]$NameMap = @{}
    )

    begin {

        $ExcludedParameters = @(
            'Debug', 'ErrorAction', 'ErrorVariable', 'InformationAction', 'InformationVariable', 'OutBuffer', 'OutVariable',
            'PipelineVariable', 'ProgressAction', 'Verbose', 'WarningAction', 'WarningVariable', 'WhatIf', 'Confirm',
            'AllResults', 'Raw'
        ) + $Exclude

    }

    process {

        $UriFilter = @{}

        foreach ($Key in $BoundParameter.Keys) {

            if ($ExcludedParameters -contains $Key) { continue }
            if ($Include -and $Include -notcontains $Key) { continue }

            $ApiName = if ($NameMap.ContainsKey($Key)) { $NameMap[$Key] } else { $Key.Substring(0,1).ToLowerInvariant() + $Key.Substring(1) }
            $UriFilter[$ApiName] = $BoundParameter[$Key]

        }

        return $UriFilter

    }

    end {}

}
