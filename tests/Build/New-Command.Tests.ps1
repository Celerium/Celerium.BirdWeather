<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-Command.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the build\New-Command.ps1 script

.DESCRIPTION
    Pester tests that run the generators on a temporary copy of the repository & verify that

        - running the script twice creates identical files
        - the generated files are the files that are committed in the repository
        - the manifest & endpoints.csv are updated for both APIs
        - files that are no longer generated are moved to the archive folder & never deleted
        - the hand written functions in Public\GraphQL\Custom are never changed
        - -WhatIf does not write anything

    Nothing in the repository is changed & no request is sent to BirdWeather

.PARAMETER ModuleName
    The name of the local module

.PARAMETER Version
    The version of the local module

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
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    # The generators need PowerShell 7+, Windows PowerShell 5.1 runs them in a pwsh process when it is installed
    $NoPwsh = -not (Get-Command -Name pwsh -ErrorAction SilentlyContinue)
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $RootPath   = Get-TestRootPath
    $Pwsh       = (Get-Command -Name pwsh -ErrorAction SilentlyContinue).Source

    # Safety net so that a test can never make a real request
    Mock Invoke-WebRequest { throw 'Unexpected un-mocked request' }
    Mock Invoke-RestMethod { throw 'Unexpected un-mocked request' }

    function New-TestRepository {
        # Copies the files that the generators need to a temporary repository
        $Path = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath "$ModuleName`_GeneratorTest_$([guid]::NewGuid().ToString('N'))"

        New-Item -Path $Path -ItemType Directory > $null
        New-Item -Path (Join-Path -Path $Path -ChildPath 'docs') -ItemType Directory > $null

        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath $ModuleName) -Destination (Join-Path -Path $Path -ChildPath $ModuleName) -Recurse
        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath 'build') -Destination (Join-Path -Path $Path -ChildPath 'build') -Recurse -Exclude 'Archive', $ModuleName, '*_Results.xml'
        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath 'build\REST') -Destination (Join-Path -Path $Path -ChildPath 'build\REST') -Recurse -Force
        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath 'build\GraphQL') -Destination (Join-Path -Path $Path -ChildPath 'build\GraphQL') -Recurse -Force

        foreach ($File in Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'docs') -Filter 'BirdWeather*.json' -File) { Copy-Item -Path $File.FullName -Destination (Join-Path -Path $Path -ChildPath 'docs') }
        Copy-Item -Path (Join-Path -Path $RootPath -ChildPath 'docs\endpoints.csv') -Destination (Join-Path -Path $Path -ChildPath 'docs')

        return $Path
    }

    function Invoke-TestGenerator {
        param ([string]$Repository, [switch]$WhatIf)

        $Arguments = @('-NoProfile', '-NonInteractive', '-File', (Join-Path -Path $Repository -ChildPath 'build\New-Command.ps1'))
        if ($WhatIf) { $Arguments += '-WhatIf' }

        $Output = & $Pwsh @Arguments 2>&1
        if ($LASTEXITCODE -ne 0) { throw "The generator failed - $($Output | Out-String)" }
        return $Output
    }

    function Get-TestFileHash {
        # A hash of the file names & the content of the module folder & the endpoints.csv file
        param ([string]$Repository)

        $Files = @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName) -Recurse -File) + @(Get-Item -Path (Join-Path -Path $Repository -ChildPath 'docs\endpoints.csv'))
        $Lines = foreach ($File in ($Files | Sort-Object -Property FullName)) {
            "$($File.FullName.Substring($Repository.Length))|$((Get-FileHash -Path $File.FullName -Algorithm SHA256).Hash)"
        }
        return (($Lines -join "`n"))
    }

    $Repository = New-TestRepository

}

AfterAll {
    if ($Repository -and (Test-Path -Path $Repository)) { Remove-Item -Path $Repository -Recurse -Force -ErrorAction SilentlyContinue }
}

Describe "Testing the [ New-Command ] script with [ $PesterTestName ]" -Tag @('build', 'generator') -Skip:$NoPwsh {

    Context "Running the generators" {

        It "Creates the files that are committed in the repository" {
            $Before = Get-TestFileHash -Repository $Repository

            $Output = Invoke-TestGenerator -Repository $Repository
            ($Output | Out-String) | Should -Match 'Tracked \[ \d+ \] rows'

            Get-TestFileHash -Repository $Repository | Should -Be $Before
        }

        It "Creates identical files when it is run a second time" {
            $First = Get-TestFileHash -Repository $Repository

            Invoke-TestGenerator -Repository $Repository > $null

            Get-TestFileHash -Repository $Repository | Should -Be $First
        }

        It "Creates files with LF line endings & without a BOM" {
            $Files = @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName) -Recurse -File -Include '*.ps1', '*.psd1') + @(Get-Item -Path (Join-Path -Path $Repository -ChildPath 'docs\endpoints.csv'))

            foreach ($File in $Files) {
                $Bytes = [System.IO.File]::ReadAllBytes($File.FullName)
                if ($Bytes.Length -ge 3) { ($Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) | Should -BeFalse -Because "[ $($File.Name) ] must not have a BOM" }
                ([System.Text.Encoding]::UTF8.GetString($Bytes)).Contains("`r") | Should -BeFalse -Because "[ $($File.Name) ] must use LF line endings"
            }
        }

        It "Generates the functions of both APIs in their own folder" {
            @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST') -Recurse -Filter '*.ps1').Count | Should -BeGreaterThan 0
            @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL') -Recurse -Filter '*.ps1').Count | Should -BeGreaterThan 0

            foreach ($File in Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST') -Recurse -Filter '*.ps1') { $File.Name | Should -BeLike '*-BirdWeatherREST*' }
            foreach ($File in Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL') -Recurse -Filter '*.ps1') { $File.Name | Should -BeLike '*-BirdWeatherGraphQL*' }
        }

        It "Uses the new site paths in the help links" {
            $Rest    = Get-Content -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST' | Join-Path -ChildPath 'Stations' | Join-Path -ChildPath 'Get-BirdWeatherRESTStationStats.ps1') -Raw
            $GraphQL = Get-Content -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL' | Join-Path -ChildPath 'Stations' | Join-Path -ChildPath 'Get-BirdWeatherGraphQLStation.ps1') -Raw

            $Rest    | Should -BeLike '*https://celerium.github.io/Celerium.BirdWeather/site/REST/Stations/Get-BirdWeatherRESTStationStats.html*'
            $GraphQL | Should -BeLike '*https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStation.html*'
        }

        It "Calls the dispatcher with the API of the folder" {
            foreach ($File in Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST') -Recurse -Filter '*.ps1') { (Get-Content -Path $File.FullName -Raw) | Should -BeLike '*Invoke-BirdWeatherRequest -Api REST @InvokeParams*' }
            foreach ($File in Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL') -Recurse -Filter '*.ps1' | Where-Object { $_.Directory.Name -ne 'Custom' }) { (Get-Content -Path $File.FullName -Raw) | Should -BeLike '*Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams*' }
        }

    }

    Context "Manifest & endpoints.csv" {

        It "Lists every script of the module in the manifest in a fixed order" {
            $Manifest   = Import-PowerShellDataFile -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath "$ModuleName.psd1")
            $Files      = @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Private'), (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public') -Recurse -Filter '*.ps1')

            $Manifest.NestedModules.Count | Should -Be $Files.Count
            $Manifest.NestedModules | Should -Contain 'Private/Shared/ApiCalls/Invoke-BirdWeatherRequest.ps1'
            $Manifest.NestedModules | Should -Contain 'Public/GraphQL/Custom/Get-BirdWeatherGraphQLQuery.ps1'

            # Private files first, then the public files, both in ordinal order
            $Private    = @($Manifest.NestedModules | Where-Object { $_ -like 'Private/*' })
            $Public     = @($Manifest.NestedModules | Where-Object { $_ -like 'Public/*' })
            $Manifest.NestedModules | Should -Be (@($Private) + @($Public))
            $Sorted = [string[]]@($Public); [System.Array]::Sort($Sorted, [System.StringComparer]::Ordinal)
            $Public | Should -Be $Sorted
        }

        It "Exports the functions & aliases of both APIs" {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath "$ModuleName.psd1")

            $Manifest.FunctionsToExport | Should -Contain 'Get-BirdWeatherRESTStationStats'
            $Manifest.FunctionsToExport | Should -Contain 'Get-BirdWeatherGraphQLStation'
            $Manifest.FunctionsToExport | Should -Contain 'Invoke-BirdWeatherRequest'
            $Manifest.AliasesToExport | Should -Contain 'Get-BWRStationStats'
            $Manifest.AliasesToExport | Should -Contain 'Get-BWGStation'
            $Manifest.AliasesToExport | Should -Contain 'Add-BWAPIKey'
            $Manifest.FunctionsToExport | Should -Not -Contain '*'
        }

        It "Tracks the functions of both APIs with a category that starts with the API" {
            $Rows = @(Import-Csv -Path (Join-Path -Path $Repository -ChildPath 'docs\endpoints.csv'))

            @($Rows | Where-Object { $_.Category -eq 'Internal' }).Count | Should -BeGreaterThan 0
            @($Rows | Where-Object { $_.Category -like 'REST/*' }).Count | Should -BeGreaterThan 0
            @($Rows | Where-Object { $_.Category -like 'GraphQL/*' }).Count | Should -BeGreaterThan 0
            @($Rows | Where-Object { $_.Category -notlike 'REST/*' -and $_.Category -notlike 'GraphQL/*' -and $_.Category -ne 'Internal' }).Count | Should -Be 0
        }

    }

    Context "Files that are no longer generated" {

        BeforeAll {
            $StaleRest      = Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST' | Join-Path -ChildPath 'Stations' | Join-Path -ChildPath 'Get-BirdWeatherRESTRemovedEndpoint.ps1'
            $StaleGraphQL   = Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL' | Join-Path -ChildPath 'Counts' | Join-Path -ChildPath 'Get-BirdWeatherGraphQLRemovedQuery.ps1'
            $CustomFile     = Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'GraphQL' | Join-Path -ChildPath 'Custom' | Join-Path -ChildPath 'Get-BirdWeatherGraphQLMyQuery.ps1'
            $CustomText     = "function Get-BirdWeatherGraphQLMyQuery {`n    [CmdletBinding()]`n    [Alias('Get-BWGMyQuery')]`n    param ()`n    'custom'`n}`n"

            [System.IO.File]::WriteAllText($StaleRest, "function Get-BirdWeatherRESTRemovedEndpoint {`n    'old'`n}`n")
            [System.IO.File]::WriteAllText($StaleGraphQL, "function Get-BirdWeatherGraphQLRemovedQuery {`n    'old'`n}`n")
            [System.IO.File]::WriteAllText($CustomFile, $CustomText)

            Invoke-TestGenerator -Repository $Repository > $null
        }

        It "Moves a REST file that is no longer generated to the archive folder" {
            $StaleRest | Should -Not -Exist
            @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath 'build\Archive') -Recurse -Filter 'Get-BirdWeatherRESTRemovedEndpoint.ps1').Count | Should -Be 1
        }

        It "Moves a GraphQL file that is no longer generated to the archive folder" {
            $StaleGraphQL | Should -Not -Exist
            @(Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath 'build\Archive') -Recurse -Filter 'Get-BirdWeatherGraphQLRemovedQuery.ps1').Count | Should -Be 1
        }

        It "Keeps the content of an archived file" {
            $Archived = Get-ChildItem -Path (Join-Path -Path $Repository -ChildPath 'build\Archive') -Recurse -Filter 'Get-BirdWeatherRESTRemovedEndpoint.ps1' | Select-Object -First 1
            (Get-Content -Path $Archived.FullName -Raw) | Should -BeLike "*'old'*"
        }

        It "Does not list an archived file in the manifest" {
            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath "$ModuleName.psd1")
            ($Manifest.NestedModules -join '|') | Should -Not -BeLike '*RemovedEndpoint*'
            ($Manifest.NestedModules -join '|') | Should -Not -BeLike '*RemovedQuery*'
        }

        It "Never changes or archives a hand written function in the Custom folder" {
            $CustomFile | Should -Exist
            (Get-Content -Path $CustomFile -Raw) | Should -Be $CustomText

            $Manifest = Import-PowerShellDataFile -Path (Join-Path -Path $Repository -ChildPath $ModuleName | Join-Path -ChildPath "$ModuleName.psd1")
            $Manifest.NestedModules | Should -Contain 'Public/GraphQL/Custom/Get-BirdWeatherGraphQLMyQuery.ps1'
            $Manifest.FunctionsToExport | Should -Contain 'Get-BirdWeatherGraphQLMyQuery'
            $Manifest.AliasesToExport | Should -Contain 'Get-BWGMyQuery'
        }

        It "Tracks a hand written function with the GraphQL/Custom category" {
            $Rows = @(Import-Csv -Path (Join-Path -Path $Repository -ChildPath 'docs\endpoints.csv'))
            ($Rows | Where-Object { $_.Function -eq 'Get-BirdWeatherGraphQLMyQuery' }).Category | Should -Be 'GraphQL/Custom'
        }

        It "Does not archive anything else when the generated files are up to date" {
            $Archive = Join-Path -Path $Repository -ChildPath 'build\Archive'
            $Before  = @(Get-ChildItem -Path $Archive -Recurse -File).Count

            Remove-Item -Path $CustomFile -Force
            Invoke-TestGenerator -Repository $Repository > $null

            @(Get-ChildItem -Path $Archive -Recurse -File).Count | Should -Be $Before -Because 'a custom function that is removed by hand is not archived & a function that is generated is never archived'
            $CustomFile | Should -Not -Exist
        }

    }

    Context "Using -WhatIf" {

        It "Does not change any file" {
            $Repository2 = New-TestRepository
            try {
                $StaleFile = Join-Path -Path $Repository2 -ChildPath $ModuleName | Join-Path -ChildPath 'Public' | Join-Path -ChildPath 'REST' | Join-Path -ChildPath 'Stations' | Join-Path -ChildPath 'Get-BirdWeatherRESTWhatIfFile.ps1'
                [System.IO.File]::WriteAllText($StaleFile, "function Get-BirdWeatherRESTWhatIfFile {`n}`n")

                $Before = Get-TestFileHash -Repository $Repository2
                Invoke-TestGenerator -Repository $Repository2 -WhatIf > $null

                Get-TestFileHash -Repository $Repository2 | Should -Be $Before
                $StaleFile | Should -Exist
                Join-Path -Path $Repository2 -ChildPath 'build\Archive' | Should -Not -Exist
            }
            finally { Remove-Item -Path $Repository2 -Recurse -Force -ErrorAction SilentlyContinue }
        }

    }

}
