<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-PublicFunctions.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Generates the public functions of the REST & the GraphQL API & keeps the module files in sync

.DESCRIPTION
    The New-PublicFunctions.ps1 script runs the generators of both APIs

        - build\REST\New-RESTPublicFunctions.ps1       (OpenAPI spec    -> Public\REST)
        - build\GraphQL\New-GraphQLPublicFunctions.ps1 (GraphQL schema  -> Public\GraphQL)

    It then keeps the following files in sync with every script of the module (Private, generated Public, & the
    hand written Public\GraphQL\Custom functions)
        - Celerium.BirdWeather.psd1 (NestedModules, FunctionsToExport, & AliasesToExport)
        - docs\endpoints.csv (every endpoint & operation, regardless of method)

    The files are written in a fixed (ordinal) order with LF line endings so that running the script twice, or on
    another operating system, creates identical files

    Files that are no longer generated are moved to the archive folder (build\Archive\<date>), nothing is deleted

.PARAMETER ModuleName
    The name of the module to generate functions for

    Example: Celerium.BirdWeather

.PARAMETER GitHubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.EXAMPLE
    .\New-PublicFunctions.ps1

    Regenerates every public function, the module manifest entries, & the endpoints.csv file

.EXAMPLE
    .\New-PublicFunctions.ps1 -WhatIf

    Shows what would be generated without writing any files

.INPUTS
    N/A

.OUTPUTS
    String

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 7.0

#Region     [ Parameters ]

[CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ModuleName = 'Celerium.BirdWeather',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$GitHubPageUri = 'https://celerium.github.io/Celerium.BirdWeather'
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath       = Split-Path -Path $PSScriptRoot -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path $ModulePath -ChildPath 'Public'
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
$ManifestPath   = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
$CsvPath        = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'endpoints.csv'
$ArchivePath    = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')

$RestGenerator      = Join-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath 'REST') -ChildPath 'New-RESTPublicFunctions.ps1'
$GraphQLGenerator   = Join-Path -Path (Join-Path -Path $PSScriptRoot -ChildPath 'GraphQL') -ChildPath 'New-GraphQLPublicFunctions.ps1'

foreach ($Generator in $RestGenerator, $GraphQLGenerator) {
    if (-not (Test-Path -Path $Generator -PathType Leaf)) { throw "The generator was not found at [ $Generator ]" }
}

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function Get-OrdinalSortedItem {
    # Sorting that gives the same result on every operating system & culture
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    $List = [System.Collections.Generic.List[object]]::new()
    foreach ($Item in $Items) { $List.Add([PSCustomObject]@{ Key = [string]($Item | ForEach-Object -Process $Key); Item = $Item }) }

    $Comparer = [System.Comparison[object]]{ param($A, $B) [string]::CompareOrdinal($A.Key, $B.Key) }
    $List.Sort($Comparer)

    return @($List | ForEach-Object { $_.Item })
}

function Get-ScriptFunction {
    # Every function & alias that is defined in the files
    param ([object[]]$File)

    foreach ($Item in $File) {
        $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Item.FullName, [ref]$null, [ref]$null)
        foreach ($Function in $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }) {
            [PSCustomObject]@{
                Name    = $Function.Name
                File    = $Item
                Aliases = @(foreach ($Attribute in $Function.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq 'Alias' }) { foreach ($Argument in $Attribute.PositionalArguments) { $Argument.Value } })
            }
        }
    }
}

#EndRegion  [ Helper Functions ]

#Region     [ Generate Functions ]

Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Generating the REST functions"

$GeneratorParams = @{
    ModuleName      = $ModuleName
    GitHubPageUri   = $GitHubPageUri
    ArchivePath     = $ArchivePath
    WhatIf          = [bool]$WhatIfPreference
    Verbose         = ($VerbosePreference -eq 'Continue')
}

$RestRows = @(& $RestGenerator @GeneratorParams)

Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Generating the GraphQL functions"

$GraphQLRows = @(& $GraphQLGenerator @GeneratorParams)

#EndRegion  [ Generate Functions ]

#Region     [ Manifest & CSV ]

Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Updating module manifest & endpoints.csv"

$PrivateFiles   = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse -File) -Key { $_.FullName.Substring($PrivatePath.Length + 1) -replace '\\', '/' })
$PublicFiles    = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PublicPath -Filter '*.ps1' -Recurse -File) -Key { $_.FullName.Substring($PublicPath.Length + 1) -replace '\\', '/' })

$PrivateFunctions   = @(Get-ScriptFunction -File $PrivateFiles)
$PublicFunctions    = @(Get-ScriptFunction -File $PublicFiles)

$ModuleFileEntries = @(
    foreach ($File in $PrivateFiles) { 'Private/' + (($File.FullName.Substring($PrivatePath.Length + 1)) -replace '\\', '/') }
    foreach ($File in $PublicFiles) { 'Public/' + (($File.FullName.Substring($PublicPath.Length + 1)) -replace '\\', '/') }
)

$NestedModules      = ($ModuleFileEntries | ForEach-Object { "                    '$_'" }) -join ",`n"
$ExportedFunctions  = (@(Get-OrdinalSortedItem -Items @(@($PrivateFunctions.Name) + @($PublicFunctions.Name) | Select-Object -Unique)) | ForEach-Object { "        '$_'" }) -join ",`n"

# Every function gets a short alias, Get-BirdWeatherRESTStationStats -> Get-BWRStationStats & Get-BirdWeatherGraphQLStations -> Get-BWGStations
$AllAliases         = @(@($PrivateFunctions.Aliases) + @($PublicFunctions.Aliases) | Select-Object -Unique)
$ExportedAliases    = (@(Get-OrdinalSortedItem -Items $AllAliases) | ForEach-Object { "        '$_'" }) -join ",`n"

if ($PSCmdlet.ShouldProcess($ManifestPath, 'Update NestedModules, FunctionsToExport, & AliasesToExport')) {

    $Manifest = [System.IO.File]::ReadAllText($ManifestPath)

    $Manifest = [regex]::Replace($Manifest, '(?s)    NestedModules = .*?(?=\r?\n\r?\n    # Functions to export)', "    NestedModules = @(`n$NestedModules`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    FunctionsToExport = .*?(?=\r?\n\r?\n    # Cmdlets to export)', "    FunctionsToExport = @(`n$ExportedFunctions`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    AliasesToExport = .*?(?=\r?\n\r?\n    # List of all modules)', "    AliasesToExport = @(`n$ExportedAliases`n    )")

    [System.IO.File]::WriteAllText($ManifestPath, $Manifest, $Utf8NoBom)

}

# endpoints.csv
$CsvRows = [System.Collections.Generic.List[object]]::new()

foreach ($Function in $PrivateFunctions) {

    $Method = switch -Regex ($Function.Name) {
        '^(Get|Test|Invoke|ConvertTo|Import)-'          { 'GET' }
        '^Remove-'                                      { 'DELETE' }
        default                                         { 'PUT' }
    }

    $CsvRows.Add([PSCustomObject]@{ Category = 'Internal'; EndpointUri = ''; Method = $Method; Function = $Function.Name; Example = 'N/A'; Complete = 'Yes'; Notes = '' })

}

foreach ($Row in @($RestRows) + @($GraphQLRows)) { $CsvRows.Add($Row) }

if ($PSCmdlet.ShouldProcess($CsvPath, 'Update endpoints.csv')) {
    # Written with LF line endings on every platform so that the generated file is identical on Windows, Linux, & macOS
    $CsvText = (@($CsvRows | ConvertTo-Csv -NoTypeInformation -UseQuotes AsNeeded) -join "`n") + "`n"
    [System.IO.File]::WriteAllText($CsvPath, $CsvText, $Utf8NoBom)
}

#EndRegion  [ Manifest & CSV ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$RestCount      = @($RestRows | Where-Object { $_.Function }).Count
$GraphQLCount   = @($GraphQLRows | Where-Object { $_.Function }).Count

Write-Output "Tracked [ $($CsvRows.Count ) ] rows in endpoints.csv ([ $RestCount ] REST & [ $GraphQLCount ] GraphQL functions, [ $($PrivateFunctions.Count) ] private functions), exported [ $(@($PrivateFunctions).Count + @($PublicFunctions).Count) ] functions"
