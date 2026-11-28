<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-PublicFunctions.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2025-11-01
        Updated: 2026-11-22
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Generates the public GraphQL functions from the BirdWeather GraphQL schema

.DESCRIPTION
    The New-GraphQLPublicFunctions.ps1 script reads the BirdWeather GraphQL introspection json file
    (docs\BirdWeatherGraphQL.json) and generates a public function for every operation in the schema
    into the Public\GraphQL folder of the module

    The script is run by build\New-PublicFunctions.ps1 which also updates the module manifest & docs\endpoints.csv

    - Query fields are generated as Get- functions
    - Mutation fields are generated as New-, Set-, & Remove- functions based on the name of the
      mutation. Mutations support -WhatIf & -Confirm. The current schema does not have any mutations
    - Subscriptions cannot be used over HTTP, they are tracked in the endpoints.csv file but are not generated
    - Fields of a returned object that have arguments (such as the detections of a station) are also
      generated as functions that start at the parent field (station) so that they can be called directly
    - Input objects that only have simple values (such as the period & the bounding box) are flattened
      into separate parameters, PeriodCount, PeriodUnit, NorthEastLat, ..etc

    The script never deletes a file. Files in the Public\GraphQL folder that are no longer generated are moved to
    the archive folder (build\Archive\<date>) so nothing is lost

    The script does not change the module manifest or the endpoints.csv file. It returns the rows of the
    endpoints.csv file (every operation in the schema & the custom functions) as objects, the Category of
    the rows is GraphQL/<Category>

    Functions that are written by hand live in the Public\GraphQL\Custom folder and are never changed by this script

.PARAMETER ModuleName
    The name of the module to generate functions for
    Example: Celerium.BirdWeather

.PARAMETER JsonSpec
    Path to the BirdWeather GraphQL introspection json file
    By default docs\BirdWeatherGraphQL.json is used

.PARAMETER GitHubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.PARAMETER ArchivePath
    Folder that files which are no longer generated are moved to

    By default build\Archive\<date> is used

.EXAMPLE
    .\New-GraphQLPublicFunctions.ps1

    Regenerates every public GraphQL function & returns the rows of the endpoints.csv file

.EXAMPLE
    .\New-GraphQLPublicFunctions.ps1 -WhatIf

    Shows what would be generated without writing any files

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject (the endpoints.csv rows)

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
        [string]$JsonSpec,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$GitHubPageUri = 'https://celerium.github.io/Celerium.BirdWeather',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ArchivePath
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$ApiName        = 'GraphQL'
$RootPath       = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Public') -ChildPath $ApiName
if (-not $ArchivePath) { $ArchivePath = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss') }

if (-not $JsonSpec) { $JsonSpec = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json' }
if (-not (Test-Path -Path $JsonSpec -PathType Leaf)) { throw "The GraphQL schema was not found at [ $JsonSpec ]" }

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

$Noun       = 'BirdWeatherGraphQL'
$AliasNoun  = 'BWG'

# The folder in the Public folder that is not generated
$CustomFolder = 'Custom'

# Parameter names that are automatic variables in PowerShell, such as the input argument of a mutation
$ReservedParameterNames = @{
    'Input'     = 'InputObject'
    'Args'      = 'Arguments'
    'Error'     = 'ErrorValue'
    'Event'     = 'EventValue'
    'Home'      = 'HomeValue'
    'Host'      = 'HostName'
    'Matches'   = 'MatchesValue'
    'Profile'   = 'ProfileValue'
    'Sender'    = 'SenderValue'
    'This'      = 'ThisValue'
}

# Names that are used instead of the PascalCase name of a GraphQL argument for an input object
$InputPrefixMap = @{
    'ne' = 'NorthEast'
    'sw' = 'SouthWest'
}

# The documentation category of an operation, the first field of the path is used
$CategoryMap = @{
    'station'                       = 'Stations'
    'stations'                      = 'Stations'
    'species'                       = 'Species'
    'allSpecies'                    = 'Species'
    'searchSpecies'                 = 'Species'
    'topSpecies'                    = 'Species'
    'topBirdnetSpecies'             = 'Species'
    'detections'                    = 'Detections'
    'dailyDetectionCounts'          = 'Detections'
    'timeOfDayDetectionCounts'      = 'Detections'
    'counts'                        = 'Counts'
    'birdnetSightings'              = 'Sightings'
    'ebirdSightings'                = 'Sightings'
}

# Fields that are not part of the default selection because they are large
$DefaultExclude = @(
    'Station.weather', 'Station.airPollution', 'Station.probabilities'
    'Detection.soundscape', 'Detection.shortlist', 'Detection.favoriteUrl', 'Detection.flagUrl', 'Detection.voteUrl'
    'Species.wikipediaSummary', 'Species.thumbhash'
)

# Fields that the API cannot always return even though the schema defines them as required, one of them
# returning null fails the whole request so they are not part of the default selection of the operation
$OperationExclude = @{
    'Query.ebirdSightings'              = @('id', 'score')
    'Query.stations'                    = @('timezone')
    'Query.species.detectionCounts'     = @('species')
    'Query.species.probabilities'       = @('species', 'speciesId')
}

# The fields that are returned for a related object, such as the species of a detection
$CompactFields = @{
    'Species'   = @('id', 'commonName', 'scientificName')
    'Station'   = @('id', 'name')
}

# Operations where the arguments are alternatives of each other instead of a combination
$ExclusiveArguments = @{
    'Query.species' = [ordered]@{ 'id' = 'ById'; 'scientificName' = 'ByScientificName' }
}

# Sample values for the examples
$SampleValues = @{
    'StationId'         = "'21934'"
    'SpeciesId'         = "'123'"
    'SpeciesIds'        = "'123', '456'"
    'StationIds'        = "'21934'"
    'ScientificName'    = "'Poecile atricapillus'"
    'Query'             = "'chickadee'"
    'Ids'               = "'123', '456'"
    'Model'             = "'BIRDNET'"
    'Limit'             = '10'
    'First'             = '10'
    'PeriodCount'       = '7'
    'PeriodUnit'        = "'day'"
    'SinceCount'        = '7'
    'SinceUnit'         = "'day'"
    'NorthEastLat'      = '45.0'
    'NorthEastLon'      = '-100.0'
    'SouthWestLat'      = '43.0'
    'SouthWestLon'      = '-104.0'
    'CenterLat'         = '44.15'
    'CenterLon'         = '-103.34'
}

# Public functions that are used by the example scripts
$ExampleMap = @{
    'Get-BirdWeatherGraphQLStation'             = 'Invoke-GraphQLStationOverviewExample'
    'Get-BirdWeatherGraphQLStationDetections'   = 'Invoke-GraphQLStationOverviewExample'
    'Get-BirdWeatherGraphQLStationTopSpecies'   = 'Invoke-GraphQLStationOverviewExample'
    'Get-BirdWeatherGraphQLCounts'              = 'Invoke-TopSpeciesExample'
    'Get-BirdWeatherGraphQLTopSpecies'          = 'Invoke-TopSpeciesExample'
}

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function ConvertTo-PascalCase {
    param ([string]$Text)
    $Parts = $Text -split '[^A-Za-z0-9]+' | Where-Object { $_ }
    -join ($Parts | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) })
}

function ConvertTo-HelpText {
    param ([string]$Text)

    if (-not $Text) { return '' }

    $Text = $Text -replace '&nbsp;', ' ' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&quot;', '"' -replace '&#39;', "'" -replace '&amp;', '&'
    $Text = $Text -replace "[\u2018\u2019]", "'" -replace '[\u201C\u201D]', '"' -replace '[\u2013\u2014]', '-' -replace '\u2026', '...'
    $Text = $Text -replace '[^\x00-\x7F]', '?'
    $Text = $Text -replace '#>', '# >' -replace '<#', '< #'
    $Text = $Text -replace "`r", ''

    $Lines = foreach ($Line in ($Text -split "`n")) {
        $Line = $Line.Trim() -replace '\s{2,}', ' '
        # A leading .WORD would be read as a help keyword
        $Line -replace '^\.(?=[A-Za-z])', 'Note: .'
    }

    $Result = New-Object System.Collections.Generic.List[string]
    foreach ($Line in $Lines) {
        if ($Line -eq '' -and ($Result.Count -eq 0 -or $Result[$Result.Count - 1] -eq '')) { continue }
        $Result.Add($Line)
    }
    while ($Result.Count -gt 0 -and $Result[$Result.Count - 1] -eq '') { $Result.RemoveAt($Result.Count - 1) }

    return ($Result -join "`n")
}

function Format-HelpBlock {
    param ([string]$Text, [int]$Indent = 8)
    $Pad = ' ' * $Indent
    (($Text -split "`n") | ForEach-Object { if ($_ -eq '') { '' } else { $Pad + $_ } }) -join "`n"
}

function Format-WrappedList {
    # Wraps a comma separated list so that the help stays readable
    param ([string[]]$Items, [int]$Width = 90)

    $Lines = [System.Collections.Generic.List[string]]::new()
    $Current = ''

    foreach ($Item in $Items) {
        $Next = if ($Current) { "$Current, $Item" } else { $Item }
        if ($Next.Length -gt $Width -and $Current) { $Lines.Add("$Current,"); $Current = $Item }
        else { $Current = $Next }
    }
    if ($Current) { $Lines.Add($Current) }

    return ($Lines -join "`n")
}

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

function Get-TypeInfo {
    # Simplifies the nested type references of the introspection result
    param ($TypeRef)

    $Info = [ordered]@{ NonNull = $false; IsList = $false; ItemNonNull = $false; Name = $null; Kind = $null }
    $Node = $TypeRef

    if ($Node.kind -eq 'NON_NULL') { $Info.NonNull = $true; $Node = $Node.ofType }
    if ($Node.kind -eq 'LIST') {
        $Info.IsList = $true
        $Node = $Node.ofType
        if ($Node.kind -eq 'NON_NULL') { $Info.ItemNonNull = $true; $Node = $Node.ofType }
    }

    $Info.Name = $Node.name
    $Info.Kind = $Node.kind

    return [PSCustomObject]$Info
}

function Get-TypeText {
    # The GraphQL text of a type such as [ID!]!
    param ($TypeRef)

    switch ($TypeRef.kind) {
        'NON_NULL'  { return (Get-TypeText -TypeRef $TypeRef.ofType) + '!' }
        'LIST'      { return '[' + (Get-TypeText -TypeRef $TypeRef.ofType) + ']' }
        default     { return $TypeRef.name }
    }
}

function Test-ConnectionType {
    param ([string]$TypeName)
    $Type = $Types[$TypeName]
    return ($null -ne $Type -and $Type.kind -eq 'OBJECT' -and [bool]($Type.fields | Where-Object { $_.name -eq 'nodes' }) -and [bool]($Type.fields | Where-Object { $_.name -eq 'pageInfo' }))
}

function Get-DefaultSelection {
    # The properties that are returned when the Property parameter is not used
    param (
        [string]$TypeName,
        [int]$DepthLeft = 2,
        [bool]$IsRoot = $true
    )

    if (-not $IsRoot -and $CompactFields.ContainsKey($TypeName)) { return @($CompactFields[$TypeName]) }

    $Result = [System.Collections.Generic.List[string]]::new()

    foreach ($Field in $Types[$TypeName].fields) {

        if (@($Field.args).Count -gt 0) { continue }
        if ($DefaultExclude -contains "$TypeName.$($Field.name)") { continue }

        $Info = Get-TypeInfo -TypeRef $Field.type

        if ($Info.Kind -in 'SCALAR', 'ENUM') {
            if ($Info.Name -ne 'JSON') { $Result.Add($Field.name) }
        }
        elseif ($Info.Kind -eq 'OBJECT' -and $DepthLeft -gt 0) {
            foreach ($Child in (Get-DefaultSelection -TypeName $Info.Name -DepthLeft ($DepthLeft - 1) -IsRoot $false)) { $Result.Add("$($Field.name).$Child") }
        }

    }

    return $Result.ToArray()
}

function Get-PowerShellType {
    param ([string]$GraphQLType)

    switch ($GraphQLType) {
        'Int'               { 'int' }
        'Float'             { 'double' }
        'Boolean'           { 'bool' }
        'ISO8601Date'       { 'datetime' }
        'ISO8601DateTime'   { 'datetime' }
        'JSON'              { 'object' }
        default             { 'string' }
    }
}

function Get-SampleValue {
    param ($Parameter)

    if ($SampleValues.ContainsKey($Parameter.Name)) { return $SampleValues[$Parameter.Name] }
    if ($Parameter.ValidateSet) { return "'$($Parameter.ValidateSet[0])'" }

    switch ($Parameter.Type) {
        'int'       { return '5' }
        'double'    { return '1.5' }
        'bool'      { return '$true' }
        'datetime'  { return '(Get-Date).AddDays(-7)' }
        'object'    { return '@{}' }
        default     { return "'abc'" }
    }
}

function Get-MemberSnippet {
    # The parameter declaration of the function
    param ($Parameter, [bool]$IsLast)

    $Lines = [System.Collections.Generic.List[string]]::new()

    $Attributes = @("Mandatory = `$$($Parameter.Mandatory.ToString().ToLower())")
    if ($Parameter.Position -ge 0) { $Attributes += "Position = $($Parameter.Position)" }
    if ($Parameter.PipelineByName) { $Attributes += 'ValueFromPipelineByPropertyName = $true' }
    if ($Parameter.ParameterSet) { $Attributes += "ParameterSetName = '$($Parameter.ParameterSet)'" }

    $Lines.Add("        [Parameter($($Attributes -join ', '))]")

    if ($Parameter.Aliases.Count -gt 0) { $Lines.Add("        [Alias($(($Parameter.Aliases | ForEach-Object { "'$_'" }) -join ', '))]") }
    if ($Parameter.Mandatory -and $Parameter.Type -eq 'string' -and -not $Parameter.IsArray) { $Lines.Add('        [ValidateNotNullOrEmpty()]') }
    if ($Parameter.ValidateSet) { $Lines.Add("        [ValidateSet($(($Parameter.ValidateSet | ForEach-Object { "'$_'" }) -join ', '))]") }
    if ($Parameter.ValidateRange) { $Lines.Add("        [ValidateRange($($Parameter.ValidateRange))]") }

    $TypeText = if ($Parameter.IsArray) { "$($Parameter.Type)[]" } else { $Parameter.Type }
    $Lines.Add("        [$TypeText]`$$($Parameter.Name)$(if (-not $IsLast) { ',' })")

    return $Lines
}

#EndRegion  [ Helper Functions ]

#Region     [ Read Schema ]

Write-Verbose " - (1/5) - $(Get-Date -Format MM-dd-HH:mm) - Reading the GraphQL schema"

$Schema = (Get-Content -Path $JsonSpec -Raw | ConvertFrom-Json -Depth 100).data.__schema

$Types = @{}
foreach ($Type in $Schema.types) { $Types[$Type.name] = $Type }

$QueryRoot          = $Schema.queryType.name
$MutationRoot       = $Schema.mutationType.name
$SubscriptionRoot   = $Schema.subscriptionType.name

#EndRegion  [ Read Schema ]

#Region     [ Operations ]

Write-Verbose " - (2/5) - $(Get-Date -Format MM-dd-HH:mm) - Finding the operations"

$Operations = [System.Collections.Generic.List[object]]::new()

function Add-Operation {
    # Adds a field & the fields of the returned object that have arguments
    param (
        [string]$Root,
        [object[]]$FieldPath
    )

    $Operations.Add([PSCustomObject]@{ Root = $Root; Fields = $FieldPath })

    if ($Root -ne 'Query') { return }

    $Info = Get-TypeInfo -TypeRef $FieldPath[-1].type

    if ($Info.Kind -eq 'OBJECT' -and -not $Info.IsList -and -not (Test-ConnectionType -TypeName $Info.Name)) {
        foreach ($Child in $Types[$Info.Name].fields | Where-Object { @($_.args).Count -gt 0 }) {
            Add-Operation -Root $Root -FieldPath ($FieldPath + $Child)
        }
    }
}

foreach ($Field in $Types[$QueryRoot].fields) { Add-Operation -Root 'Query' -FieldPath @($Field) }

if ($MutationRoot) {
    foreach ($Field in $Types[$MutationRoot].fields) { Add-Operation -Root 'Mutation' -FieldPath @($Field) }
}

#EndRegion  [ Operations ]

#Region     [ Function Models ]

Write-Verbose " - (3/5) - $(Get-Date -Format MM-dd-HH:mm) - Building [ $($Operations.Count) ] functions"

$Units = [System.Collections.Generic.List[object]]::new()

foreach ($Operation in $Operations) {

    $Fields     = @($Operation.Fields)
    $LastField  = $Fields[-1]
    $Last       = Get-TypeInfo -TypeRef $LastField.type
    $IsWrite    = $Operation.Root -eq 'Mutation'
    $OperationKey = "$($Operation.Root).$(($Fields | ForEach-Object { $_.name }) -join '.')"
    $Exclusive  = if ($ExclusiveArguments.ContainsKey($OperationKey)) { $ExclusiveArguments[$OperationKey] } else { [ordered]@{} }

    # Name
    $Verb = 'Get'
    $NameSegments = @($Fields | ForEach-Object { ConvertTo-PascalCase -Text $_.name })

    if ($IsWrite) {
        $Verb = switch -Regex ($LastField.name) {
            '^(create|add|new|register|insert|send|upload|submit)(?=[A-Z])'  { 'New' }
            '^(delete|remove|destroy|revoke|clear)(?=[A-Z])'                 { 'Remove' }
            default                                                          { 'Set' }
        }
        $NameSegments[-1] = ConvertTo-PascalCase -Text ($LastField.name -creplace '^(create|add|new|register|insert|send|upload|submit|delete|remove|destroy|revoke|clear|update|set)(?=[A-Z])', '')
    }

    # The sensors field only groups the readings, StationAccelHistory instead of StationSensorsAccelHistory
    $NameSegments = @(for ($Index = 0; $Index -lt $NameSegments.Count; $Index++) { if ($NameSegments[$Index] -eq 'Sensors' -and $Index -lt $NameSegments.Count - 1) { continue }; $NameSegments[$Index] })

    $FunctionName   = "$Verb-$Noun$($NameSegments -join '')"
    $AliasName      = $FunctionName -replace "-$Noun", "-$AliasNoun"

    # Parameters
    $Parameters = [System.Collections.Generic.List[object]]::new()
    $VariableMap = [System.Collections.Generic.List[object]]::new()
    $UsedNames = @{}
    $UsedVariables = @{}

    for ($Level = 0; $Level -lt $Fields.Count; $Level++) {

        $Field  = $Fields[$Level]
        $IsLastLevel = $Level -eq $Fields.Count - 1

        foreach ($Argument in $Field.args) {

            $Info = Get-TypeInfo -TypeRef $Argument.type
            $IsId = $Argument.name -eq 'id'

            # The arguments of the parent fields are only used to find the parent
            if (-not $IsLastLevel -and -not ($IsId -or $Info.NonNull)) { continue }

            $Mandatory      = $Info.NonNull -or (-not $IsLastLevel -and $IsId)
            $VariableName   = if ($UsedVariables.ContainsKey($Argument.name)) { $Field.name + (ConvertTo-PascalCase -Text $Argument.name) } else { $Argument.name }
            $UsedVariables[$VariableName] = $true
            $VariableType   = Get-TypeText -TypeRef $Argument.type
            if (-not $Mandatory -and $VariableType.EndsWith('!')) { $VariableType = $VariableType.TrimEnd('!') }
            if (-not $IsLastLevel -and $IsId -and -not $VariableType.EndsWith('!')) { $VariableType += '!' }

            $Description = ConvertTo-HelpText -Text $Argument.description

            $IsInputObject  = $Info.Kind -eq 'INPUT_OBJECT'
            $CanFlatten     = $IsInputObject -and -not $IsWrite -and -not $Info.IsList -and -not [bool]($Types[$Info.Name].inputFields | Where-Object { (Get-TypeInfo -TypeRef $_.type).Kind -notin 'SCALAR', 'ENUM' })

            if ($CanFlatten) {

                $Prefix = if ($InputPrefixMap.ContainsKey($Argument.name)) { $InputPrefixMap[$Argument.name] } else { ConvertTo-PascalCase -Text $Argument.name }
                $FieldMap = [ordered]@{}
                $Required = [System.Collections.Generic.List[string]]::new()

                foreach ($InputField in $Types[$Info.Name].inputFields) {

                    $FieldInfo  = Get-TypeInfo -TypeRef $InputField.type
                    $ParameterName = $Prefix + (ConvertTo-PascalCase -Text $InputField.name)

                    if ($UsedNames.ContainsKey($ParameterName)) { throw "[ $FunctionName ] The parameter name [ $ParameterName ] is used more than once" }
                    $UsedNames[$ParameterName] = $true

                    $FieldMap[$ParameterName] = $InputField.name
                    if ($FieldInfo.NonNull) { $Required.Add($InputField.name) }

                    $FieldText = ConvertTo-HelpText -Text $InputField.description

                    $Allowed = $null
                    if ($InputField.description -match '\(((?:[a-z]+/)+[a-z]+)\)') { $Allowed = @($Matches[1] -split '/') }

                    $Range = $null
                    if ($Info.Name -eq 'InputLocation' -and $InputField.name -eq 'lat') { $Range = '-90, 90' }
                    if ($Info.Name -eq 'InputLocation' -and $InputField.name -eq 'lon') { $Range = '-180, 180' }

                    $Parameters.Add([PSCustomObject]@{
                        Name            = $ParameterName
                        Type            = Get-PowerShellType -GraphQLType $FieldInfo.Name
                        IsArray         = $false
                        Mandatory       = ($Info.NonNull -and $FieldInfo.NonNull)
                        Description     = (@($Description, $FieldText) | Where-Object { $_ }) -join ' - '
                        ValidateSet     = $Allowed
                        ValidateRange   = $Range
                        Aliases         = @()
                        PipelineByName  = $false
                        Position        = -1
                        ParameterSet    = $null
                    })

                }

                $VariableMap.Add([ordered]@{ Name = $Argument.name; Variable = $VariableName; Type = $VariableType; Level = $Level; Fields = $FieldMap; Required = @($Required) })

            }
            else {

                $IdPrefix       = if ($IsWrite) { $NameSegments[-1] } else { ConvertTo-PascalCase -Text $Field.name }
                $ParameterName  = if ($IsId) { $IdPrefix + 'Id' } else { ConvertTo-PascalCase -Text $Argument.name }
                if ($ReservedParameterNames.ContainsKey($ParameterName)) { $ParameterName = $ReservedParameterNames[$ParameterName] }
                if ($UsedNames.ContainsKey($ParameterName)) { $ParameterName = (ConvertTo-PascalCase -Text $Field.name) + $ParameterName }
                if ($UsedNames.ContainsKey($ParameterName)) { throw "[ $FunctionName ] The parameter name [ $ParameterName ] is used more than once" }
                $UsedNames[$ParameterName] = $true

                $Allowed = $null
                if ($Info.Kind -eq 'ENUM') { $Allowed = @($Types[$Info.Name].enumValues | ForEach-Object { $_.name }) }

                $ParameterSet = $null
                if ($Level -eq 0 -and $Exclusive.Contains($Argument.name)) { $ParameterSet = $Exclusive[$Argument.name]; $Mandatory = $true }

                $PsType = if ($IsInputObject) { 'object' } else { Get-PowerShellType -GraphQLType $Info.Name }

                $Parameters.Add([PSCustomObject]@{
                    Name            = $ParameterName
                    Type            = $PsType
                    IsArray         = $Info.IsList
                    Mandatory       = $Mandatory
                    Description     = $Description
                    ValidateSet     = $Allowed
                    ValidateRange   = $null
                    Aliases         = if ($IsId) { @('Id') } else { @() }
                    PipelineByName  = ($Level -eq 0 -and $IsId)
                    Position        = if ($Level -eq 0 -and $IsId -and $Mandatory) { 0 } else { -1 }
                    ParameterSet    = $ParameterSet
                })

                $VariableMap.Add([ordered]@{ Parameter = $ParameterName; Name = $Argument.name; Variable = $VariableName; Type = $VariableType; Level = $Level })

            }

        }

    }

    # Return type
    $IsConnection   = $Last.Kind -eq 'OBJECT' -and (Test-ConnectionType -TypeName $Last.Name)
    $ReturnType     = $Last.Name
    $SelectionType  = $Last.Name

    if ($IsConnection) {
        $NodesField     = $Types[$Last.Name].fields | Where-Object { $_.name -eq 'nodes' }
        $SelectionType  = (Get-TypeInfo -TypeRef $NodesField.type).Name
    }

    $DefaultProperty = if ($Types[$SelectionType].kind -eq 'OBJECT') { @(Get-DefaultSelection -TypeName $SelectionType) } else { @() }
    if ($OperationExclude.ContainsKey($OperationKey)) {
        $Excluded = $OperationExclude[$OperationKey]
        $DefaultProperty = @($DefaultProperty | Where-Object { $Property = $_; -not ($Excluded | Where-Object { $Property -eq $_ -or $Property.StartsWith("$_.") }) })
    }
    if ($DefaultProperty.Count -eq 0) { throw "[ $FunctionName ] No default properties were found for [ $SelectionType ]" }

    $Category = if ($Fields.Count -gt 2 -and $Fields[1].name -eq 'sensors') { 'Sensors' }
                elseif ($IsWrite) { 'Mutations' }
                elseif ($CategoryMap.ContainsKey($Fields[0].name)) { $CategoryMap[$Fields[0].name] }
                else { 'Query' }

    $Method = if ($IsWrite) { switch ($Verb) { 'New' { 'POST' } 'Remove' { 'DELETE' } default { 'PUT' } } } else { 'GET' }

    $Description = ConvertTo-HelpText -Text $LastField.description

    $Units.Add([PSCustomObject]@{
        Key             = $OperationKey
        Root            = $Operation.Root
        Fields          = $Fields
        Path            = @($Fields | ForEach-Object { $_.name })
        Function        = $FunctionName
        Alias           = $AliasName
        Verb            = $Verb
        Category        = $Category
        Method          = $Method
        IsWrite         = $IsWrite
        IsConnection    = $IsConnection
        ReturnType      = $ReturnType
        SelectionType   = $SelectionType
        DefaultProperty = $DefaultProperty
        Parameters      = $Parameters
        VariableMap     = $VariableMap
        Exclusive       = $Exclusive
        Description     = $Description
    })

}

$Duplicates = $Units | Group-Object -Property Function | Where-Object { $_.Count -gt 1 }
if ($Duplicates) { throw "The function names [ $($Duplicates.Name -join ', ') ] are used more than once" }

#EndRegion  [ Function Models ]

#Region     [ Generate Functions ]

Write-Verbose " - (4/5) - $(Get-Date -Format MM-dd-HH:mm) - Generating [ $($Units.Count) ] functions"

if ($PSCmdlet.ShouldProcess($PublicPath, 'Prepare the public function folder')) {
    # Existing files are overwritten, files that are no longer generated are moved to the archive folder below
    if (-not (Test-Path -Path $PublicPath)) { New-Item -Path $PublicPath -ItemType Directory > $null }
}

$GeneratedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Unit in $Units) {

    $Code = [System.Collections.Generic.List[string]]::new()

    $OperationText  = if ($Unit.IsWrite) { 'mutation' } else { 'query' }
    $FieldName      = ($Unit.Path -join '.')

    $FieldWords     = @($Unit.Path | ForEach-Object { ($_ -creplace '([A-Z])', ' $1').ToLowerInvariant() })
    $Synopsis = if ($Unit.Description) { ($Unit.Description -split "`n")[0].TrimEnd('.') }
                elseif ($Unit.Path.Count -gt 1) { "$($Unit.Verb) the $($FieldWords[-1]) of a $($FieldWords[0])" }
                else { "$($Unit.Verb) the $($FieldWords[0])" }
    $Synopsis = $Synopsis.Substring(0, 1).ToUpper() + $Synopsis.Substring(1)

    $ReturnsText = if ($Unit.IsConnection) { "The nodes of the $($Unit.ReturnType) connection" } else { "$($Unit.ReturnType)" }

    #Region     [ Help ]

    $Code.Add("function $($Unit.Function) {")
    $Code.Add('<#')
    $Code.Add('    .SYNOPSIS')
    $Code.Add((Format-HelpBlock -Text $Synopsis))
    $Code.Add('')
    $Code.Add('    .DESCRIPTION')
    $Code.Add((Format-HelpBlock -Text "The $($Unit.Function) cmdlet invokes the $FieldName $OperationText of the BirdWeather GraphQL API"))
    if ($Unit.Description) {
        $Code.Add('')
        $Code.Add((Format-HelpBlock -Text $Unit.Description))
    }
    if ($Unit.IsWrite) {
        $Code.Add('')
        $Code.Add((Format-HelpBlock -Text 'This is a write function. It changes data in BirdWeather. Use -WhatIf to see the request without sending it'))
    }
    $Code.Add('')
    $Code.Add((Format-HelpBlock -Text "By default the following properties are returned, use the Property parameter to select other properties:`n$(Format-WrappedList -Items $Unit.DefaultProperty)"))

    foreach ($Parameter in $Unit.Parameters) {
        $Code.Add('')
        $Code.Add("    .PARAMETER $($Parameter.Name)")
        $Description = if ($Parameter.Description) { $Parameter.Description } else { "The $($Parameter.Name) value of the $FieldName $OperationText" }
        $Code.Add((Format-HelpBlock -Text $Description))
        if ($Parameter.ValidateSet) {
            $Code.Add('')
            $Code.Add((Format-HelpBlock -Text "Allowed values:`n$(($Parameter.ValidateSet | ForEach-Object { "'$_'" }) -join ', ')"))
        }
    }

    $Code.Add('')
    $Code.Add('    .PARAMETER Property')
    $Code.Add((Format-HelpBlock -Text "The properties (GraphQL fields) of the $($Unit.SelectionType) to return`nNested properties are defined with a dot, such as species.commonName`nDefault values:`n$(Format-WrappedList -Items $Unit.DefaultProperty)"))

    if ($Unit.IsConnection -and -not $Unit.IsWrite) {
        $Code.Add('')
        $Code.Add('    .PARAMETER AllResults')
        $Code.Add((Format-HelpBlock -Text "Returns all nodes by following the pagination cursor`nWhen using this parameter there is no need to use the After parameter, the page size is set with the First parameter (default 100)"))
        $Code.Add('')
        $Code.Add('    .PARAMETER MaxResults')
        $Code.Add((Format-HelpBlock -Text "The maximum number of nodes that are returned when using AllResults`nBy default all nodes are returned"))
    }

    $Code.Add('')
    $Code.Add('    .PARAMETER Raw')
    $Code.Add((Format-HelpBlock -Text "Returns the full API response (data & errors) instead of only the requested data$(if ($Unit.IsConnection) { ' including the pageInfo & totalCount' })"))

    # Examples
    $DefaultSet     = if ($Unit.Exclusive.Count -gt 0) { @($Unit.Exclusive.Values)[0] } else { $null }
    $Mandatory      = @($Unit.Parameters | Where-Object { $_.Mandatory -and (-not $_.ParameterSet -or $_.ParameterSet -eq $DefaultSet) })
    $MandatoryText  = ($Mandatory | ForEach-Object { "-$($_.Name) $(Get-SampleValue -Parameter $_)" }) -join ' '
    $BaseCall       = (@($Unit.Function, $MandatoryText) | Where-Object { $_ }) -join ' '

    $Code.Add('')
    $Code.Add('    .EXAMPLE')
    $Code.Add("        $BaseCall")
    $Code.Add('')
    $Code.Add((Format-HelpBlock -Text "Returns the result of the $FieldName $OperationText of the BirdWeather GraphQL API"))

    if ($Unit.Parameters | Where-Object { $_.Name -eq 'PeriodCount' }) {
        $Code.Add('')
        $Code.Add('    .EXAMPLE')
        $Code.Add("        $BaseCall -PeriodCount 7 -PeriodUnit 'day'")
        $Code.Add('')
        $Code.Add((Format-HelpBlock -Text 'Returns the result for the last 7 days'))
    }

    $Code.Add('')
    $Code.Add('    .EXAMPLE')
    $Code.Add("        $BaseCall -Property $(($Unit.DefaultProperty | Select-Object -First 2 | ForEach-Object { "'$_'" }) -join ', ')")
    $Code.Add('')
    $Code.Add((Format-HelpBlock -Text 'Only returns the defined properties'))

    if ($Unit.IsConnection -and -not $Unit.IsWrite) {
        $Code.Add('')
        $Code.Add('    .EXAMPLE')
        $Code.Add("        $BaseCall -AllResults -MaxResults 100")
        $Code.Add('')
        $Code.Add((Format-HelpBlock -Text 'Returns up to 100 nodes by following the pagination cursor'))
    }

    if ($Unit.IsWrite) {
        $Code.Add('')
        $Code.Add('    .EXAMPLE')
        $Code.Add("        $BaseCall -WhatIf")
        $Code.Add('')
        $Code.Add((Format-HelpBlock -Text 'Shows the request without sending it'))
    }

    $Code.Add('')
    $Code.Add('    .NOTES')
    $Code.Add((Format-HelpBlock -Text "GraphQL : $($Unit.Root).$FieldName`nReturns : $ReturnsText"))

    $Code.Add('')
    $Code.Add('    .LINK')
    $Code.Add("        $GitHubPageUri/site/$ApiName/$($Unit.Category)/$($Unit.Function).html")
    $Code.Add('#>')
    $Code.Add('')

    #EndRegion  [ Help ]

    #Region     [ Code ]

    $Binding = [System.Collections.Generic.List[string]]::new()
    if ($DefaultSet) { $Binding.Add("DefaultParameterSetName = '$DefaultSet'") }
    if ($Unit.IsWrite) { $Binding.Add('SupportsShouldProcess = $true'); $Binding.Add("ConfirmImpact = 'High'") }

    $Code.Add("    [CmdletBinding($($Binding -join ', '))]")
    $Code.Add("    [Alias('$($Unit.Alias)')]")
    $Code.Add('    param (')

    $Members = [System.Collections.Generic.List[object]]::new()
    foreach ($Parameter in $Unit.Parameters) { $Members.Add(@{ Kind = 'Parameter'; Value = $Parameter }) }
    $Members.Add(@{ Kind = 'Property' })
    if ($Unit.IsConnection -and -not $Unit.IsWrite) { $Members.Add(@{ Kind = 'AllResults' }); $Members.Add(@{ Kind = 'MaxResults' }) }
    $Members.Add(@{ Kind = 'Raw' })

    for ($Index = 0; $Index -lt $Members.Count; $Index++) {

        $Member = $Members[$Index]
        $IsLastMember = $Index -eq $Members.Count - 1

        switch ($Member.Kind) {
            'Parameter'     { $Code.AddRange([string[]](Get-MemberSnippet -Parameter $Member.Value -IsLast $IsLastMember)) }
            'Property'      { $Code.Add('        [Parameter(Mandatory = $false)]'); $Code.Add('        [string[]]$Property,') }
            'AllResults'    { $Code.Add('        [Parameter(Mandatory = $false)]'); $Code.Add('        [switch]$AllResults,') }
            'MaxResults'    { $Code.Add('        [Parameter(Mandatory = $false)]'); $Code.Add('        [ValidateRange(0, [int]::MaxValue)]'); $Code.Add('        [int]$MaxResults,') }
            'Raw'           { $Code.Add('        [Parameter(Mandatory = $false)]'); $Code.Add('        [switch]$Raw') }
        }

        if (-not $IsLastMember) { $Code.Add('') }

    }

    $Code.Add('    )')
    $Code.Add('')

    $Code.Add('    begin {')
    $Code.Add('')
    $Code.Add('        $FunctionName   = $MyInvocation.InvocationName')
    $Code.Add("        `$ParameterName  = (`$FunctionName + '_Parameters') -replace '-','_'")
    $Code.Add('')
    $Code.Add("        `$Path = @($(($Unit.Path | ForEach-Object { "'$_'" }) -join ', '))")
    $Code.Add('')
    $Code.Add('        $DefaultProperty = @(')
    $Code.Add((($Unit.DefaultProperty | ForEach-Object { "            '$_'" }) -join ",`n"))
    $Code.Add('        )')
    $Code.Add('')

    $MapLines = foreach ($Entry in $Unit.VariableMap) {
        $Pairs = [System.Collections.Generic.List[string]]::new()
        if ($Entry.Contains('Parameter')) { $Pairs.Add("Parameter = '$($Entry.Parameter)'") }
        $Pairs.Add("Name = '$($Entry.Name)'")
        $Pairs.Add("Variable = '$($Entry.Variable)'")
        $Pairs.Add("Type = '$($Entry.Type)'")
        $Pairs.Add("Level = $($Entry.Level)")
        if ($Entry.Contains('Fields')) {
            $Pairs.Add("Fields = @{ $(($Entry.Fields.Keys | ForEach-Object { "$_ = '$($Entry.Fields[$_])'" }) -join '; ') }")
            $Pairs.Add("Required = @($(($Entry.Required | ForEach-Object { "'$_'" }) -join ', '))")
        }
        "            @{ $($Pairs -join '; ') }"
    }

    $Code.Add('        $VariableMap = @(')
    $Code.Add(($MapLines -join ",`n"))
    $Code.Add('        )')
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    process {')
    $Code.Add('')
    $Code.Add('        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"')
    $Code.Add('')
    $Code.Add('        $Variables = @(Get-BirdWeatherGraphQLVariable -BoundParameter $PSBoundParameters -Map $VariableMap)')
    $Code.Add('        $Selection = ConvertTo-BirdWeatherGraphQLSelection -Property $Property -Default $DefaultProperty')
    $Code.Add('')
    $Code.Add('        $InvokeParams = @{')
    $Code.Add('            Path            = $Path')
    $Code.Add('            Variable        = $Variables')
    $Code.Add('            Selection       = $Selection')
    $Code.Add("            OperationType   = '$(if ($Unit.IsWrite) { 'Mutation' } else { 'Query' })'")
    $Code.Add("            OperationName   = '$(($Unit.Function -replace '^[A-Za-z]+-') -replace "^$Noun")'")
    if ($Unit.IsConnection) { $Code.Add('            Connection      = $true') }
    if ($Unit.IsConnection -and -not $Unit.IsWrite) {
        $Code.Add('            AllResults      = $AllResults')
        $Code.Add('            MaxResults      = $MaxResults')
    }
    $Code.Add('            Raw             = $Raw')
    $Code.Add('        }')
    $Code.Add('')
    $Code.Add("        Set-Variable -Name `$ParameterName -Value `$InvokeParams -Scope Global -Force -Confirm:`$false$(if ($Unit.IsWrite) { ' -WhatIf:$false' })")
    $Code.Add('')

    if ($Unit.IsWrite) {
        $Code.Add('        if ($PSCmdlet.ShouldProcess($FunctionName, "$FunctionName ($($Path -join ''.''))")) {')
        $Code.Add('            return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams')
        $Code.Add('        }')
    }
    else {
        $Code.Add('        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams')
    }

    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    end {}')
    $Code.Add('')
    $Code.Add('}')

    #EndRegion  [ Code ]

    $FolderPath = Join-Path -Path $PublicPath -ChildPath $Unit.Category
    $FilePath   = Join-Path -Path $FolderPath -ChildPath "$($Unit.Function).ps1"

    if ($PSCmdlet.ShouldProcess($FilePath, 'Create public function')) {
        if (-not (Test-Path -Path $FolderPath)) { New-Item -Path $FolderPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllText($FilePath, (($Code -join "`n") + "`n"), $Utf8NoBom)
    }

    $GeneratedFiles.Add($FilePath)

}

# Nothing is deleted. Files that are no longer generated are moved to the archive folder because ModuleBuilder would add every
# file in the Public folder to the built module. The hand written functions in the Custom folder are never touched
$GeneratedSet   = [System.Collections.Generic.HashSet[string]]::new([string[]]@($GeneratedFiles), [System.StringComparer]::OrdinalIgnoreCase)
$CustomPath     = Join-Path -Path $PublicPath -ChildPath $CustomFolder
$StaleFiles     = @(Get-ChildItem -Path $PublicPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object {
    -not $GeneratedSet.Contains($_.FullName) -and -not $_.FullName.StartsWith($CustomPath + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)
})

foreach ($StaleFile in $StaleFiles) {

    $ArchiveFile = Join-Path -Path $ArchivePath -ChildPath $StaleFile.FullName.Substring($ModulePath.Length + 1)

    if ($PSCmdlet.ShouldProcess($StaleFile.FullName, "Move to [ $ArchiveFile ]")) {
        New-Item -Path (Split-Path -Path $ArchiveFile -Parent) -ItemType Directory -Force > $null
        Move-Item -Path $StaleFile.FullName -Destination $ArchiveFile -Force
    }

}

if ($StaleFiles.Count) { Write-Verbose " -       - Moved [ $($StaleFiles.Count) ] files that are no longer generated to [ $ArchivePath ]" }

# Folders that are empty after files were moved to the archive
Get-ChildItem -Path $PublicPath -Recurse -Directory -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } -Descending |
    Where-Object { -not (Get-ChildItem -Path $_.FullName -Force) } | ForEach-Object {
        if ($PSCmdlet.ShouldProcess($_.FullName, 'Remove empty folder')) { Remove-Item -Path $_.FullName -Force -ErrorAction SilentlyContinue }
    }

#EndRegion  [ Generate Functions ]

#Region     [ Endpoint Rows ]

Write-Verbose " - (5/5) - $(Get-Date -Format MM-dd-HH:mm) - Creating the endpoints.csv rows"

function Get-ScriptFunction {
    # Every function that is defined in the files
    param ([object[]]$File)

    foreach ($Item in $File) {
        $Ast = [System.Management.Automation.Language.Parser]::ParseFile($Item.FullName, [ref]$null, [ref]$null)
        foreach ($Function in $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }) {
            [PSCustomObject]@{ Name = $Function.Name; File = $Item }
        }
    }
}

# The rows of the endpoints.csv file, the manifest & the file are written by build\New-PublicFunctions.ps1
$CsvRows = [System.Collections.Generic.List[object]]::new()

# Functions that are written by hand
$CustomFiles = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $CustomPath -Filter '*.ps1' -Recurse -File -ErrorAction SilentlyContinue) -Key { $_.FullName.Substring($CustomPath.Length + 1) -replace '\\', '/' })
foreach ($Function in @(Get-ScriptFunction -File $CustomFiles)) {
    $Example = if ($ExampleMap.ContainsKey($Function.Name)) { $ExampleMap[$Function.Name] } else { '' }
    $CsvRows.Add([PSCustomObject]@{ Category = "$ApiName/Custom"; EndpointUri = 'Query (any)'; Method = 'GET'; Function = $Function.Name; Example = $Example; Complete = 'Yes'; Notes = 'Custom' })
}

foreach ($Unit in (Get-OrdinalSortedItem -Items @($Units) -Key { "$($_.Root)|$($_.Path -join '.')" })) {

    $Notes = [System.Collections.Generic.List[string]]::new()

    if ($Unit.IsConnection) { $Notes.Add('Connection') }
    if ($Unit.Exclusive.Count -gt 0) { $Notes.Add('Parameter sets ' + ((@($Unit.Exclusive.Values) | Sort-Object) -join ', ')) }
    if ($Unit.IsWrite) { $Notes.Add('Write') }

    $Example = if ($ExampleMap.ContainsKey($Unit.Function)) { $ExampleMap[$Unit.Function] } else { '' }

    $CsvRows.Add([PSCustomObject]@{ Category = "$ApiName/$($Unit.Category)"; EndpointUri = "$($Unit.Root).$($Unit.Path -join '.')"; Method = $Unit.Method; Function = $Unit.Function; Example = $Example; Complete = 'Yes'; Notes = ($Notes -join '; ') })

}

# Subscriptions need a WebSocket connection which is not supported
if ($SubscriptionRoot) {
    foreach ($Field in $Types[$SubscriptionRoot].fields) {
        $CsvRows.Add([PSCustomObject]@{ Category = "$ApiName/Subscriptions"; EndpointUri = "Subscription.$($Field.name)"; Method = 'GET'; Function = ''; Example = ''; Complete = 'No'; Notes = 'Subscription (WebSocket) is not supported' })
    }
}

#EndRegion  [ Endpoint Rows ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

Write-Verbose "Generated [ $($Units.Count) ] GraphQL functions from [ $($Operations.Count) ] operations ($(@($Units | Where-Object IsWrite).Count) write functions)"

return $CsvRows.ToArray()
