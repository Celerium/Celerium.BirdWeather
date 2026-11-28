<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-BirdWeatherGraphQLSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Downloads the latest BirdWeather GraphQL schema to the docs folder

.DESCRIPTION
    The Get-BirdWeatherGraphQLSpec.ps1 script sends the standard GraphQL introspection query to the
    public BirdWeather GraphQL API (https://app.birdweather.com/graphql) and saves the result to
    docs\BirdWeatherGraphQL.json, which is the file the public functions are generated from

    BirdWeather does not publish an OpenAPI spec, the introspection result is the GraphQL equivalent.
    The introspection query is a read-only query & does not need an API token

    The script never overwrites a different file without keeping it. When the file already exists
    & is different, the existing file is copied to build\Archive\<date> first. When the existing file
    is identical nothing is changed

    After a download run New-PublicFunctions.ps1 to regenerate the functions

    PowerShell 7+ is required so that the saved JSON file is identical on Windows, Linux, & macOS

.PARAMETER Uri
    Url of the BirdWeather GraphQL endpoint

    By default the BIRDWEATHERGRAPHQL_BASE_URI environment variable is used (<BIRDWEATHERGRAPHQL_BASE_URI>/graphql),
    if it is not set https://app.birdweather.com/graphql is used

.PARAMETER ReferencePath
    Uses a local introspection result (JSON) instead of downloading one, helpful for testing or offline use

.PARAMETER FileName
    The name of the saved file

    Default value: BirdWeatherGraphQL.json

.PARAMETER OutputPath
    The folder to save the schema in

    Default value: the docs folder of the repository

.EXAMPLE
    .\Get-BirdWeatherGraphQLSpec.ps1

    Downloads the online schema & saves it as docs\BirdWeatherGraphQL.json

.EXAMPLE
    .\Get-BirdWeatherGraphQLSpec.ps1 -ReferencePath .\schema.json -Verbose

    Saves a local copy of the schema & shows the progress

.EXAMPLE
    .\Get-BirdWeatherGraphQLSpec.ps1 -WhatIf

    Shows what would be saved without writing any files

.INPUTS
    N/A

.OUTPUTS
    [PSCustomObject] with the status (Created, Replaced, Unchanged), path, & number of types & queries

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 7.0

#Region     [ Parameters ]

[CmdletBinding(DefaultParameterSetName = 'Online', SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false, ParameterSetName = 'Online')]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [Parameter(Mandatory = $true, ParameterSetName = 'File')]
        [ValidateNotNullOrEmpty()]
        [string]$ReferencePath,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$FileName = 'BirdWeatherGraphQL.json',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$OutputPath
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent
if (-not $OutputPath) { $OutputPath = Join-Path -Path $RootPath -ChildPath 'docs' }

if ($PSCmdlet.ParameterSetName -eq 'Online' -and -not $Uri) {
    $Uri = if ($env:BIRDWEATHERGRAPHQL_BASE_URI) { ([System.Uri]$env:BIRDWEATHERGRAPHQL_BASE_URI).GetLeftPart([System.UriPartial]::Authority) + '/graphql' }
           else { 'https://app.birdweather.com/graphql' }
}

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

# The standard GraphQL introspection query, the same fields that are stored in docs\BirdWeatherGraphQL.json
$IntrospectionQuery = @'
query IntrospectionQuery {
  __schema {
    queryType { name }
    mutationType { name }
    subscriptionType { name }
    types { ...FullType }
    directives { name description locations args { ...InputValue } }
  }
}
fragment FullType on __Type {
  kind name description
  fields(includeDeprecated: true) { name description args { ...InputValue } type { ...TypeRef } isDeprecated deprecationReason }
  inputFields { ...InputValue }
  interfaces { ...TypeRef }
  enumValues(includeDeprecated: true) { name description isDeprecated deprecationReason }
  possibleTypes { ...TypeRef }
}
fragment InputValue on __InputValue { name description type { ...TypeRef } defaultValue }
fragment TypeRef on __Type {
  kind name
  ofType { kind name ofType { kind name ofType { kind name ofType { kind name ofType { kind name ofType { kind name ofType { kind name } } } } } } }
}
'@

#EndRegion  [ Prerequisites ]

#Region     [ Download ]

Write-Verbose " - (1/3) - $(Get-Date -Format MM-dd-HH:mm) - Getting the schema"

if ($PSCmdlet.ParameterSetName -eq 'File') {

    if (-not (Test-Path -Path $ReferencePath -PathType Leaf)) { throw "The reference schema was not found at [ $ReferencePath ]" }

    $Source = $ReferencePath
    $Text   = [System.IO.File]::ReadAllText($ReferencePath, [System.Text.Encoding]::UTF8)

}
else {

    $Source = $Uri
    $Body   = ConvertTo-Json -InputObject @{ query = $IntrospectionQuery } -Compress

    # The introspection query is a read-only query, it is sent as a POST like every GraphQL query
    $InvokeParams = @{
        Uri             = $Uri
        Method          = 'POST'
        Body            = $Utf8NoBom.GetBytes($Body)
        ContentType     = 'application/json; charset=utf-8'
        Headers         = @{ Accept = 'application/json' }
        UseBasicParsing = $true
        ErrorAction     = 'Stop'
    }

    try { $Response = Invoke-WebRequest @InvokeParams }
    catch { throw "Unable to download the schema from [ $Uri ] - $($_.Exception.Message)" }

    $Text = [System.Text.Encoding]::UTF8.GetString($Response.RawContentStream.ToArray())

}

#EndRegion  [ Download ]

#Region     [ Validate ]

Write-Verbose " - (2/3) - $(Get-Date -Format MM-dd-HH:mm) - Validating the schema"

try { $Spec = $Text.TrimStart([char]0xFEFF) | ConvertFrom-Json -Depth 100 -ErrorAction Stop }
catch { throw "The schema from [ $Source ] is not valid JSON - $($_.Exception.Message)" }

if ($Spec.errors) { throw "The introspection query to [ $Source ] returned errors - $(($Spec.errors | ForEach-Object { $_.message }) -join '; ')" }

$Schema = $Spec.data.__schema
if (-not $Schema -or -not $Schema.queryType.name) { throw "The file from [ $Source ] is not a GraphQL introspection result, it does not have a data.__schema.queryType value" }
if (@($Schema.types).Count -eq 0) { throw "The schema from [ $Source ] does not have any types" }

# The same formatting is used on every platform, LF line endings & a final new line
$Json       = ((ConvertTo-Json -InputObject $Spec -Depth 100) -replace "`r`n", "`n") + "`n"
$FilePath   = Join-Path -Path $OutputPath -ChildPath $FileName
$Bytes      = $Utf8NoBom.GetBytes($Json)

$QueryType  = $Schema.types | Where-Object { $_.name -eq $Schema.queryType.name } | Select-Object -First 1
$Mutation   = if ($Schema.mutationType.name) { $Schema.types | Where-Object { $_.name -eq $Schema.mutationType.name } | Select-Object -First 1 } else { $null }

#EndRegion  [ Validate ]

#Region     [ Save ]

Write-Verbose " - (3/3) - $(Get-Date -Format MM-dd-HH:mm) - Saving [ $FilePath ]"

$Status      = 'Created'
$ArchiveFile = $null

if (Test-Path -Path $FilePath -PathType Leaf) {

    # Line endings are ignored so that a checkout with CRLF line endings is not reported as different
    $Existing   = ([System.IO.File]::ReadAllText($FilePath, [System.Text.Encoding]::UTF8)).TrimStart([char]0xFEFF) -replace "`r`n", "`n"
    $Status     = if ($Existing -ceq $Json) { 'Unchanged' } else { 'Replaced' }

}

if ($Status -eq 'Replaced') {

    # The previous file is kept so that nothing is lost
    $ArchiveFolder  = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')
    $ArchiveFile    = Join-Path -Path $ArchiveFolder -ChildPath $FileName

    if ($PSCmdlet.ShouldProcess($FilePath, "Replace with the new schema (the existing file is copied to [ $ArchiveFile ])")) {
        New-Item -Path $ArchiveFolder -ItemType Directory -Force > $null
        Copy-Item -Path $FilePath -Destination $ArchiveFile -Force
        [System.IO.File]::WriteAllBytes($FilePath, $Bytes)
    }
    else { $ArchiveFile = $null }

}
elseif ($Status -eq 'Created') {

    if ($PSCmdlet.ShouldProcess($FilePath, 'Save the schema')) {
        if (-not (Test-Path -Path $OutputPath -PathType Container)) { New-Item -Path $OutputPath -ItemType Directory -Force > $null }
        [System.IO.File]::WriteAllBytes($FilePath, $Bytes)
    }

}

#EndRegion  [ Save ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

[PSCustomObject]@{
    Status      = $Status
    Path        = $FilePath
    Types       = @($Schema.types).Count
    Queries     = @($QueryType.fields).Count
    Mutations   = if ($Mutation) { @($Mutation.fields).Count } else { 0 }
    Source      = $Source
    ArchivePath = $ArchiveFile
}
