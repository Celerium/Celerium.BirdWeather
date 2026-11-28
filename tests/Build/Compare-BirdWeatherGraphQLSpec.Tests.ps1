<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Compare-BirdWeatherGraphQLSpec.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build\Compare-BirdWeatherGraphQLSpec.ps1 script

.DESCRIPTION
    Pester tests for the Compare-BirdWeatherGraphQLSpec.ps1 script

    No online requests are made, small introspection files are used with the -ReferencePath parameter & the
    online request is mocked. The tests run against a copy of the repository layout in the temp folder so the
    schema of the repository is never changed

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
    # -UpdateLocal uses Get-BirdWeatherGraphQLSpec.ps1 which requires PowerShell 7+
    $IsPowerShell7  = $PSVersionTable.PSVersion.Major -ge 7
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $BuildPath = Join-Path -Path (Get-TestRootPath) -ChildPath 'build'

    # A copy of the repository layout so that -UpdateLocal never touches the real schema
    $RepoPath = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "Celerium.BirdWeather_SpecTest_$([guid]::NewGuid().ToString('N'))"
    New-Item -Path (Join-Path $RepoPath 'build'), (Join-Path $RepoPath 'docs') -ItemType Directory -Force > $null
    Copy-Item -Path (Join-Path $BuildPath 'Get-BirdWeatherGraphQLSpec.ps1'), (Join-Path $BuildPath 'Compare-BirdWeatherGraphQLSpec.ps1') -Destination (Join-Path $RepoPath 'build')
    $TestScript = Join-Path -Path (Join-Path $RepoPath 'build') -ChildPath 'Compare-BirdWeatherGraphQLSpec.ps1'

    $BaseSpec = @'
{
  "data": {
    "__schema": {
      "queryType": { "name": "Query" },
      "mutationType": null,
      "subscriptionType": null,
      "types": [
        {
          "kind": "OBJECT", "name": "Query", "description": null,
          "fields": [
            {
              "name": "station", "description": "Get a station",
              "args": [ { "name": "id", "description": null, "type": { "kind": "NON_NULL", "name": null, "ofType": { "kind": "SCALAR", "name": "ID", "ofType": null } }, "defaultValue": null } ],
              "type": { "kind": "OBJECT", "name": "Station", "ofType": null }, "isDeprecated": false, "deprecationReason": null
            },
            {
              "name": "counts", "description": "Counts",
              "args": [],
              "type": { "kind": "OBJECT", "name": "Counts", "ofType": null }, "isDeprecated": false, "deprecationReason": null
            }
          ],
          "inputFields": null, "interfaces": [], "enumValues": null, "possibleTypes": null
        },
        {
          "kind": "ENUM", "name": "RecordingMode", "description": null, "fields": null, "inputFields": null, "interfaces": null,
          "enumValues": [ { "name": "live", "description": null, "isDeprecated": false, "deprecationReason": null } ],
          "possibleTypes": null
        }
      ],
      "directives": []
    }
  }
}
'@

    $LocalPath = Join-Path -Path (Join-Path -Path $RepoPath -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json'
    [System.IO.File]::WriteAllText($LocalPath, $BaseSpec)

    function New-ReferenceSpec {
        # Creates a changed copy of the base schema & returns its path
        param ([string]$Name, [scriptblock]$Change)

        $Spec = $BaseSpec | ConvertFrom-Json
        & $Change $Spec.data.__schema
        $Path = Join-Path -Path $RepoPath -ChildPath $Name
        [System.IO.File]::WriteAllText($Path, ($Spec | ConvertTo-Json -Depth 30))
        return $Path
    }

}

AfterAll {
    if ($RepoPath -and (Test-Path -Path $RepoPath)) { Remove-Item -Path $RepoPath -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe "Testing the [ Compare-BirdWeatherGraphQLSpec ] script with [ $PesterTestName ]" -Tag @('build') {

    BeforeAll {
        # Fallback mocks, a unit test never reaches the BirdWeather API
        Mock Invoke-WebRequest { throw 'Unexpected un-mocked request' }
        Mock Invoke-RestMethod { throw 'Unexpected un-mocked request' }
    }

    Context "Identical schemas" {

        It "Reports a copy of the schema as identical" {
            $Copy = Join-Path -Path $RepoPath -ChildPath 'copy.json'
            Copy-Item -Path $LocalPath -Destination $Copy
            $Result = & $TestScript -ReferencePath $Copy
            $Result.Identical | Should -BeTrue
            @($Result.Added).Count | Should -Be 0
        }

        It "Reports a schema that only has different formatting & order as identical" {
            $Reordered = New-ReferenceSpec -Name 'reordered.json' -Change { param($S) $Query = $S.types[0]; $Query.fields = @($Query.fields[1], $Query.fields[0]) }
            (Get-FileHash -Path $Reordered).Hash | Should -Not -Be (Get-FileHash -Path $LocalPath).Hash
            $Result = & $TestScript -ReferencePath $Reordered
            $Result.Identical | Should -BeTrue
        }

    }

    Context "Different schemas" {

        It "Finds an added query & its arguments" {
            $Path = New-ReferenceSpec -Name 'added.json' -Change { param($S)
                $New = ($S.types[0].fields[0] | ConvertTo-Json -Depth 10 | ConvertFrom-Json)
                $New.name = 'stationByName'
                $S.types[0].fields += $New
            }
            $Result = & $TestScript -ReferencePath $Path
            $Result.Identical | Should -BeFalse
            ($Result.Added | ForEach-Object { "$($_.Kind):$($_.Name)" }) | Should -Be @('Argument:Query.stationByName(id)', 'Field:Query.stationByName')
        }

        It "Finds a removed query" {
            $Path = New-ReferenceSpec -Name 'removed.json' -Change { param($S) $S.types[0].fields = @($S.types[0].fields[0]) }
            $Result = & $TestScript -ReferencePath $Path
            ($Result.Removed | ForEach-Object { "$($_.Kind):$($_.Name)" }) | Should -Be @('Field:Query.counts')
        }

        It "Finds a changed argument type & description" {
            $Path = New-ReferenceSpec -Name 'changed.json' -Change { param($S)
                $S.types[0].fields[0].args[0].type = [PSCustomObject]@{ kind = 'SCALAR'; name = 'String'; ofType = $null }
                $S.types[0].fields[1].description = 'Changed'
            }
            $Result = & $TestScript -ReferencePath $Path
            @($Result.Changed).Count | Should -Be 2
            ($Result.Changed | Where-Object { $_.Kind -eq 'Argument' }).Local | Should -BeLike 'ID! =*'
            ($Result.Changed | Where-Object { $_.Kind -eq 'Argument' }).Online | Should -BeLike 'String =*'
            ($Result.Changed | Where-Object { $_.Kind -eq 'Field' }).Name | Should -Be 'Query.counts'
        }

        It "Finds an added enum value & a deprecated field" {
            $Path = New-ReferenceSpec -Name 'enum.json' -Change { param($S)
                $S.types[1].enumValues += [PSCustomObject]@{ name = 'manual'; description = $null; isDeprecated = $false; deprecationReason = $null }
                $S.types[0].fields[1].isDeprecated = $true
                $S.types[0].fields[1].deprecationReason = 'Use station'
            }
            $Result = & $TestScript -ReferencePath $Path
            ($Result.Added | ForEach-Object { "$($_.Kind):$($_.Name)" }) | Should -Be @('EnumValue:RecordingMode.manual')
            ($Result.Changed | Where-Object { $_.Name -eq 'Query.counts' }).Online | Should -BeLike '*deprecated(Use station)*'
        }

        It "Finds an added mutation type" {
            $Path = New-ReferenceSpec -Name 'mutation.json' -Change { param($S) $S.mutationType = [PSCustomObject]@{ name = 'Mutation' } }
            $Result = & $TestScript -ReferencePath $Path
            ($Result.Changed | ForEach-Object { "$($_.Kind):$($_.Name)" }) | Should -Be @('Root:mutation')
        }

        It "Throws with -FailOnDifference" {
            $Path = New-ReferenceSpec -Name 'fail.json' -Change { param($S) $S.types[0].fields = @($S.types[0].fields[0]) }
            { & $TestScript -ReferencePath $Path -FailOnDifference } | Should -Throw '*different*'
        }

        It "Throws when the reference schema does not exist" {
            { & $TestScript -ReferencePath (Join-Path $RepoPath 'missing.json') } | Should -Throw '*not found*'
        }

        It "Throws when the reference file is not an introspection result" {
            $Path = Join-Path -Path $RepoPath -ChildPath 'notschema.json'
            [System.IO.File]::WriteAllText($Path, '{ "openapi": "3.0.0" }')
            { & $TestScript -ReferencePath $Path } | Should -Throw '*not a GraphQL introspection result*'
        }

    }

    Context "Online" {

        It "Sends the introspection query of Get-BirdWeatherGraphQLSpec.ps1 as a POST" {
            Mock Invoke-WebRequest { [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($BaseSpec)) } }

            $Result = & $TestScript -Uri 'https://app.birdweather.com/graphql'

            $Result.Identical | Should -BeTrue
            $Result.Source | Should -Be 'https://app.birdweather.com/graphql'
            Should -Invoke Invoke-WebRequest -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'POST' -and ([System.Text.Encoding]::UTF8.GetString($Body) | ConvertFrom-Json).query -like 'query IntrospectionQuery*'
            }
        }

    }

    Context "Updating the local schema" {

        It "Does not change anything with -WhatIf" -Skip:(-not $IsPowerShell7) {
            $Before = (Get-FileHash -Path $LocalPath).Hash
            $Path = New-ReferenceSpec -Name 'whatif.json' -Change { param($S) $S.types[0].fields = @($S.types[0].fields[0]) }
            & $TestScript -ReferencePath $Path -UpdateLocal -WhatIf > $null
            (Get-FileHash -Path $LocalPath).Hash | Should -Be $Before
        }

        It "Replaces the local schema & copies the old schema to the archive" -Skip:(-not $IsPowerShell7) {
            $Before = (Get-FileHash -Path $LocalPath).Hash
            $Path = New-ReferenceSpec -Name 'update.json' -Change { param($S) $S.types[0].fields = @($S.types[0].fields[0]) }

            $Result = & $TestScript -ReferencePath $Path -UpdateLocal

            $Result.Updated | Should -BeTrue
            (& $TestScript -ReferencePath $Path).Identical | Should -BeTrue
            $Result.ArchivePath | Should -Exist
            (Get-FileHash -Path $Result.ArchivePath).Hash | Should -Be $Before
        }

        It "Requires PowerShell 7 for -UpdateLocal" -Skip:$IsPowerShell7 {
            { & $TestScript -ReferencePath $LocalPath -UpdateLocal } | Should -Throw '*PowerShell 7*'
        }

        It "Does not touch the schema of the repository" {
            $RealSpec = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json'
            $RealSpec | Should -Exist
            (Get-Item -Path $RealSpec).Length | Should -BeGreaterThan 50000
        }

    }

}
