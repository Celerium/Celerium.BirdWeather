function New-BirdWeatherRESTSpeciesLookup {
<#
    .SYNOPSIS
        Lookup Multiple Species

    .DESCRIPTION
        The New-BirdWeatherRESTSpeciesLookup cmdlet invokes the POST method of the /species/lookup endpoint (Lookup Multiple Species)

    .PARAMETER Species
        Array of BirdNET identifiers (Scientific Name_Common Name) to look up.

    .PARAMETER Fields
        Array of species fields to include. Leave blank to include all.

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        New-BirdWeatherRESTSpeciesLookup -WhatIf

        Shows the POST request to the /species/lookup endpoint without sending it

    .NOTES
        Endpoint : POST /species/lookup

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Species/New-BirdWeatherRESTSpeciesLookup.html
#>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'None')]
    [Alias('New-BWRSpeciesLookup')]
    param (
        [Parameter(Mandatory = $false)]
        [string[]]$Species,

        [Parameter(Mandatory = $false)]
        [string[]]$Fields,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $HasData = $false
        $RequestData = $null

        $ResourceUri = '/species/lookup'
        $UriParameters = @{}
        $HasData = $true
        $RequestData = Get-BirdWeatherRESTUriParameter -BoundParameter $PSBoundParameters -Include 'Species', 'Fields'
        $ResultProperty = 'species'

        $InvokeParams = @{
            Method          = 'POST'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            Raw             = $Raw
        }
        if ($HasData) { $InvokeParams.Data = $RequestData }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        if ($PSCmdlet.ShouldProcess($ResourceUri, "$FunctionName (POST)")) {
            return Invoke-BirdWeatherRequest -Api REST @InvokeParams
        }

    }

    end {}

}
