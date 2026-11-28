<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-BirdWeatherGraphQLSpec.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build\Get-BirdWeatherGraphQLSpec.ps1 script

.DESCRIPTION
    Pester tests for the Get-BirdWeatherGraphQLSpec.ps1 script

    No online requests are made, small introspection files are used with the -ReferencePath parameter & the
    online request is mocked. The tests run against a copy of the repository layout in the temp folder so the
    docs folder of the repository is never changed

.PARAMETER ModuleName
    The name of the local module to import

    Not used by these tests, the parameter exists because every test file receives the same data

.PARAMETER Version
    The version of the local module to import

    Not used by these tests

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Not used by these tests

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$ModuleName = 'Celerium.BirdWeather',

    [Parameter(Mandatory = $false)]
    [string]$Version,

    [Parameter(Mandatory = $false)]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    # Get-BirdWeatherGraphQLSpec.ps1 requires PowerShell 7+ so that the saved JSON file is identical on every platform
    $IsPowerShell7  = $PSVersionTable.PSVersion.Major -ge 7
}

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $BuildPath = Join-Path -Path (Get-TestRootPath) -ChildPath 'build'

    $RepoPath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "Celerium.BirdWeather_GetSpecTest_$([guid]::NewGuid().ToString('N'))"
    New-Item -Path (Join-Path $RepoPath 'build'), (Join-Path $RepoPath 'docs') -ItemType Directory -Force > $null
    Copy-Item -Path (Join-Path $BuildPath 'Get-BirdWeatherGraphQLSpec.ps1'), (Join-Path $BuildPath 'Compare-BirdWeatherGraphQLSpec.ps1') -Destination (Join-Path $RepoPath 'build')

    $GetScript  = Join-Path -Path (Join-Path $RepoPath 'build') -ChildPath 'Get-BirdWeatherGraphQLSpec.ps1'
    $DocsPath   = Join-Path -Path $RepoPath -ChildPath 'docs'

    function New-SchemaFile {
        # Creates a small introspection result & returns its path
        param ([string]$Name, [string]$Description = 'Station', [switch]$WithMutation)

        $Mutation   = if ($WithMutation) { '{ "name": "Mutation" }' } else { 'null' }
        $Types      = '{ "kind": "OBJECT", "name": "Query", "description": null, "fields": [ { "name": "station", "description": "' + $Description + '", "args": [], "type": { "kind": "OBJECT", "name": "Station", "ofType": null }, "isDeprecated": false, "deprecationReason": null } ], "inputFields": null, "interfaces": [], "enumValues": null, "possibleTypes": null }'
        if ($WithMutation) { $Types += ', { "kind": "OBJECT", "name": "Mutation", "description": null, "fields": [ { "name": "updateStation", "description": null, "args": [], "type": { "kind": "SCALAR", "name": "Boolean", "ofType": null }, "isDeprecated": false, "deprecationReason": null } ], "inputFields": null, "interfaces": [], "enumValues": null, "possibleTypes": null }' }

        $Json = '{ "data": { "__schema": { "queryType": { "name": "Query" }, "mutationType": ' + $Mutation + ', "subscriptionType": null, "types": [ ' + $Types + ' ], "directives": [] } } }'
        $Path = Join-Path -Path $RepoPath -ChildPath $Name
        [System.IO.File]::WriteAllText($Path, $Json)
        return $Path
    }

}

AfterAll {
    if ($RepoPath -and (Test-Path -Path $RepoPath)) { Remove-Item -Path $RepoPath -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe "Testing the [ Get-BirdWeatherGraphQLSpec ] script with [ $PesterTestName ]" -Tag @('build') -Skip:(-not $IsPowerShell7) {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod { throw 'Unexpected un-mocked request' }
    }

    Context "File name" {

        It "Saves the schema as BirdWeatherGraphQL.json in the docs folder" {
            $Result = & $GetScript -ReferencePath (New-SchemaFile -Name 'ref1.json')
            $Result.Status | Should -Be 'Created'
            $Result.Path | Should -Be (Join-Path -Path $DocsPath -ChildPath 'BirdWeatherGraphQL.json')
            $Result.Path | Should -Exist
            $Result.Types | Should -Be 1
            $Result.Queries | Should -Be 1
            $Result.Mutations | Should -Be 0
        }

        It "Uses a custom file name" {
            $Result = & $GetScript -ReferencePath (New-SchemaFile -Name 'ref2.json') -FileName 'Example.json'
            (Split-Path -Path $Result.Path -Leaf) | Should -Be 'Example.json'
        }

        It "Counts the mutations of a schema" {
            $Result = & $GetScript -ReferencePath (New-SchemaFile -Name 'ref3.json' -WithMutation) -FileName 'Mutation.json'
            $Result.Mutations | Should -Be 1
        }

        It "Saves the file with LF line endings, without a BOM, & with a final new line" {
            $Bytes = [System.IO.File]::ReadAllBytes((Join-Path -Path $DocsPath -ChildPath 'BirdWeatherGraphQL.json'))
            $Bytes[0] | Should -Not -Be 0xEF
            $Bytes[-1] | Should -Be 10
            [System.Text.Encoding]::UTF8.GetString($Bytes) | Should -Not -Match "`r"
        }

    }

    Context "Existing files" {

        It "Does not change a file that is identical" {
            $Reference = New-SchemaFile -Name 'ref5.json' -Description 'Five'
            & $GetScript -ReferencePath $Reference -FileName 'Five.json' > $null
            $Before = (Get-Item -Path (Join-Path $DocsPath 'Five.json')).LastWriteTimeUtc

            $Result = & $GetScript -ReferencePath $Reference -FileName 'Five.json'

            $Result.Status | Should -Be 'Unchanged'
            $Result.ArchivePath | Should -BeNullOrEmpty
            (Get-Item -Path $Result.Path).LastWriteTimeUtc | Should -Be $Before
        }

        It "Ignores CRLF line endings of the existing file" {
            $Path = Join-Path $DocsPath 'Five.json'
            [System.IO.File]::WriteAllText($Path, ([System.IO.File]::ReadAllText($Path) -replace "`n", "`r`n"))

            (& $GetScript -ReferencePath (Join-Path $RepoPath 'ref5.json') -FileName 'Five.json').Status | Should -Be 'Unchanged'
        }

        It "Copies a different file to the archive before it is replaced" {
            & $GetScript -ReferencePath (New-SchemaFile -Name 'ref6a.json' -Description 'Six') -FileName 'Six.json' > $null
            $Original = (Get-FileHash -Path (Join-Path $DocsPath 'Six.json')).Hash

            $Result = & $GetScript -ReferencePath (New-SchemaFile -Name 'ref6b.json' -Description 'Six changed') -FileName 'Six.json'

            $Result.Status | Should -Be 'Replaced'
            (Get-Content -Path $Result.Path -Raw) | Should -BeLike '*Six changed*'
            $Result.ArchivePath | Should -Exist
            (Get-FileHash -Path $Result.ArchivePath).Hash | Should -Be $Original
        }

        It "Does not write anything with -WhatIf" {
            & $GetScript -ReferencePath (New-SchemaFile -Name 'ref7.json') -FileName 'Seven.json' -WhatIf > $null
            (Join-Path $DocsPath 'Seven.json') | Should -Not -Exist
        }

    }

    Context "Online" {

        It "Sends the introspection query as a POST to the GraphQL endpoint" {
            $Json = [System.IO.File]::ReadAllText((New-SchemaFile -Name 'ref8.json' -Description 'Online'))
            Mock Invoke-WebRequest { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Json)) } }

            $Result = & $GetScript -Uri 'https://app.birdweather.com/graphql' -FileName 'Online.json'

            $Result.Status | Should -Be 'Created'
            $Result.Source | Should -Be 'https://app.birdweather.com/graphql'
            Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and $Uri -eq 'https://app.birdweather.com/graphql' -and
                ([System.Text.Encoding]::UTF8.GetString($Body) | ConvertFrom-Json).query -like 'query IntrospectionQuery*__schema*'
            }
        }

        It "Throws when the API returns GraphQL errors" {
            Mock Invoke-WebRequest { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"errors":[{"message":"introspection is disabled"}]}')) } }

            { & $GetScript -Uri 'https://app.birdweather.com/graphql' -FileName 'Error.json' } | Should -Throw '*introspection is disabled*'
        }

        It "Throws when the request fails" {
            Mock Invoke-WebRequest { throw 'offline' }

            { & $GetScript -Uri 'https://app.birdweather.com/graphql' -FileName 'Offline.json' } | Should -Throw '*Unable to download*offline*'
        }

    }

    Context "Validation" {

        It "Throws when the reference file does not exist" {
            { & $GetScript -ReferencePath (Join-Path $RepoPath 'missing.json') } | Should -Throw '*not found*'
        }

        It "Throws when the file is not valid JSON" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'bad.json'
            [System.IO.File]::WriteAllText($Path, '{ "data": ')
            { & $GetScript -ReferencePath $Path } | Should -Throw '*not valid JSON*'
        }

        It "Throws when an HTML page is returned instead of a schema" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'page.html'
            [System.IO.File]::WriteAllText($Path, '<html>not a schema</html>')
            { & $GetScript -ReferencePath $Path } | Should -Throw
        }

        It "Throws when the file is not an introspection result" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'notschema.json'
            [System.IO.File]::WriteAllText($Path, '{ "hello": "world" }')
            { & $GetScript -ReferencePath $Path } | Should -Throw '*not a GraphQL introspection result*'
        }

        It "Throws when the schema does not have types" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'notypes.json'
            [System.IO.File]::WriteAllText($Path, '{ "data": { "__schema": { "queryType": { "name": "Query" }, "types": [] } } }')
            { & $GetScript -ReferencePath $Path } | Should -Throw '*any types*'
        }

    }

}
