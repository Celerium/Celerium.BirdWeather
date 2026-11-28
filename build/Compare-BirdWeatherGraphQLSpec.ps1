<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Compare-BirdWeatherGraphQLSpec.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Compares the local BirdWeather GraphQL schema with the online version

.DESCRIPTION
    The Compare-BirdWeatherGraphQLSpec.ps1 script sends the GraphQL introspection query to the public
    BirdWeather GraphQL API (https://app.birdweather.com/graphql) and compares the result with the local
    copy that is used to generate the public functions (docs\BirdWeatherGraphQL.json)

    The script reports the schema members that were added, removed, or changed:
        - Type          - a type, such as Station
        - Field         - a field of a type, such as Query.station or Station.detections
        - Argument      - an argument of a field, such as Query.station(id)
        - InputField    - a field of an input object, such as InputDuration.count
        - EnumValue     - a value of an enum, such as RecordingMode.live
        - Directive     - a directive, such as @deprecated

    A member is changed when its kind, type, default value, description, or deprecation is different

    Nothing is changed unless -UpdateLocal is used. With -UpdateLocal the local schema is replaced by
    the online schema with Get-BirdWeatherGraphQLSpec.ps1 & the old local schema is first copied to
    build\Archive\<date> so nothing is lost. After an update run New-PublicFunctions.ps1 to regenerate
    the functions

    The comparison works on Windows PowerShell 5.1, PowerShell 7+, Linux, & macOS. -UpdateLocal
    requires PowerShell 7+

    The schemas are compared by their content, so a schema that only differs in formatting or order
    is reported as identical

.PARAMETER LocalPath
    Path to the local GraphQL introspection result

    Default value: docs\BirdWeatherGraphQL.json

.PARAMETER Uri
    Url of the BirdWeather GraphQL endpoint

    By default the BIRDWEATHERGRAPHQL_BASE_URI environment variable is used (<BIRDWEATHERGRAPHQL_BASE_URI>/graphql),
    if it is not set https://app.birdweather.com/graphql is used

.PARAMETER ReferencePath
    Compares the local schema with another introspection result (JSON) instead of the online schema

.PARAMETER UpdateLocal
    Replaces the local schema with the online schema when they are different

    The previous local schema is copied to build\Archive\<date> first

.PARAMETER FailOnDifference
    Throws an error when the schemas are different so that a CI workflow or scheduled task fails

.EXAMPLE
    .\Compare-BirdWeatherGraphQLSpec.ps1

    Compares the local schema with the online schema & returns the differences

.EXAMPLE
    .\Compare-BirdWeatherGraphQLSpec.ps1 -ReferencePath .\schema.json -Verbose

    Compares the local schema with a local copy of the schema & shows the progress

.EXAMPLE
    .\Compare-BirdWeatherGraphQLSpec.ps1 -UpdateLocal

    Replaces the local schema with the online schema when they are different

.EXAMPLE
    .\Compare-BirdWeatherGraphQLSpec.ps1 -FailOnDifference

    Throws an error (non zero exit code) when the schemas are different

.INPUTS
    N/A

.OUTPUTS
    [PSCustomObject] with the Identical, Added, Removed, & Changed members

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>

#Region     [ Parameters ]

[CmdletBinding(DefaultParameterSetName = 'Online', SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$LocalPath,

        [Parameter(Mandatory = $false, ParameterSetName = 'Online')]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [Parameter(Mandatory = $true, ParameterSetName = 'File')]
        [ValidateNotNullOrEmpty()]
        [string]$ReferencePath,

        [Parameter(Mandatory = $false)]
        [switch]$UpdateLocal,

        [Parameter(Mandatory = $false)]
        [switch]$FailOnDifference
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath = Split-Path -Path $PSScriptRoot -Parent
if (-not $LocalPath) { $LocalPath = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json' }

if (-not (Test-Path -Path $LocalPath -PathType Leaf)) { throw "The local schema was not found at [ $LocalPath ]" }

if ($PSCmdlet.ParameterSetName -eq 'Online' -and -not $Uri) {
    $Uri = if ($env:BIRDWEATHERGRAPHQL_BASE_URI) { ([System.Uri]$env:BIRDWEATHERGRAPHQL_BASE_URI).GetLeftPart([System.UriPartial]::Authority) + '/graphql' }
           else { 'https://app.birdweather.com/graphql' }
}

if ($UpdateLocal -and $PSVersionTable.PSVersion.Major -lt 7) {
    throw '-UpdateLocal requires PowerShell 7+ so that the saved schema is identical on every platform'
}

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function Get-TypeText {
    # Returns the GraphQL notation of a type reference, such as [String!]!
    param ($Type)

    if ($null -eq $Type) { return '' }

    switch ($Type.kind) {
        'NON_NULL'  { return (Get-TypeText -Type $Type.ofType) + '!' }
        'LIST'      { return '[' + (Get-TypeText -Type $Type.ofType) + ']' }
        default     { return [string]$Type.name }
    }
}

function Get-DeprecationText {
    param ($Item)

    if ($Item.isDeprecated) { return " deprecated($($Item.deprecationReason))" }
    return ''
}

function Get-SchemaIndex {
    # Flattens the schema into a sorted list of members (key = signature), so that the order & formatting are ignored
    param ($Schema)

    $Index = @{}

    $Index['Root:query']        = [string]$Schema.queryType.name
    $Index['Root:mutation']     = [string]$Schema.mutationType.name
    $Index['Root:subscription'] = [string]$Schema.subscriptionType.name

    foreach ($Type in @($Schema.types)) {

        $Index["Type:$($Type.name)"] = "$($Type.kind) | $($Type.description)"

        foreach ($Field in @($Type.fields)) {
            if ($null -eq $Field) { continue }
            $Index["Field:$($Type.name).$($Field.name)"] = "$(Get-TypeText -Type $Field.type)$(Get-DeprecationText -Item $Field) | $($Field.description)"

            foreach ($Argument in @($Field.args)) {
                if ($null -eq $Argument) { continue }
                $Index["Argument:$($Type.name).$($Field.name)($($Argument.name))"] = "$(Get-TypeText -Type $Argument.type) = $($Argument.defaultValue) | $($Argument.description)"
            }
        }

        foreach ($InputField in @($Type.inputFields)) {
            if ($null -eq $InputField) { continue }
            $Index["InputField:$($Type.name).$($InputField.name)"] = "$(Get-TypeText -Type $InputField.type) = $($InputField.defaultValue) | $($InputField.description)"
        }

        foreach ($EnumValue in @($Type.enumValues)) {
            if ($null -eq $EnumValue) { continue }
            $Index["EnumValue:$($Type.name).$($EnumValue.name)"] = "$(Get-DeprecationText -Item $EnumValue) | $($EnumValue.description)"
        }

        foreach ($Interface in @($Type.interfaces)) {
            if ($null -eq $Interface) { continue }
            $Index["Interface:$($Type.name).$($Interface.name)"] = 'implements'
        }

        foreach ($Possible in @($Type.possibleTypes)) {
            if ($null -eq $Possible) { continue }
            $Index["PossibleType:$($Type.name).$($Possible.name)"] = 'possible'
        }

    }

    foreach ($Directive in @($Schema.directives)) {
        if ($null -eq $Directive) { continue }
        $Arguments = @($Directive.args | Where-Object { $null -ne $_ } | ForEach-Object { "$($_.name): $(Get-TypeText -Type $_.type) = $($_.defaultValue)" }) -join ', '
        $Index["Directive:$($Directive.name)"] = "$(@($Directive.locations) -join ',') ($Arguments) | $($Directive.description)"
    }

    return $Index
}

function ConvertTo-SchemaObject {
    param ([string]$Text, [string]$Source)

    try { $Spec = $Text.TrimStart([char]0xFEFF) | ConvertFrom-Json -ErrorAction Stop }
    catch { throw "The schema from [ $Source ] is not valid JSON - $($_.Exception.Message)" }

    if ($Spec.errors) { throw "The introspection query to [ $Source ] returned errors - $(($Spec.errors | ForEach-Object { $_.message }) -join '; ')" }
    if (-not $Spec.data -or -not $Spec.data.__schema -or -not $Spec.data.__schema.queryType) {
        throw "The file from [ $Source ] is not a GraphQL introspection result, it does not have a data.__schema.queryType value"
    }

    return $Spec.data.__schema
}

#EndRegion  [ Helper Functions ]

#Region     [ Download ]

Write-Verbose " - (1/4) - $(Get-Date -Format MM-dd-HH:mm) - Getting the reference schema"

$LocalSchema = ConvertTo-SchemaObject -Text ([System.IO.File]::ReadAllText($LocalPath, [System.Text.Encoding]::UTF8)) -Source $LocalPath

if ($PSCmdlet.ParameterSetName -eq 'File') {

    if (-not (Test-Path -Path $ReferencePath -PathType Leaf)) { throw "The reference schema was not found at [ $ReferencePath ]" }

    $Source         = $ReferencePath
    $OnlineSchema   = ConvertTo-SchemaObject -Text ([System.IO.File]::ReadAllText($ReferencePath, [System.Text.Encoding]::UTF8)) -Source $ReferencePath

}
else {

    $Source = $Uri

    # The introspection query is shared with Get-BirdWeatherGraphQLSpec.ps1, which saves the same result
    $GetScript  = Join-Path -Path $PSScriptRoot -ChildPath 'Get-BirdWeatherGraphQLSpec.ps1'
    $QueryText  = [regex]::Match([System.IO.File]::ReadAllText($GetScript), "(?s)\`$IntrospectionQuery = @'\r?\n(.*?)\r?\n'@").Groups[1].Value
    if (-not $QueryText) { throw "The introspection query was not found in [ $GetScript ]" }

    $Body = ConvertTo-Json -InputObject @{ query = $QueryText } -Compress

    # Windows PowerShell does not always negotiate TLS 1.2 by default
    if ($PSVersionTable.PSEdition -eq 'Desktop') {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }

    $InvokeParams = @{
        Uri             = $Uri
        Method          = 'POST'
        Body            = [System.Text.Encoding]::UTF8.GetBytes($Body)
        ContentType     = 'application/json; charset=utf-8'
        Headers         = @{ Accept = 'application/json' }
        UseBasicParsing = $true
        ErrorAction     = 'Stop'
    }

    try { $Response = Invoke-WebRequest @InvokeParams }
    catch { throw "Unable to download the schema from [ $Uri ] - $($_.Exception.Message)" }

    $OnlineSchema = ConvertTo-SchemaObject -Text ([System.Text.Encoding]::UTF8.GetString($Response.RawContentStream.ToArray())) -Source $Uri

}

#EndRegion  [ Download ]

#Region     [ Compare ]

Write-Verbose " - (2/4) - $(Get-Date -Format MM-dd-HH:mm) - Indexing the schemas"

$LocalIndex     = Get-SchemaIndex -Schema $LocalSchema
$OnlineIndex    = Get-SchemaIndex -Schema $OnlineSchema

Write-Verbose " - (3/4) - $(Get-Date -Format MM-dd-HH:mm) - Comparing [ $($LocalIndex.Count) ] local & [ $($OnlineIndex.Count) ] online members"

function ConvertTo-Member {
    param ([string]$Key)
    $Parts = $Key -split ':', 2
    [PSCustomObject]@{ Kind = $Parts[0]; Name = $Parts[1] }
}

$Added      = @($OnlineIndex.Keys | Where-Object { -not $LocalIndex.ContainsKey($_) } | Sort-Object | ForEach-Object { ConvertTo-Member -Key $_ })
$Removed    = @($LocalIndex.Keys | Where-Object { -not $OnlineIndex.ContainsKey($_) } | Sort-Object | ForEach-Object { ConvertTo-Member -Key $_ })
$Changed    = @($LocalIndex.Keys | Where-Object { $OnlineIndex.ContainsKey($_) -and $OnlineIndex[$_] -cne $LocalIndex[$_] } | Sort-Object | ForEach-Object {
                $Member = ConvertTo-Member -Key $_
                $Member | Add-Member -MemberType NoteProperty -Name 'Local'  -Value $LocalIndex[$_]
                $Member | Add-Member -MemberType NoteProperty -Name 'Online' -Value $OnlineIndex[$_]
                $Member
            })

$Result = [PSCustomObject]@{
    Identical   = ($Added.Count + $Removed.Count + $Changed.Count) -eq 0
    LocalPath   = $LocalPath
    Source      = $Source
    Added       = $Added
    Removed     = $Removed
    Changed     = $Changed
    Updated     = $false
    ArchivePath = $null
}

#EndRegion  [ Compare ]

#Region     [ Update Local ]

Write-Verbose " - (4/4) - $(Get-Date -Format MM-dd-HH:mm) - Updating the local schema"

if ($UpdateLocal -and -not $Result.Identical) {

    $GetParams = @{
        FileName    = Split-Path -Path $LocalPath -Leaf
        OutputPath  = Split-Path -Path $LocalPath -Parent
    }
    if ($PSCmdlet.ParameterSetName -eq 'File') { $GetParams.ReferencePath = $ReferencePath } else { $GetParams.Uri = $Uri }

    if ($PSCmdlet.ShouldProcess($LocalPath, 'Replace with the online schema (the old schema is copied to build\Archive)')) {

        $Saved = & (Join-Path -Path $PSScriptRoot -ChildPath 'Get-BirdWeatherGraphQLSpec.ps1') @GetParams -Confirm:$false

        $Result.Updated     = $Saved.Status -ne 'Unchanged'
        $Result.ArchivePath = $Saved.ArchivePath

        Write-Verbose "The local schema was replaced. Run New-PublicFunctions.ps1 to regenerate the functions"

    }

}

#EndRegion  [ Update Local ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$Result

if ($FailOnDifference -and -not $Result.Identical) {
    throw "The local schema [ $LocalPath ] is different from [ $Source ]: $($Result.Added.Count) members added, $($Result.Removed.Count) removed, $($Result.Changed.Count) changed"
}
