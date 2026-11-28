<#
.NOTES
    Copyright 1990-2025 Celerium

    NAME: Celerium.BirdWeather.Tests.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2023-04-1
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Pester tests for the Celerium.BirdWeather module manifest file

.DESCRIPTION
    Pester tests for the Celerium.BirdWeather module manifest file

.PARAMETER ModuleName
    The name of the local module to import

    Default value: Celerium.BirdWeather

.PARAMETER Version
    The version of the local module to import

    If the 'buildTarget' is set to 'built' this parameter is also used to find the built module

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.EXAMPLE
    Invoke-Pester -Path .\Celerium.BirdWeather.Tests.ps1

    Runs the tests against the manifest file

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

#Region     [ Parameters ]

#Available in Discovery & Run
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

#EndRegion  [ Parameters ]

#Region     [ Prerequisites ]

#Available in Describe and Context but NOT It
#Can be used in [ It ] with [ -TestCases @{ VariableName = $VariableName } ]
    BeforeDiscovery{
        $PesterTestName = (Get-Item -Path $PSCommandPath).Name
    }

#Available inside It but NOT Describe or Context
    BeforeAll {

        $TestsPath = $PSScriptRoot
        while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
        . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

        $RootPath       = Get-TestRootPath
        $ModulePath     = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
        $SourcePath     = Join-Path -Path $RootPath -ChildPath $ModuleName

        $ModulePsd1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
        $ModulePsm1     = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psm1"

        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

        $Module         = Get-Module -Name $ModuleName | Select-Object * -ExcludeProperty Definition
        $ModuleFiles    = Get-ChildItem -Path $ModulePath -File -Recurse

        # Every function in the source folders is expected to be exposed when the module is imported
        $SourceFiles        = @(Get-ChildItem -Path (Join-Path -Path $SourcePath -ChildPath 'Private'), (Join-Path -Path $SourcePath -ChildPath 'Public') -Filter '*.ps1' -Recurse)
        $SourceFunctions    = foreach ($File in $SourceFiles) {
                                $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
                                $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] } | ForEach-Object { $_.Name }
                            }

    }

    AfterAll{
        Remove-TestModule -ModuleName $ModuleName
    }

#EndRegion  [ Prerequisites ]

Describe "Testing the [ $BuildTarget ] version of [ $ModuleName ] with [ $PesterTestName ]" {

    Context "[ $ModuleName.psd1 ] general manifest data" {

        It "Manifest [ RootModule ] has valid data" {
            $Module.RootModule | Should -Be 'Celerium.BirdWeather.psm1'
        }

        It "Manifest [ ModuleVersion ] has valid data" {
            $Module.Version | Should -BeGreaterOrEqual $Version
        }

        It "Manifest [ GUID ] has valid data" {
            $Module.GUID | Should -Be 'c12491bc-0cb0-47a5-a4ab-5f7d96455a2e'
            $Module.GUID.ToString() | Should -Match '^c12'
        }

        It "Manifest [ Author ] has valid data" {
            $Module.Author | Should -Be 'David Schulte'
        }

        It "Manifest [ CompanyName ] has valid data" {
            $Module.CompanyName | Should -Be 'Celerium'
        }

        It "Manifest [ Copyright ] has valid data" {
            $Module.Copyright | Should -Be 'https://github.com/Celerium/Celerium.BirdWeather/blob/main/LICENSE'
        }

        It "Manifest [ Description ] is not empty" {
            $Module.Description | Should -Not -BeNullOrEmpty
        }

        It "Manifest [ PowerShellVersion ] has valid data" {
            $Module.PowerShellVersion | Should -BeGreaterOrEqual '5.1'
        }

        It "Manifest [ NestedModules ] has valid data" {
            switch ($BuildTarget) {
                'built'     { ($Module.NestedModules.Name | Measure-Object).Count | Should -Be 0 }
                'notBuilt'  { ($Module.NestedModules.Name | Measure-Object).Count | Should -Be $SourceFiles.Count }
            }
        }

        It "Manifest [ FunctionsToExport ] exposes every private & public function" {
            $Module.ExportedFunctions.Count | Should -Be $SourceFunctions.Count
            $Module.ExportedFunctions.Keys | Should -Not -Contain $null
            foreach ($Function in $SourceFunctions) {
                $Module.ExportedFunctions.Keys | Should -Contain $Function
            }
        }

        It "Manifest [ FunctionsToExport ] does not use a wildcard" {
            $Manifest = Import-PowerShellDataFile -Path $ModulePsd1
            $Manifest.FunctionsToExport | Should -Not -Contain '*'
            $Manifest.AliasesToExport | Should -Not -Contain '*'
        }

        It "Manifest [ CmdletsToExport ] is empty" {
            ($Module.ExportedCmdlets).Count |  Should -Be 0
        }

        It "Manifest [ VariablesToExport ] is empty" {
            ($Module.ExportedVariables).Count |  Should -Be 0
        }

        It "Manifest [ AliasesToExport ] has valid data" {
            $Module.ExportedAliases.Keys | Should -Contain 'Set-BirdWeatherAPIKey'
            $Module.ExportedAliases.Keys | Should -Contain 'Set-BirdWeatherBaseURI'
        }

        It "Manifest [ AliasesToExport ] keeps the base URI aliases of the BirdWeatherREST & BirdWeatherGraphQL modules" {
            foreach ($Alias in 'Add-BirdWeatherRESTBaseURI', 'Add-BirdWeatherGraphQLBaseURI', 'Add-BWRBaseURI', 'Add-BWGBaseURI') {
                $Module.ExportedAliases.Keys | Should -Contain $Alias
                $Module.ExportedAliases[$Alias].ReferencedCommand.Name | Should -Be 'Add-BirdWeatherBaseURI'
            }
        }

        It "Manifest [ AliasesToExport ] does not alias the API key functions of the BirdWeatherREST & BirdWeatherGraphQL modules" {
            foreach ($Alias in 'Add-BirdWeatherRESTAPIKey', 'Add-BirdWeatherGraphQLAPIKey', 'Add-BWRAPIKey', 'Add-BWGAPIKey') {
                $Module.ExportedAliases.Keys | Should -Not -Contain $Alias
            }
        }

        It "Every REST function has a short [ BWR ] alias" {
            $Functions = @($SourceFunctions | Where-Object { $_ -like '*-BirdWeatherREST*' })
            $Functions.Count | Should -BeGreaterThan 0
            foreach ($Function in $Functions) {
                $Alias = $Function -replace '-BirdWeatherREST', '-BWR'
                $Module.ExportedAliases.Keys | Should -Contain $Alias
                $Module.ExportedAliases[$Alias].ReferencedCommand.Name | Should -Be $Function
            }
        }

        It "Every GraphQL function has a short [ BWG ] alias" {
            $Functions = @($SourceFunctions | Where-Object { $_ -like '*-BirdWeatherGraphQL*' })
            $Functions.Count | Should -BeGreaterThan 0
            foreach ($Function in $Functions) {
                $Alias = $Function -replace '-BirdWeatherGraphQL', '-BWG'
                $Module.ExportedAliases.Keys | Should -Contain $Alias
                $Module.ExportedAliases[$Alias].ReferencedCommand.Name | Should -Be $Function
            }
        }

        It "Every shared function has a short [ BW ] alias" {
            $Functions = @($SourceFunctions | Where-Object { $_ -notlike '*-BirdWeatherREST*' -and $_ -notlike '*-BirdWeatherGraphQL*' })
            $Functions.Count | Should -BeGreaterThan 0
            foreach ($Function in $Functions) {
                $Alias = $Function -replace '-BirdWeather', '-BW'
                $Module.ExportedAliases.Keys | Should -Contain $Alias
                $Module.ExportedAliases[$Alias].ReferencedCommand.Name | Should -Be $Function
            }
        }

        It "Has the REST & GraphQL source folders" {
            Join-Path -Path $SourcePath -ChildPath 'Public/REST' | Should -Exist
            Join-Path -Path $SourcePath -ChildPath 'Public/GraphQL' | Should -Exist
            Join-Path -Path $SourcePath -ChildPath 'Public/GraphQL/Custom' | Should -Exist
        }

        It "Manifest [ Tags ] has valid data" {
            $Module.PrivateData.PSData.Tags | Should -Contain 'Celerium'
            $Module.PrivateData.PSData.Tags | Should -Contain 'BirdWeather'
            $Module.PrivateData.PSData.Tags | Should -Contain 'REST'
            $Module.PrivateData.PSData.Tags | Should -Contain 'GraphQL'
            ($Module.PrivateData.PSData.Tags).Count | Should -BeGreaterOrEqual 10
        }

        It "Manifest [ LicenseUri ] has valid data" {
            $Module.LicenseUri | Should -Be 'https://github.com/Celerium/Celerium.BirdWeather/blob/main/LICENSE'
        }

        It "Manifest [ ProjectUri ] has valid data" {
            $Module.ProjectUri  | Should -Be 'https://github.com/Celerium/Celerium.BirdWeather'
        }

        It "Manifest [ IconUri ] has valid data" {
            $Module.IconUri  | Should -Be 'https://raw.githubusercontent.com/Celerium/Celerium.BirdWeather/refs/heads/main/.github/images/PoSHGallery_Celerium.BirdWeather.png'
        }

        It "Manifest [ ReleaseNotes ] has valid data" {
            $Module.ReleaseNotes  | Should -Be 'https://github.com/Celerium/Celerium.BirdWeather/blob/main/README.md'
        }

        It "Manifest [ HelpInfoUri ] is empty" {
            $Module.HelpInfoUri | Should -BeNullOrEmpty
        }

    }

    Context "[ $ModuleName.psd1 ] module import test" {

        It "Module contains only PowerShell files & the REST OpenAPI spec & the GraphQL schema" {
            # The specs are stored in the docs folder & copied into the built module
            $Allowed = switch ($BuildTarget) {
                'built'     { @('.ps1', '.psm1', '.psd1', '.json') }
                'notBuilt'  { @('.ps1', '.psm1', '.psd1') }
            }
            ($ModuleFiles | Group-Object Extension).Name | ForEach-Object { $_ | Should -BeIn $Allowed }
        }

        It "Built module contains the REST OpenAPI spec" -Skip:($BuildTarget -ne 'built') {
            @($ModuleFiles | Where-Object { $_.Name -like 'BirdWeatherREST-*.json' }).Count | Should -Be 1
        }

        It "Built module contains the GraphQL schema" -Skip:($BuildTarget -ne 'built') {
            @($ModuleFiles | Where-Object { $_.Name -eq 'BirdWeatherGraphQL.json' }).Count | Should -Be 1
        }

        It "Module files exist" {
            $ModulePsd1 | Should -Exist
            $ModulePsm1 | Should -Exist
        }

        It "Should pass Test-ModuleManifest" {
            $ModulePsd1 | Test-ModuleManifest -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleManifest
            [bool]$ErrorModuleManifest | Should -Be $false
        }

        It "Should import successfully" {
            Import-Module $ModulePsd1 -Force -ErrorAction SilentlyContinue -ErrorVariable ErrorModuleImport
            [bool]$ErrorModuleImport | Should -Be $false
        }

        It "Works without any configuration by using the public BirdWeather uri" {
            $ConfigPath = Join-Path -Path $Home -ChildPath $(if (Test-IsWindowsPlatform) { 'Celerium.BirdWeather' } else { '.Celerium.BirdWeather' })
            if (Test-Path -Path $ConfigPath) { Set-ItResult -Skipped -Because 'a saved configuration exists on this system'; return }

            Remove-TestModule -ModuleName $ModuleName
            Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

            $BirdWeatherModuleBaseUri | Should -Be 'https://app.birdweather.com'
            Get-BirdWeatherBaseURI -Api REST | Should -Be 'https://app.birdweather.com/api/v1'
            Get-BirdWeatherBaseURI -Api GraphQL | Should -Be 'https://app.birdweather.com/graphql'
        }

    }

}
