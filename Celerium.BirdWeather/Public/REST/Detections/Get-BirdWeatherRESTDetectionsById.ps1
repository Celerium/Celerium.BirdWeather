function Get-BirdWeatherRESTDetectionsById {
<#
    .SYNOPSIS
        Detection Info

    .DESCRIPTION
        The Get-BirdWeatherRESTDetectionsById cmdlet invokes the GET method of the /detections/{id} endpoint (Detection Info)

        Retrieves information for the detection with the given ID, regardless of which station recorded it. No authentication is required.

        The response is identical to the station-scoped endpoint above, including `behavior` and `shortlist` where available.

        Detections recorded before May 2025 are not served by this endpoint; request them through the station-scoped endpoint instead.

    .PARAMETER Id
        Detection ID

        Valid range: 1 - 9223372036854775807

    .PARAMETER Raw
        Returns the full API response (including the success flag) instead of only the results

    .EXAMPLE
        Get-BirdWeatherRESTDetectionsById -Id 12297900660

        Returns the result of the /detections/{id} endpoint

    .NOTES
        Endpoint : GET /detections/{id}

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/REST/Detections/Get-BirdWeatherRESTDetectionsById.html
#>

    [CmdletBinding()]
    [Alias('Get-BWRDetectionsById')]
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

        $ResourceUri = "/detections/$([System.Uri]::EscapeDataString($Id))"
        $UriParameters = @{}
        $ResultProperty = 'detection'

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
