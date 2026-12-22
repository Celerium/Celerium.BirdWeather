<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for every generated public function

.DESCRIPTION
    Pester tests that verify every endpoint in the endpoints.csv file has a public function
    and that each function calls the expected endpoint with the expected method

    Invoke-BirdWeatherRequest is mocked in every test, & Invoke-WebRequest is mocked to throw, so
    no real API calls are ever made

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.BirdWeather',

    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory=$true)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget
)

BeforeDiscovery {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName    = (Get-Item -Path $PSCommandPath).Name

    $EndpointData       = Get-TestEndpointData -Api REST
    $Implemented        = $EndpointData.Implemented

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    Mock Invoke-BirdWeatherRequest -ModuleName $ModuleName { }
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

    $ModulePath         = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData       = Get-TestEndpointData -Api REST
    $SpecPath           = Get-TestSpecPath
    $Spec               = if ($SpecPath) { Get-Content -Path $SpecPath -Raw | ConvertFrom-Json } else { $null }

    $UtcDate            = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
    $UploadFile         = Join-Path -Path (Get-TestRootPath) -ChildPath 'LICENSE'

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    Context "[ endpoints.csv ] tracking" {

        It "Has a function for every endpoint" {
            $EndpointData.NotImplemented.Count | Should -Be 0
            $EndpointData.Implemented.Count | Should -Be 12
            @($EndpointData.Implemented.FunctionName | Select-Object -Unique).Count | Should -Be 10
        }

        It "Tracks every endpoint of the spec" {
            if (-not $Spec) { Set-ItResult -Skipped -Because 'the spec was not found in the docs folder'; return }

            $Expected = foreach ($Path in $Spec.paths.PSObject.Properties) { foreach ($Method in $Path.Value.PSObject.Properties.Name) { if ($Method -in 'get', 'post', 'put', 'patch', 'delete', 'head') { "$($Method.ToUpper()) $($Path.Name)" } } }
            $Tracked  = $EndpointData.ApiRows | ForEach-Object { "$($_.Method) $($_.EndpointUri)" }
            @($Expected | Sort-Object) | Should -Be @($Tracked | Sort-Object)
        }

        It "Tracks only the GET & POST methods" {
            @($EndpointData.Implemented.HttpMethod | Select-Object -Unique | Sort-Object) | Should -Be @('GET', 'POST')
        }

        It "Combines a list endpoint & its single item endpoint into one function" {
            $Combined = @($EndpointData.Implemented | Group-Object { $_.FunctionName } | Where-Object { $_.Count -gt 1 })
            $Combined.Count | Should -Be 2
            $Combined.Name | Should -Contain 'Get-BirdWeatherRESTStationDetections'
            $Combined.Name | Should -Contain 'Get-BirdWeatherRESTStationSoundscapes'
        }

        It "Tracks the single item endpoints with the ById parameter set" {
            $ById = @($EndpointData.Implemented | Where-Object { $_.ParameterSet -eq 'ById' })
            $ById.Count | Should -Be 2
            $ById.EndpointUri | Should -Contain '/stations/{token}/detections/{id}'
            $ById.EndpointUri | Should -Contain '/stations/{token}/soundscapes/{id}'
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            foreach ($Function in ($EndpointData.Implemented.FunctionName | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            $Tracked = $EndpointData.Implemented.FunctionName
            # The functions of the GraphQL API are tracked in the same file
            $Tracked = @($EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function } | ForEach-Object { $_.Function })
            $Other = @((Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked })
            $Other.Count | Should -Be 20
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Marks the write endpoints" {
            @($EndpointData.Implemented | Where-Object { $_.IsWrite }).Count | Should -Be 4
            @($EndpointData.Rows | Where-Object { $_.Notes -like '*Write*' }).Count | Should -Be 3
        }

        It "Treats the POST endpoint that only reads data as a write function" {
            $Row = $EndpointData.Rows | Where-Object { $_.EndpointUri -eq '/species/lookup' }
            $Row.Method | Should -Be 'POST'
            $Row.Function | Should -BeLike 'New-*'
            $Row.Notes | Should -BeLike '*Lookup only*'
        }

        It "Notes the endpoint that uploads a file" {
            $Row = $EndpointData.Rows | Where-Object { $_.Notes -like '*Uploads a file*' }
            $Row.Function | Should -Be 'New-BirdWeatherRESTStationSoundscapes'
            $Row.Method | Should -Be 'POST'
        }

        It "Uses Get- for GET, New- for POST, Set- for PUT\PATCH, & Remove- for DELETE" {
            $Bad = $EndpointData.ApiRows | Where-Object { $_.Function -and -not (
                ($_.Method -eq 'GET' -and $_.Function -like 'Get-*') -or
                ($_.Method -eq 'POST' -and $_.Function -like 'New-*') -or
                ($_.Method -in 'PUT', 'PATCH' -and $_.Function -like 'Set-*') -or
                ($_.Method -eq 'DELETE' -and $_.Function -like 'Remove-*')
            ) }
            $Bad | Should -BeNullOrEmpty
        }

    }

    Context "[ <functionName> ] <httpMethod> <endpointUri>" -ForEach $Implemented {

        It "[ <functionName> ] is exported by the module" {
            Get-Command -Name $FunctionName -Module $ModuleName -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "[ <functionName> ] calls the endpoint with the expected request" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            # Only the {token} placeholder stays in the resource uri, it is replaced by Invoke-BirdWeatherRESTRequest
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $HttpMethod -and $ResourceURI -match $PathPattern -and ($ResourceURI -replace '\{token\}', '') -notmatch '[{}]' -and (($ResourceURI -match '\{token\}') -eq $HasToken)
            }
        }

        It "[ <functionName> ] sends every query or body parameter" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -All
            if ($IsWrite) { $Parameters.Confirm = $false }

            # The token, path parameters, & the uploaded file are not part of the query string or body
            $Expected = @($Parameters.Keys | Where-Object { $_ -notin 'Token', 'Id', 'Path', 'Confirm' }).Count

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ($UriFilter.Count + $(if ($Data) { $Data.Count } else { 0 })) -eq $Expected
            }
        }

        It "[ <functionName> ] passes the -Token parameter on" -Skip:(-not $HasToken) {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet
            $Parameters.Token = 'a/b c'
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Token -ceq 'a/b c' -and $ResourceURI -match '\{token\}' -and $ResourceURI -notmatch 'a/b c|a%2Fb'
            }
        }

        It "[ <functionName> ] does not pass a token when none is defined" -Skip:(-not $HasToken) {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet
            if ($IsWrite) { $Parameters.Confirm = $false }

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $Token }
        }

        It "[ <functionName> ] has no token parameter when the endpoint has no token" -Skip:$HasToken {
            (Get-Command -Name $FunctionName -Module $ModuleName).Parameters.Keys | Should -Not -Contain 'Token'
        }

        It "[ <functionName> ] does not send anything with -WhatIf" -Skip:(-not $IsWrite) {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet

            & $FunctionName @Parameters -WhatIf > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "[ <functionName> ] has the expected confirmation impact" {
            $Binding = (Get-Command -Name $FunctionName -Module $ModuleName).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
            if (-not $IsWrite)      { $Binding.SupportsShouldProcess | Should -BeFalse }
            elseif ($IsLookup)      { $Binding.SupportsShouldProcess | Should -BeTrue; $Binding.ConfirmImpact | Should -Be 'None' }
            else                    { $Binding.SupportsShouldProcess | Should -BeTrue; $Binding.ConfirmImpact | Should -Be 'High' }
        }

    }

    Context "[ $ModuleName ] behavior" {

        It "Passes -Raw to the request" {
            Get-BirdWeatherRESTStationStats -Raw > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Raw -eq $true }
        }

        It "Does not return the full response by default" {
            Get-BirdWeatherRESTStationStats > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Raw -eq $false }
        }

        It "Passes the result property to the request" -ForEach @(
            @{ Name = 'Get-BirdWeatherRESTStationStats';                Arguments = @{};                                                    Property = $null }
            @{ Name = 'Get-BirdWeatherRESTStationSpecies';              Arguments = @{};                                                    Property = 'species' }
            @{ Name = 'Get-BirdWeatherRESTStationDetections';           Arguments = @{};                                                    Property = 'detections' }
            @{ Name = 'Get-BirdWeatherRESTStationDetections';           Arguments = @{ Id = 1 };                                            Property = 'detection' }
            @{ Name = 'Get-BirdWeatherRESTDetectionsById';              Arguments = @{ Id = 1 };                                            Property = 'detection' }
            @{ Name = 'Get-BirdWeatherRESTStationSoundscapes';          Arguments = @{};                                                    Property = 'soundscapes' }
            @{ Name = 'Get-BirdWeatherRESTStationSoundscapes';          Arguments = @{ Id = 1 };                                            Property = 'soundscape' }
            @{ Name = 'Get-BirdWeatherRESTSpeciesById';                 Arguments = @{ Id = 1 };                                            Property = 'species' }
            @{ Name = 'New-BirdWeatherRESTSpeciesLookup';               Arguments = @{ Confirm = $false };                                  Property = 'species' }
            @{ Name = 'New-BirdWeatherRESTStationConfig';               Arguments = @{ Confirm = $false };                                  Property = 'station' }
        ) {
            & $Name @Arguments > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResultProperty -eq $Property -or (-not $ResultProperty -and -not $Property) }
        }

        It "Passes -AllResults to the request with <ExpectedPagination> pagination & a limit of 100" -ForEach @(
            @{ Name = 'Get-BirdWeatherRESTStationDetections';   ExpectedPagination = 'Cursor' }
            @{ Name = 'Get-BirdWeatherRESTStationSoundscapes';  ExpectedPagination = 'Cursor' }
            @{ Name = 'Get-BirdWeatherRESTStationSpecies';      ExpectedPagination = 'Page' }
        ) {
            & $Name -AllResults > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $AllResults -eq $true -and $Pagination -eq $ExpectedPagination -and $UriFilter['limit'] -eq 100
            }
        }

        It "Keeps a user defined limit with -AllResults" {
            Get-BirdWeatherRESTStationDetections -AllResults -Limit 50 > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $AllResults -eq $true -and $UriFilter['limit'] -eq 50 }
        }

        It "Does not send a limit or page through the results without -AllResults" {
            Get-BirdWeatherRESTStationSpecies > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $AllResults -eq $false -and $UriFilter.Count -eq 0
            }
        }

        It "Does not page the endpoints that return a single result" {
            Get-BirdWeatherRESTStationStats > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $Pagination -and -not $AllResults }
        }

        It "Sends the query parameters to the API with their API names" {
            Get-BirdWeatherRESTStationDetections -Limit 3 -Cursor 99 -SpeciesId 120 -Query 'chick' -Locale 'en' -Mode 'live' -Shortlist $true > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $UriFilter.Count -eq 7 -and $UriFilter['limit'] -eq 3 -and $UriFilter['cursor'] -eq 99 -and $UriFilter['speciesId'] -eq 120 -and
                $UriFilter['query'] -eq 'chick' -and $UriFilter['locale'] -eq 'en' -and $UriFilter['mode'] -eq 'live' -and $UriFilter['shortlist'] -eq $true
            }
        }

        It "Does not send the token, id, or switches in the query string" {
            Get-BirdWeatherRESTStationSoundscapes -Token 'abc' -Limit 5 -AllResults -Raw > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                @($UriFilter.Keys | Sort-Object) -join ',' -eq 'limit'
            }
        }

        It "Sends typed dates in the query string as dates" {
            Get-BirdWeatherRESTStationDetections -From $UtcDate -To $UtcDate.AddDays(1) > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $UriFilter['from'] -is [datetime] -and $UriFilter['to'] -is [datetime] -and $UriFilter['from'] -eq $UtcDate
            }
        }

        It "Sends the since date of the station stats as a date" {
            Get-BirdWeatherRESTStationStats -Since $UtcDate > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UriFilter['since'] -is [datetime] }
        }

        It "Sends a classification array" {
            Get-BirdWeatherRESTStationStats -Classification 'bat', 'mammal' > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $UriFilter['classification'] -is [array] -and ($UriFilter['classification'] -join ',') -eq 'bat,mammal'
            }
        }

        It "Rejects a value that the API does not allow" {
            { Get-BirdWeatherRESTStationStats -Classification 'fish' } | Should -Throw
            { Get-BirdWeatherRESTStationStats -Period 'year' } | Should -Throw
            { Get-BirdWeatherRESTStationDetections -Limit 101 } | Should -Throw
            { Get-BirdWeatherRESTStationDetections -Behavior 'bat_sleep' } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Lists with a combined function when no id is used" {
            Get-BirdWeatherRESTStationDetections > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq '/stations/{token}/detections' }
        }

        It "Gets a single item with a combined function when the id is used" -ForEach @(
            @{ Name = 'Get-BirdWeatherRESTStationDetections';   Uri = '/stations/{token}/detections/123' }
            @{ Name = 'Get-BirdWeatherRESTStationSoundscapes';  Uri = '/stations/{token}/soundscapes/123' }
        ) {
            & $Name -Id 123 > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq $Uri -and $UriFilter.Count -eq 0 }
        }

        It "Keeps the original single item function names as aliases" -ForEach @(
            @{ Alias = 'Get-BirdWeatherRESTStationDetectionsById';  Target = 'Get-BirdWeatherRESTStationDetections';  Uri = '/stations/{token}/detections/123' }
            @{ Alias = 'Get-BWRStationDetectionsById';              Target = 'Get-BirdWeatherRESTStationDetections';  Uri = '/stations/{token}/detections/123' }
            @{ Alias = 'Get-BirdWeatherRESTStationSoundscapesById'; Target = 'Get-BirdWeatherRESTStationSoundscapes'; Uri = '/stations/{token}/soundscapes/123' }
            @{ Alias = 'Get-BWRStationSoundscapesById';             Target = 'Get-BirdWeatherRESTStationSoundscapes'; Uri = '/stations/{token}/soundscapes/123' }
        ) {
            (Get-Alias -Name $Alias).ResolvedCommandName | Should -Be $Target
            & $Alias -Id 123 > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq $Uri }
        }

        It "Has a short alias that calls the same function" {
            (Get-Alias -Name Get-BWRSpeciesById).ResolvedCommandName | Should -Be 'Get-BirdWeatherRESTSpeciesById'
            Get-BWRSpeciesById -Id 120 > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq '/species/120' }
        }

        It "Does not allow the list & single item parameters to be mixed" {
            { Get-BirdWeatherRESTStationDetections -Id 123 -AllResults } | Should -Throw
            { Get-BirdWeatherRESTStationDetections -Id 123 -Limit 5 } | Should -Throw
            { Get-BirdWeatherRESTStationSoundscapes -Id 123 -AllResults } | Should -Throw
        }

        It "Sends the detections switch of a single soundscape" {
            Get-BirdWeatherRESTStationSoundscapes -Id 123 -Detections $true > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $ResourceURI -ceq '/stations/{token}/soundscapes/123' -and $UriFilter['detections'] -eq $true -and $UriFilter.Count -eq 1
            }
        }

        It "Only accepts a number as the path parameter" {
            { Get-BirdWeatherRESTSpeciesById -Id 'a/b c' } | Should -Throw
            { Get-BirdWeatherRESTDetectionsById -Id '../1' } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Keeps the token out of the resource uri & passes it separately" {
            Get-BirdWeatherRESTStationStats -Token 'tok/en 1' > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq '/stations/{token}/stats' -and $Token -ceq 'tok/en 1' }
        }

        It "Accepts the token with the StationToken & StationId aliases" -ForEach 'StationToken', 'StationId' {
            $Splat = @{ $_ = '21934' }
            Get-BirdWeatherRESTStationStats @Splat > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Token -eq '21934' }
        }

        It "Accepts the path parameter from the pipeline by property name" -ForEach @(
            @{ Name = 'Get-BirdWeatherRESTDetectionsById';  Uri = '/detections/123' }
            @{ Name = 'Get-BirdWeatherRESTSpeciesById';     Uri = '/species/123' }
            @{ Name = 'Get-BirdWeatherRESTStationDetections';   Uri = '/stations/{token}/detections/123' }
            @{ Name = 'Get-BirdWeatherRESTStationSoundscapes';  Uri = '/stations/{token}/soundscapes/123' }
        ) {
            [PSCustomObject]@{ id = 123 } | & $Name > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq $Uri }
        }

        It "Sends one request for every object from the pipeline" {
            [PSCustomObject]@{ id = 1 }, [PSCustomObject]@{ id = 2 }, [PSCustomObject]@{ id = 3 } | Get-BirdWeatherRESTSpeciesById > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Gets a species & a detection without a token" {
            Get-BirdWeatherRESTSpeciesById -Id 120 > $null
            Get-BirdWeatherRESTDetectionsById -Id 99 > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq '/species/120' -and -not $Token }
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -ceq '/detections/99' -and -not $Token }
        }

    }

    Context "[ $ModuleName ] write functions" {

        It "Sends the detection body with the API names" {
            $Splat = @{
                Timestamp           = $UtcDate
                CommonName          = 'Black-capped Chickadee'
                ScientificName      = 'Poecile atricapillus'
                Lat                 = 42.5
                Lon                 = -71.25
                Confidence          = 0.9
                SoundscapeId        = 77
                SoundscapeStartTime = 1.5
                SoundscapeEndTime   = 4.5
                Token               = 'abc'
                Confirm             = $false
            }
            New-BirdWeatherRESTStationDetections @Splat > $null

            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $ResourceURI -ceq '/stations/{token}/detections' -and $Token -eq 'abc' -and $UriFilter.Count -eq 0 -and
                $Data.commonName -ceq 'Black-capped Chickadee' -and $Data.scientificName -ceq 'Poecile atricapillus' -and $Data.timestamp -is [datetime] -and
                $Data.lat -eq 42.5 -and $Data.lon -eq -71.25 -and $Data.confidence -eq 0.9 -and $Data.soundscapeId -eq 77 -and
                $Data.soundscapeStartTime -eq 1.5 -and $Data.soundscapeEndTime -eq 4.5 -and $Data.Count -eq 9
            }
        }

        It "Only sends the body parameters that were used" {
            New-BirdWeatherRESTStationDetections -Timestamp $UtcDate -CommonName 'Black-capped Chickadee' -ScientificName 'Poecile atricapillus' -Confirm:$false > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                @($Data.Keys | Sort-Object) -join ',' -eq 'commonName,scientificName,timestamp'
            }
        }

        It "Requires the timestamp, common name, & scientific name of a detection" {
            $Parameters = (Get-Command New-BirdWeatherRESTStationDetections).Parameters
            foreach ($Name in 'Timestamp', 'CommonName', 'ScientificName') {
                $Parameters[$Name].Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] }).Mandatory | Should -BeTrue -Because "[ $Name ] is required"
            }
            foreach ($Name in 'Lat', 'Lon', 'Confidence', 'SoundscapeId', 'SoundscapeStartTime', 'SoundscapeEndTime', 'Token') {
                $Parameters[$Name].Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] }).Mandatory | Should -BeFalse -Because "[ $Name ] is optional"
            }
        }

        It "Uploads the file of a soundscape instead of sending a body" {
            New-BirdWeatherRESTStationSoundscapes -Path $UploadFile -Timestamp $UtcDate -Token 'abc' -Confirm:$false > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $ResourceURI -ceq '/stations/{token}/soundscapes' -and $InFile -eq (Resolve-Path -LiteralPath $UploadFile).ProviderPath -and
                -not $Data -and $UriFilter['timestamp'] -is [datetime] -and $UriFilter.Count -eq 1 -and $Token -eq 'abc'
            }
        }

        It "Does not upload a file that does not exist" {
            { New-BirdWeatherRESTStationSoundscapes -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'does-not-exist.wav') -Timestamp $UtcDate -Confirm:$false } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Sends the station configuration body with the API names" {
            New-BirdWeatherRESTStationConfig -Name 'Backyard' -LocationPrivacy $true -MinConfidence 0.5 -MinProbability 0.6 -MinScore 2 -MinHumanConfidence 0.1 -Confirm:$false > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $ResourceURI -ceq '/stations/{token}/config' -and $Data.name -ceq 'Backyard' -and $Data.locationPrivacy -eq $true -and
                $Data.minConfidence -eq 0.5 -and $Data.minProbability -eq 0.6 -and $Data.minScore -eq 2 -and $Data.minHumanConfidence -eq 0.1
            }
        }

        It "Rejects configuration values outside of the allowed range" {
            { New-BirdWeatherRESTStationConfig -MinConfidence 0.1 -Confirm:$false } | Should -Throw
            { New-BirdWeatherRESTStationConfig -MinHumanConfidence 0.5 -Confirm:$false } | Should -Throw
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Sends the species lookup as the body" {
            New-BirdWeatherRESTSpeciesLookup -Species 'Poecile atricapillus', 'Cyanocitta cristata' -Fields 'commonName' > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $ResourceURI -ceq '/species/lookup' -and @($Data.species).Count -eq 2 -and @($Data.fields) -contains 'commonName' -and -not $Token
            }
        }

        It "Does not send anything with -WhatIf when the species are looked up" {
            New-BirdWeatherRESTSpeciesLookup -Species 'Poecile atricapillus' -WhatIf > $null
            Should -Invoke Invoke-BirdWeatherRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

    }

    Context "[ $ModuleName ] write function wiring" {

        BeforeAll {
            $WriteNames     = @($EndpointData.Implemented | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)
            $ReadNames      = @($EndpointData.Implemented | Where-Object { -not $_.IsWrite } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)
        }

        It "Every write function supports -WhatIf & -Confirm" {
            $Bad = foreach ($Name in $WriteNames) {
                $Binding = (Get-Command -Name $Name -Module $ModuleName).ScriptBlock.Attributes | Where-Object { $_ -is [System.Management.Automation.CmdletBindingAttribute] }
                if (-not $Binding.SupportsShouldProcess) { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every write function uses ShouldProcess before it sends a request" {
            $Bad = foreach ($Name in $WriteNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                $Should = $Definition.IndexOf('$PSCmdlet.ShouldProcess(')
                $Send   = $Definition.IndexOf('Invoke-BirdWeatherRequest -Api REST @InvokeParams')
                if ($Should -lt 0 -or $Send -lt $Should) { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every write function sends a POST request" {
            $Bad = foreach ($Name in $WriteNames) {
                if ((Get-Command -Name $Name -Module $ModuleName).Definition -notmatch "Method\s*=\s*'POST'") { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every read function only sends GET requests" {
            $Bad = foreach ($Name in $ReadNames) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                if ($Definition -notmatch "Method\s*=\s*'GET'" -or $Definition -match "Method\s*=\s*'(POST|PUT|PATCH|DELETE)'" -or $Definition -match 'ShouldProcess') { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Every REST function has a short [ BWR ] alias" {
            $Aliases = (Get-Module -Name $ModuleName).ExportedAliases
            foreach ($Name in ($EndpointData.Implemented.FunctionName | Select-Object -Unique)) { $Aliases.Keys | Should -Contain ($Name -replace '-BirdWeatherREST', '-BWR') }
        }

        It "Every REST function uses the REST API of the dispatcher" {
            $Bad = foreach ($Name in ($EndpointData.Implemented.FunctionName | Select-Object -Unique)) {
                if ((Get-Command -Name $Name -Module $ModuleName).Definition -notmatch 'Invoke-BirdWeatherRequest -Api REST @InvokeParams') { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

    }

}

Describe "Testing that nothing in the repository sends a write request automatically with [ $PesterTestName ]" -Tag @('public', 'writeSafety') {

    BeforeAll {

        # Every public New-, Set-, & Remove- function plus the short aliases
        $WriteFunctions = @($EndpointData.Implemented | Where-Object { $_.FunctionName -match '^(New|Set|Remove)-BirdWeatherREST' } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)
        $WriteFunctions += @($WriteFunctions | ForEach-Object { $_ -replace '-BirdWeatherREST', '-BWR' })

        $WriteFunctionNames = @($EndpointData.Implemented | Where-Object { $_.IsWrite } | ForEach-Object { $_.FunctionName } | Select-Object -Unique)

        $RootPath   = Get-TestRootPath
        $Scripts    = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'examples') -Filter '*.ps1' -File) + @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'tests\Live') -Filter '*.ps1' -File)

        $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include '*.ps1', '*.psm1' -Recurse)

        $WebCommands = 'Invoke-WebRequest', 'Invoke-RestMethod', 'Invoke-Expression', 'iex'

    }

    It "Finds every write function" {
        $WriteFunctions | Should -Contain 'New-BirdWeatherRESTStationDetections'
        $WriteFunctions | Should -Contain 'New-BWRStationSoundscapes'
        $WriteFunctions | Should -Contain 'New-BirdWeatherRESTSpeciesLookup'
        $WriteFunctions.Count | Should -Be 8
    }

    It "The example scripts & the live tests do not call a write function" {
        $Scripts.Count | Should -BeGreaterOrEqual 3
        $Calls = foreach ($Script in $Scripts) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Script.FullName, [ref]$null, [ref]$null)
            $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] }, $true) | ForEach-Object { $_.GetCommandName() } | Where-Object { $_ -in $WriteFunctions }
        }
        $Calls | Should -BeNullOrEmpty
    }

    It "The example scripts & the live tests only send GET requests" {
        $Hits = foreach ($Script in $Scripts) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Script.FullName, [ref]$null, [ref]$null)
            $Commands = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in ($WebCommands + 'Invoke-BirdWeatherRESTRequest', 'Invoke-BWRRequest', 'Invoke-BirdWeatherGraphQLRequest', 'Invoke-BWGRequest', 'Invoke-BirdWeatherRequest', 'Invoke-BWRequest') }, $true)
            foreach ($Command in $Commands) {
                $Elements = @($Command.CommandElements)
                for ($Index = 0; $Index -lt $Elements.Count; $Index++) {
                    if ($Elements[$Index] -is [System.Management.Automation.Language.CommandParameterAst] -and $Elements[$Index].ParameterName -eq 'Method') {
                        $Value = if ($Elements[$Index].Argument) { $Elements[$Index].Argument.Extent.Text } else { $Elements[$Index + 1].Extent.Text }
                        if ($Value.Trim('"', "'") -ne 'GET') { "$($Script.Name)=$Value" }
                    }
                }
            }
        }
        $Hits | Should -BeNullOrEmpty
    }

    It "Only the request & test functions call the web cmdlets" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Calls = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in $WebCommands }, $true)
            if ($Calls) { $File.Name }
        }

        if ($BuildTarget -eq 'built') { $Callers | Should -Be "$ModuleName.psm1" }
        else { $Callers | Sort-Object | Should -Be @('Invoke-BirdWeatherGraphQLRequest.ps1', 'Invoke-BirdWeatherRESTRequest.ps1', 'Test-BirdWeatherAPIKey.ps1') }
    }

    It "Only the request function & the public write functions use a method that is not GET" {
        $Hits = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Hashtables = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.HashtableAst] }, $true)
            foreach ($Hashtable in $Hashtables) {
                foreach ($Pair in $Hashtable.KeyValuePairs) {
                    if ($Pair.Item1.Extent.Text.Trim('"', "'") -eq 'Method') {
                        $Value = $Pair.Item2.Extent.Text.Trim().Trim('"', "'")
                        if ($Value -ne 'GET') {
                            $Parent = $Hashtable.Parent
                            while ($Parent -and $Parent -isnot [System.Management.Automation.Language.FunctionDefinitionAst]) { $Parent = $Parent.Parent }
                            $Owner = if ($Parent) { $Parent.Name } else { $File.Name }
                            # The GraphQL API only uses POST requests, the queries are sent as the body of a POST request
                            if ($Owner -notin 'Invoke-BirdWeatherRESTRequest', 'Invoke-BirdWeatherGraphQLRequest', 'Test-BirdWeatherAPIKey' -and $Owner -notin $WriteFunctionNames) { "$Owner=$Value" }
                            if ($Owner -in $WriteFunctionNames -and $Value -ne 'POST') { "$Owner=$Value" }
                            if ($Owner -eq 'Invoke-BirdWeatherGraphQLRequest' -and $Value -ne 'POST') { "$Owner=$Value" }
                            if ($Owner -eq 'Test-BirdWeatherAPIKey' -and $Value -notin 'GET', 'POST') { "$Owner=$Value" }
                        }
                    }
                }
            }
        }
        $Hits | Should -BeNullOrEmpty
    }

    It "Only the request functions & Test-BirdWeatherAPIKey send a request through a web cmdlet" {
        $Hits = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Functions = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)
            foreach ($Function in $Functions) {
                $Calls = $Function.Body.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in $WebCommands }, $true)
                if ($Calls -and $Function.Name -notin 'Invoke-BirdWeatherRESTRequest', 'Invoke-BirdWeatherGraphQLRequest', 'Test-BirdWeatherAPIKey') { $Function.Name }
            }
        }
        $Hits | Should -BeNullOrEmpty

        # The key test sends a GET request to the REST API & a POST request with a type name query to the GraphQL API
        $Definition = (Get-Command -Name Test-BirdWeatherAPIKey -Module $ModuleName).Definition
        $Definition | Should -Match "'Method'\s*=\s*'GET'"
        $Definition | Should -Match "'Method'\s*=\s*'POST'"
        $Definition | Should -Not -Match "'Method'\s*=\s*'(PUT|PATCH|DELETE)'"
    }

}
