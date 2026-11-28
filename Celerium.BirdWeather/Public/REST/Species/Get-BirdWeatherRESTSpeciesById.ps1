function Get-BirdWeatherRESTSpeciesById {
<#
    .SYNOPSIS
        Lookup Species Info

    .DESCRIPTION
        The Get-BirdWeatherRESTSpeciesById cmdlet invokes the GET method of the /species/{id} endpoint (Lookup Species Info)

    .PARAMETER Id
        Species ID.

        Valid range: 1 - 9223372036854775807

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTSpeciesById -Id 12297900660

        Returns the result of the /species/{id} endpoint

    .NOTES
        Endpoint : GET /species/{id}

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Species/Get-BirdWeatherRESTSpeciesById.html
#>

    [CmdletBinding()]
    [Alias('Get-BWRSpeciesById')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [ValidateNotNullOrEmpty()]
        [ValidateRange(1, 9223372036854775807)]
        [int64]$Id,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $ResourceUri = "/species/$([System.Uri]::EscapeDataString($Id))"
        $UriParameters = @{}
        $ResultProperty = 'species'

        $InvokeParams = @{
            Method          = 'GET'
            ResourceURI     = $ResourceUri
            UriFilter       = $UriParameters
            ResultProperty  = $ResultProperty
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-BirdWeatherRequest -Api REST @InvokeParams

    }

    end {}

}
