<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Invoke-BirdWeatherRESTRequest.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Invoke-BirdWeatherRESTRequest function

.DESCRIPTION
    Pester tests for the Invoke-BirdWeatherRESTRequest function

    No real API calls are made, Invoke-WebRequest is mocked in every test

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

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    Add-FakeHttpException

    # The default base uri is set when the module is imported
    $DefaultBaseUri = Get-BirdWeatherBaseURI -Api REST
    $UploadFile     = Join-Path -Path (Get-TestRootPath) -ChildPath 'LICENSE'

    Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/api/v1'
    Add-BirdWeatherAPIKey -StationToken 'station-secret'

    # Creates the response of the mocked Invoke-WebRequest, the mock bodies only see global functions
    function global:New-TestWebResponse {
        param (
            [string]$Json,
            [string]$ContentType = 'application/json'
        )
        [PSCustomObject]@{
            StatusCode          = 200
            Headers             = @{ 'Content-Type' = $ContentType }
            RawContentStream    = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Json))
        }
    }

    Mock Start-Sleep -ModuleName $ModuleName {}

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
}

AfterAll {
    Remove-Item -Path 'Function:\New-TestWebResponse' -ErrorAction SilentlyContinue
    Remove-TestModule -ModuleName $ModuleName
}

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    $CommandName = $PesterTestName -replace '.Tests.ps1',''
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {

    BeforeEach {
        Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
        Add-BirdWeatherBaseURI -BaseURI 'https://example.birdweather.com/api/v1'
        Add-BirdWeatherAPIKey -StationToken 'station-secret'

        Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"station":{"name":"Test"}}' }
    }

    Context "[ $CommandName ] write requests" {

        It "Should have an alias of [ Invoke-BWRRequest ]" {
            (Get-Alias -Name Invoke-BWRRequest).ResolvedCommandName | Should -Be 'Invoke-BirdWeatherRESTRequest'
        }

        It "Exposes every method" {
            $Attribute = (Get-Command Invoke-BirdWeatherRESTRequest).Parameters['Method'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
            $Attribute.ValidValues | Should -Be @('GET', 'POST', 'PUT', 'PATCH', 'DELETE')
        }

        It "Sends the [ <_> ] method with the body, query string, & token in the path" -ForEach 'POST', 'PUT', 'PATCH', 'DELETE' {
            Invoke-BirdWeatherRESTRequest -Method $_ -ResourceURI '/stations/{token}/config' -Token 'abc123' -UriFilter @{ locale = 'en' } -Data @{ a = 1 } > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $_ -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/abc123/config?locale=en' -and $Body -eq '{"a":1}' -and $ContentType -like 'application/json*'
            }
        }

        It "Sends a JSON string body as is" {
            Invoke-BirdWeatherRESTRequest -Method PUT -ResourceURI '/species/lookup' -Data '{"x":[1,2]}' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Body -eq '{"x":[1,2]}' }
        }

        It "Converts dates in the body to UTC ISO 8601 strings" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, 6, [System.DateTimeKind]::Utc)
            Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/species/lookup' -Data @{ timestamp = $Date } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Body -eq '{"timestamp":"2025-01-02T03:04:05.006Z"}' }
        }

        It "Converts local dates in the body to UTC" {
            $Date       = [datetime]::new(2025, 6, 2, 3, 4, 5, [System.DateTimeKind]::Local)
            $Expected   = '{"timestamp":"' + $Date.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture) + '"}'
            Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/species/lookup' -Data @{ timestamp = $Date } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Body -eq $Expected }
        }

        It "Uploads a file as the binary body with the default content type" {
            Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/stations/{token}/soundscapes' -Token 'abc123' -InFile $UploadFile > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $InFile -eq $UploadFile -and $ContentType -eq 'application/octet-stream' -and -not $Body
            }
        }

        It "Uploads a file with the defined content type & query string" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/stations/{token}/soundscapes' -Token 'abc123' -UriFilter @{ timestamp = $Date } -InFile $UploadFile -ContentType 'audio/wav' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $ContentType -eq 'audio/wav' -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/abc123/soundscapes?timestamp=2025-01-02T03%3A04%3A05.000Z'
            }
        }

        It "Never retries a write request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('unavailable')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 503; Headers = @{} }
                throw $Ex
            }
            { Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/species/lookup' -WarningAction SilentlyContinue } | Should -Throw '*503*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Never retries a write request that has no response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw [FakeHttpException]::new('The connection was closed') }
            { Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/species/lookup' -WarningAction SilentlyContinue } | Should -Throw '*connection was closed*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Ignores -AllResults for a write request" {
            Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/species/lookup' -ResultProperty 'species' -Pagination Cursor -AllResults > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context "[ $CommandName ] request building" {

        It "Uses the BirdWeather production API as the default base uri" {
            $DefaultBaseUri | Should -Be 'https://app.birdweather.com/api/v1'
        }

        It "Sends the request to the default base uri" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
            Add-BirdWeatherBaseURI
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://app.birdweather.com/api/v1/species/120' }
        }

        It "Throws when the base uri is not set" {
            Remove-BirdWeatherBaseURI -WarningAction SilentlyContinue
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -WarningAction SilentlyContinue } | Should -Throw '*Add-BirdWeatherBaseURI*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not need an API token when the endpoint has no token" {
            Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/species/120' -and -not $Headers.ContainsKey('Authorization')
            }
        }

        It "Replaces {token} with the stored station token" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/station-secret/stats'
            }
        }

        It "Replaces {token} with the -Token parameter before the stored token" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token 'other' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/other/stats'
            }
        }

        It "Escapes the token in the path" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token 'a/b c' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/a%2Fb%20c/stats'
            }
        }

        It "Throws when {token} is used & no token is available" {
            Remove-BirdWeatherAPIKey -WarningAction SilentlyContinue
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -WarningAction SilentlyContinue } | Should -Throw '*No station token*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Throws when {token} is used with an administrator token & no -Token" {
            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -WarningAction SilentlyContinue } | Should -Throw '*administrator*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Does not send an Authorization header for a station token" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { -not $Headers.ContainsKey('Authorization') }
        }

        It "Sends an administrator token as a Bearer header with the station ID in the path" {
            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token '21934' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['Authorization'] -eq 'Bearer admin-secret' -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/stations/21934/stats'
            }
        }

        It "Sends an administrator token to endpoints without a token" {
            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Headers['Authorization'] -eq 'Bearer admin-secret' }
        }

        It "Adds a missing leading slash to the resource uri" {
            Invoke-BirdWeatherRESTRequest -ResourceURI 'species/120' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/species/120' }
        }

        It "Sends a GET request with the query string" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -UriFilter @{ limit = 5; speciesId = 120 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/species/120?limit=5&speciesId=120' -and
                $Headers['Accept'] -eq 'application/json' -and $UserAgent -like 'Celerium.BirdWeather/*'
            }
        }

        It "Sends additional headers but never overwrites the Authorization header" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -Headers @{ 'X-Custom' = 'yes'; 'Authorization' = 'bad' } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Headers['X-Custom'] -eq 'yes' -and -not $Headers.ContainsKey('Authorization')
            }

            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -Headers @{ 'Authorization' = 'bad' } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Headers['Authorization'] -eq 'Bearer admin-secret' }
        }

        It "Keeps the token out of the debug variable" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' > $null
            $Debug = $Global:Invoke_BirdWeatherRESTRequest_Parameters
            $Debug.Uri | Should -Be 'https://example.birdweather.com/api/v1/stations/{token}/stats'
            ($Debug | ConvertTo-Json -Depth 4) | Should -Not -Match 'station-secret'
        }

        It "Keeps the -Token parameter out of the debug variable" {
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token 'explicit-secret' > $null
            ($Global:Invoke_BirdWeatherRESTRequest_Parameters | ConvertTo-Json -Depth 4) | Should -Not -Match 'explicit-secret'
        }

        It "Masks the administrator token in the debug variable" {
            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token '21934' > $null
            $Global:Invoke_BirdWeatherRESTRequest_Parameters.Headers['Authorization'] | Should -Be 'Bearer *******'
            ($Global:Invoke_BirdWeatherRESTRequest_Parameters | ConvertTo-Json -Depth 4) | Should -Not -Match 'admin-secret|21934'
        }

        It "Does not write the tokens to the verbose output" {
            Add-BirdWeatherAPIKey -StationToken 'admin-secret' -IsAdminToken
            $Verbose = Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -Token 'explicit-secret' -Verbose 4>&1 | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message }
            ($Verbose -join "`n") | Should -Not -Match 'admin-secret|explicit-secret'
        }

    }

    Context "[ $CommandName ] response handling" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                New-TestWebResponse -Json '{"success":true,"species":[{"id":1},{"id":2}],"detections":25}'
            }
        }

        It "Returns the value of the result property" {
            $Result = @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'species')
            $Result.Count | Should -Be 2
            $Result[0].id | Should -Be 1
        }

        It "Returns a single object from the result property" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"species":{"id":120,"commonName":"Black-capped Chickadee"}}' }
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/species/120' -ResultProperty 'species'
            $Result.id | Should -Be 120
            $Result.commonName | Should -Be 'Black-capped Chickadee'
        }

        It "Returns everything except success when there is no result property" {
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x'
            $Result.detections | Should -Be 25
            @($Result.species).Count | Should -Be 2
            $Result.PSObject.Properties.Name | Should -Not -Contain 'success'
        }

        It "Returns everything except success when the result property is not in the response" {
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'missing'
            $Result.detections | Should -Be 25
            $Result.PSObject.Properties.Name | Should -Not -Contain 'success'
        }

        It "Returns the full response with -Raw" {
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'species' -Raw
            $Result.success | Should -BeTrue
            $Result.detections | Should -Be 25
            @($Result.species).Count | Should -Be 2
        }

        It "Throws when the API reports success false" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":false,"message":"Something went wrong"}' }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'species' } | Should -Throw '*Something went wrong*'
        }

        It "Throws a generic message when the API reports success false without a message" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":false}' }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' } | Should -Throw '*reported a failure*'
        }

        It "Throws when the API reports success false even with -Raw" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":false,"message":"Nope"}' }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -Raw } | Should -Throw '*Nope*'
        }

        It "Returns text responses as a string" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json "id,name`n1,test" -ContentType 'text/csv' }
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x'
            $Result | Should -BeOfType [string]
            $Result | Should -Match 'id,name'
        }

        It "Returns an empty object for an empty response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '' }
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x'
            ($null -eq $Result) | Should -BeFalse
            @($Result.PSObject.Properties).Count | Should -Be 0
        }

        It "Decodes non ASCII characters as UTF-8" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                New-TestWebResponse -Json ('{"success":true,"species":{"commonName":"Caf' + [char]0x00E9 + '"}}')
            }
            (Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'species').commonName | Should -Be ('Caf' + [char]0x00E9)
        }

    }

    Context "[ $CommandName ] cursor pagination" {

        BeforeEach {
            # The second page is only returned when the cursor of the last item of the first page is sent
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                New-TestWebResponse -Json '{"success":true,"detections":[{"id":30},{"id":29}]}'
            }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.OriginalString -match 'cursor=29' } {
                New-TestWebResponse -Json '{"success":true,"detections":[{"id":28}]}'
            }
        }

        It "Returns only the first page by default" {
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -Pagination Cursor).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Does not page without a pagination type" {
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -AllResults).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Uses the ID of the last item as the cursor with -AllResults" {
            $Result = @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -Pagination Cursor -AllResults)
            $Result.id | Should -Be @(30, 29, 28)
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/x?cursor=29&limit=2' }
        }

        It "Stops when fewer items than the limit are returned" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"detections":[{"id":30}]}' }
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -Pagination Cursor -AllResults).Count | Should -Be 1
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Uses a limit of 100 when no limit is defined" {
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'detections' -Pagination Cursor -AllResults).Count | Should -Be 2
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Returns an empty result when there are no items" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"detections":[]}' }
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'detections' -Pagination Cursor -AllResults).Count | Should -Be 0
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Returns the combined results with -AllResults -Raw" {
            $Result = Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -Pagination Cursor -AllResults -Raw
            $Result.success | Should -BeTrue
            @($Result.detections).Count | Should -Be 3
        }

        It "Stops when the API returns the same last item again" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"detections":[{"id":5},{"id":5}]}' }
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'detections' -Pagination Cursor -AllResults).Count | Should -Be 4
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

    }

    Context "[ $CommandName ] page pagination" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                New-TestWebResponse -Json '{"success":true,"species":[{"id":1},{"id":2}]}'
            }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.OriginalString -match 'page=2' } {
                New-TestWebResponse -Json '{"success":true,"species":[{"id":3},{"id":4}]}'
            }
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $Uri.OriginalString -match 'page=3' } {
                New-TestWebResponse -Json '{"success":true,"species":[{"id":5}]}'
            }
        }

        It "Returns only the requested page by default" {
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2; page = 2 } -ResultProperty 'species' -Pagination Page).id | Should -Be @(3, 4)
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Increases the page with -AllResults until a page has fewer items than the limit" {
            $Result = @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'species' -Pagination Page -AllResults)
            $Result.id | Should -Be @(1, 2, 3, 4, 5)
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/x?limit=2&page=2' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri.OriginalString -eq 'https://example.birdweather.com/api/v1/x?limit=2&page=3' }
        }

        It "Starts at the page that is defined" {
            $Result = @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2; page = 2 } -ResultProperty 'species' -Pagination Page -AllResults)
            $Result.id | Should -Be @(3, 4, 5)
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Stops on an empty page" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Json '{"success":true,"species":[]}' }
            @(Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ limit = 2 } -ResultProperty 'species' -Pagination Page -AllResults).Count | Should -Be 0
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

    }

    Context "[ $CommandName ] error handling" {

        It "Does not retry a [ <Status> ] response" -ForEach @(
            @{ Status = 400 }, @{ Status = 401 }, @{ Status = 403 }, @{ Status = 404 }, @{ Status = 422 }
        ) {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('failure')
                $Ex.Response = [PSCustomObject]@{ StatusCode = [int]($Uri.OriginalString -replace '.*status=', ''); Headers = @{} }
                throw $Ex
            }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -UriFilter @{ status = $Status } -WarningAction SilentlyContinue } | Should -Throw "*[ $Status ]*"
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Explains a 403 response without the token" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('Forbidden')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 403; Headers = @{} }
                throw $Ex
            }
            $Message = try { Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -WarningAction SilentlyContinue } catch { $_.Exception.Message }
            $Message | Should -BeLike '*[[] 403 []]*Access denied*'
            $Message | Should -BeLike '*/stations/{token}/stats*'
            $Message | Should -Not -Match 'station-secret'
        }

        It "Uses the API message for a 404 response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('failure')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 404; Headers = @{} }
                $Record = [System.Management.Automation.ErrorRecord]::new($Ex, 'ApiError', [System.Management.Automation.ErrorCategory]::ObjectNotFound, $null)
                $Record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('{"success":false,"message":"Station not found"}')
                throw $Record
            }
            $Message = try { Invoke-BirdWeatherRESTRequest -ResourceURI '/stations/{token}/stats' -WarningAction SilentlyContinue } catch { $_.Exception.Message }
            $Message | Should -BeLike '*[[] 404 []]*Station not found*'
            $Message | Should -Not -Match 'station-secret'
        }

        It "Uses the exception message for a 404 response without details" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('Response status code does not indicate success: 404')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 404; Headers = @{} }
                throw $Ex
            }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/species/1' -WarningAction SilentlyContinue } | Should -Throw '*does not indicate success: 404*'
        }

        It "Retries a 503 response & then succeeds" {
            InModuleScope $ModuleName { $script:BWRTestAttempt = 0 }
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $script:BWRTestAttempt++
                if ($script:BWRTestAttempt -lt 2) {
                    $Ex = [FakeHttpException]::new('unavailable')
                    $Ex.Response = [PSCustomObject]@{ StatusCode = 503; Headers = @{} }
                    throw $Ex
                }
                New-TestWebResponse -Json '{"success":true,"station":{"ok":true}}'
            }
            (Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -ResultProperty 'station' -WarningAction SilentlyContinue).ok | Should -BeTrue
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Retries a read request that has no response" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { throw [FakeHttpException]::new('The connection was closed') }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Honors the Retry-After header when rate limited" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('rate limited')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 429; Headers = @{ 'Retry-After' = '7' } }
                throw $Ex
            }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry attempts*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -ParameterFilter { $Seconds -eq 7 } -Times 2 -Exactly
        }

        It "Uses the API message in the exception message" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('failure')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 400; Headers = @{} }
                $Record = [System.Management.Automation.ErrorRecord]::new($Ex, 'ApiError', [System.Management.Automation.ErrorCategory]::InvalidOperation, $null)
                $Record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('{"success":false,"message":"limit is too large"}')
                throw $Record
            }
            { Invoke-BirdWeatherRESTRequest -ResourceURI '/x' -WarningAction SilentlyContinue } | Should -Throw '*limit is too large*'
        }

        It "Uses the API errors in the exception message" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('failure')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 422; Headers = @{} }
                $Record = [System.Management.Automation.ErrorRecord]::new($Ex, 'ApiError', [System.Management.Automation.ErrorCategory]::InvalidOperation, $null)
                $Record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new('{"success":false,"errors":{"timestamp":["is invalid"],"commonName":["is missing"]}}')
                throw $Record
            }
            $Message = try { Invoke-BirdWeatherRESTRequest -Method POST -ResourceURI '/stations/{token}/detections' -WarningAction SilentlyContinue } catch { $_.Exception.Message }
            $Message | Should -BeLike '*timestamp is invalid*'
            $Message | Should -BeLike '*commonName is missing*'
        }

    }

}
