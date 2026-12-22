<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-Command.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-14
        EMAIL:   celerium@Celerium.org
        Updated: 2026-11-22

    TODO:

.SYNOPSIS
    Generates the public REST functions from the BirdWeather OpenAPI spec

.DESCRIPTION
    The New-RESTPublicFunctions.ps1 script reads the BirdWeather OpenAPI (3.x) json file (docs\BirdWeatherREST-<version>.json)
    and generates a public function for every endpoint in the spec into the Public\REST folder of the module

    The script is run by build\New-Command.ps1 which also updates the module manifest & docs\endpoints.csv

    - GET endpoints are generated as Get- functions
    - POST endpoints are generated as New- functions
    - PUT & PATCH endpoints are generated as Set- functions
    - DELETE endpoints are generated as Remove- functions
    - An endpoint & its single item endpoint (/stations/{token}/detections & /stations/{token}/detections/{id})
      with the same method are combined into one function that uses the parameter sets 'List' & 'ById'.
      The original function names of the combined endpoints are kept as aliases
    - The properties of a JSON request body are generated as individual parameters
    - Every function also gets a short alias that replaces BirdWeatherREST with BWR

    Every function that is not a read-only GET function is a "write" function. Write functions support
    -WhatIf & -Confirm (ConfirmImpact High). The species lookup (POST /species/lookup) only reads data,
    it supports -WhatIf but never asks for confirmation

    The script never deletes a file. Files in the Public\REST folder that are no longer generated are moved to
    the archive folder (build\Archive\<date>) so nothing is lost

    The script does not change the module manifest or the endpoints.csv file. It returns the rows of the
    endpoints.csv file (every endpoint in the spec, regardless of method) as objects, the Category of
    the rows is REST/<Category>

.PARAMETER ModuleName
    The name of the module to generate functions for

    Example: Celerium.BirdWeather

.PARAMETER JsonSpec
    Path to the BirdWeather OpenAPI json file

    By default the file in the docs folder is the newest (highest version) BirdWeatherREST-<version>.json file

.PARAMETER GitHubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.PARAMETER ArchivePath
    Folder that files which are no longer generated are moved to

    By default build\Archive\<date> is used

.EXAMPLE
    .\New-RESTPublicFunctions.ps1

    Regenerates every public REST function & returns the rows of the endpoints.csv file

.EXAMPLE
    .\New-RESTPublicFunctions.ps1 -WhatIf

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

$ApiName        = 'REST'
$RootPath       = Split-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path (Join-Path -Path $ModulePath -ChildPath 'Public') -ChildPath $ApiName
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
if (-not $ArchivePath) { $ArchivePath = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss') }

if (-not $JsonSpec) {

    # The newest (highest version) BirdWeatherREST-<version>.json file in the docs folder is used
    $SpecFiles = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'docs') -Filter 'BirdWeatherREST-*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        $Text = $_.BaseName -replace '^BirdWeatherREST-v?', ''
        if ($Text -match '^\d+$') { $Text += '.0' }
        $Parsed = $null
        [PSCustomObject]@{ File = $_; Version = if ([System.Version]::TryParse($Text, [ref]$Parsed)) { $Parsed } else { [System.Version]'0.0' } }
    })

    if ($SpecFiles.Count) { $JsonSpec = ($SpecFiles | Sort-Object -Property Version, @{ Expression = { $_.File.LastWriteTime } } -Descending | Select-Object -First 1).File.FullName }
    else { $JsonSpec = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'BirdWeatherREST-1.20261114.json' }

}
if (-not (Test-Path -Path $JsonSpec -PathType Leaf)) { throw "The OpenAPI spec was not found at [ $JsonSpec ]" }

# The path parameter that holds the station token (or the station ID), it defaults to the stored API token and is not part of the function name
$TokenParameter = 'token'

# Path segments that are renamed in the function names
$SegmentNames = @{ 'stations' = 'Station' }

# POST endpoints that only look up data, they do not change anything and never ask for confirmation
$LookupEndpoints = @('/species/lookup')

# Query parameters that accept more than one value, the API expects them as a comma separated list
$ListParameters = @{
    'classification'    = @('avian', 'amphibian', 'reptile', 'mammal', 'bat', 'insect')
    'behavior'          = @('bat_search_open', 'bat_search_clutter', 'bat_chase', 'bat_feeding_buzz', 'bat_approach', 'bat_pass', 'bat_social')
}

# Public functions that are used by the example scripts
$ExampleMap = @{
    'Get-BirdWeatherRESTStationStats'       = 'Invoke-RESTStationOverviewExample'
    'Get-BirdWeatherRESTStationSpecies'     = 'Invoke-RESTStationOverviewExample'
    'Get-BirdWeatherRESTStationDetections'  = 'Invoke-DetectionExportExample'
}

$CommonParameters   = 'Verbose','Debug','ErrorAction','WarningAction','InformationAction','ErrorVariable','WarningVariable','InformationVariable','OutVariable','OutBuffer','PipelineVariable','ProgressAction','WhatIf','Confirm','AllResults','Raw'
$AutomaticVariables = 'Input','Args','This','Error','Host','Home','Pid','Pwd','Event','Sender','Matches','Profile','ForEach','Switch','PSItem','Null','True','False','Headers','Data'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function ConvertTo-PascalCase {
    param ([string]$Text)
    $Parts = $Text -split '[^A-Za-z0-9]+' | Where-Object { $_ }
    -join ($Parts | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) })
}

function ConvertTo-ApiName {
    # The API name that a PascalCase parameter maps to when it is not listed in a -NameMap
    param ([string]$Text)
    $Text.Substring(0,1).ToLowerInvariant() + $Text.Substring(1)
}

function ConvertTo-HelpText {
    param ([string]$Text)

    if (-not $Text) { return '' }

    $Text = $Text -replace '(?i)<br\s*/?>', "`n"
    $Text = $Text -replace '(?i)</?(p|li|ul|ol|div|h\d|pre|table|tr|thead|tbody)(\s[^>]*)?/?>', "`n"
    $Text = $Text -replace '(?i)</?(b|i|u|a|span|code|strong|em|td|th)(\s[^>]*)?/?>', ''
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

function ConvertTo-CategoryName {
    param ([string]$Tag)

    # Station Stats, Station Species, & Station Configuration are all station endpoints
    if ($Tag -match '^Station') { return 'Stations' }
    return (ConvertTo-PascalCase -Text $Tag)
}

function ConvertTo-FunctionNoun {
    param (
        [string]$Path,
        [bool]$InlineParameters
    )

    $Segments   = $Path.Trim('/') -split '/'
    $Parts      = [System.Collections.Generic.List[string]]::new()
    $Last       = $Segments.Count - 1
    $Index      = 0

    foreach ($Segment in $Segments) {

        if ($Segment -match '^\{(.+)\}$') {

            $ParamName = $Matches[1]
            if ($ParamName -ne $TokenParameter -and ($Index -eq $Last -or $InlineParameters)) {
                if ($ParamName -match '(?i)^(.*[_-])?id$' -and $Index -eq $Last) { $Parts.Add('ById') }
                else { $Parts.Add('By' + (ConvertTo-PascalCase -Text $ParamName)) }
            }

        }
        else {
            $Parts.Add($(if ($SegmentNames.ContainsKey($Segment)) { $SegmentNames[$Segment] } else { ConvertTo-PascalCase -Text $Segment }))
        }

        $Index++

    }

    return ($Parts -join '')
}

function Get-SampleValue {
    param ($Parameter)

    switch ($Parameter.ApiName) {
        'token'             { return "'21934'" }
        'commonName'        { return "'Black-capped Chickadee'" }
        'scientificName'    { return "'Poecile atricapillus'" }
        'species'           { return "'Poecile atricapillus_Black-capped Chickadee'" }
        'fields'            { return "'id', 'commonName'" }
        'name'              { return "'Backyard station'" }
        'lat'               { return '44.1528' }
        'lon'               { return '-103.339' }
    }

    if ($Parameter.Name -eq 'Path')     { return "'.\soundscape.flac'" }
    if ($Parameter.Enum)                { return "'$($Parameter.Enum[0])'" }
    if ($Parameter.Name -eq 'Id')       { return '12297900660' }

    switch -Regex ($Parameter.PsType) {
        '^\[bool'       { return '$true' }
        '^\[int64'      { return '120' }
        '^\[double'     { if ($null -ne $Parameter.Default) { return "$($Parameter.Default)" } elseif ($null -ne $Parameter.Min) { return "$($Parameter.Min)" } else { return '1' } }
        '^\[datetime'   { return "'2026-11-14T08:00:00Z'" }
    }

    return "'Example'"
}

function Get-OrdinalSortedItem {
    # Culture independent sorting so that Windows, Linux, & macOS generate identical files
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    if ($Items.Count -le 1) { return $Items }

    # The keys are sorted together with the item indexes, PowerShell passes a copy of an [object[]] items array to
    # [System.Array]::Sort so sorting the items directly would leave them in their original order
    $Keys   = [string[]]@($Items | ForEach-Object { "$(& $Key)" })
    $Order  = [int[]]@(0..($Items.Count - 1))
    [System.Array]::Sort($Keys, $Order, [System.StringComparer]::Ordinal)

    return @($Order | ForEach-Object { $Items[$_] })
}

function Resolve-SchemaRef {
    param ($Schema)

    while ($Schema -and $Schema -is [System.Collections.IDictionary] -and $Schema.Contains('$ref')) {
        $Schema = $Spec.components.schemas[($Schema['$ref'] -replace '^#/components/schemas/', '')]
    }

    return $Schema
}

function Get-WriteVerb {
    # GET = Get, POST = New, PUT\PATCH = Set, DELETE = Remove
    param (
        [string]$Method
    )

    switch ($Method) {
        'GET'       { 'Get' }
        'POST'      { 'New' }
        'DELETE'    { 'Remove' }
        default     { 'Set' }
    }
}

function Get-ParameterObject {
    # Converts an OpenAPI parameter or a request body property into one function parameter
    param (
        [string]$ApiName,
        [string]$In,
        $Schema,
        [string]$Description,
        [bool]$Required
    )

    $Schema     = Resolve-SchemaRef -Schema $Schema
    $Name       = ConvertTo-PascalCase -Text $ApiName
    if ($CommonParameters -contains $Name -or $AutomaticVariables -contains $Name) { $Name = $Name + 'Value' }

    $Type       = $Schema.type
    $Format     = $Schema.format
    $Items      = Resolve-SchemaRef -Schema $Schema.items
    $Text       = ConvertTo-HelpText -Text $Description

    $PsType = switch ($Type) {
        'integer'   { '[int64]' }
        'number'    { '[double]' }
        'boolean'   { '[bool]' }
        'array'     {
            switch ($Items.type) {
                'integer'   { '[int64[]]' }
                'number'    { '[double[]]' }
                'boolean'   { '[bool[]]' }
                default     { '[string[]]' }
            }
        }
        default     { if ($Format -eq 'date-time' -or $Text -match 'ISO ?8601') { '[datetime]' } else { '[string]' } }
    }

    $Enum = @($Schema.enum | Where-Object { $null -ne $_ } | ForEach-Object { "$_" } | Select-Object -Unique)

    # A comma separated list of values is exposed as an array
    if ($ListParameters.ContainsKey($ApiName) -and $Type -eq 'string') {
        $PsType = '[string[]]'
        $Enum   = $ListParameters[$ApiName]
    }

    $Min        = $Schema.minimum
    $Max        = $Schema.maximum
    $IsNumber   = $PsType -in '[int64]', '[double]'

    # Counts, pages, cursors, & IDs are always positive
    if ($PsType -eq '[int64]' -and $null -eq $Min -and $ApiName -match '(?i)^(limit|page|cursor)$|id$') { $Min = 1 }
    $Range = $null
    if ($IsNumber -and $null -ne $Min) {
        if ($null -eq $Max) { $Max = if ($PsType -eq '[int64]') { '9223372036854775807' } else { '1.7976931348623157E+308' } }
        $Range = @($Min, $Max | ForEach-Object { [string]::Format([System.Globalization.CultureInfo]::InvariantCulture, '{0}', $_) })
    }
    elseif ($IsNumber -and $null -ne $Max) {
        $Range = @('0', ([string]::Format([System.Globalization.CultureInfo]::InvariantCulture, '{0}', $Max)))
    }

    if (-not $Text) { $Text = "Defines the $ApiName value" }
    if ($PsType -eq '[datetime]') { $Text += "`nAccepts a date, it is sent to the API in UTC (ISO 8601)" }
    if ($null -ne $Schema.default -and $In -ne 'path') { $Text += "`nDefault value when not set: $("$($Schema.default)".ToLowerInvariant())" }

    return [PSCustomObject]@{
        Name        = $Name
        ApiName     = $ApiName
        In          = $In
        PsType      = $PsType
        Mandatory   = $Required
        Enum        = $Enum
        Range       = $Range
        Min         = $Min
        Max         = $Max
        Default     = $Schema.default
        Description = $Text
        Aliases     = @()
        IsToken     = ($In -eq 'path' -and $ApiName -eq $TokenParameter)
    }
}

function Get-ParameterModel {
    param (
        $Operation,
        [string]$Path,
        [string]$Verb
    )

    $Path_      = [System.Collections.Generic.List[object]]::new()
    $Query      = [System.Collections.Generic.List[object]]::new()
    $Body       = [System.Collections.Generic.List[object]]::new()
    $BodyType   = $null

    foreach ($Parameter in @($Operation.parameters)) {

        if ($null -eq $Parameter) { continue }

        $Converted = Get-ParameterObject -ApiName $Parameter.name -In $Parameter.in -Schema $Parameter.schema -Description $Parameter.description -Required ($Parameter.in -eq 'path' -or $Parameter.required -eq $true)

        switch ($Parameter.in) {
            'path'  { $Path_.Add($Converted) }
            'query' { $Query.Add($Converted) }
        }

    }

    foreach ($Parameter in $Path_) {
        if ($Parameter.IsToken) {
            # The station token defaults to the station token that was stored with Add-BirdWeatherAPIKey
            $Parameter.Mandatory    = $false
            $Parameter.Aliases      = @('StationToken', 'StationId')
            $Parameter.Description  = "Defines the station token, or the numeric station ID (such as 21934) of a public station or when an administrator API token is used`n`nThe PUC-21934 style name of a station is not accepted by the API`n`nBy default the station token defined by Add-BirdWeatherAPIKey is used"
        }
    }

    if ($Operation.requestBody) {

        $Content = $Operation.requestBody.content

        if ($Content.Contains('application/json') -or $Content.Contains('application/x-www-form-urlencoded')) {

            $BodyType   = 'Json'
            $Media      = if ($Content.Contains('application/json')) { $Content['application/json'] } else { $Content['application/x-www-form-urlencoded'] }
            $Schema     = Resolve-SchemaRef -Schema $Media.schema

            foreach ($Name in @($Schema.properties.Keys)) {
                $Property = $Schema.properties[$Name]
                $Resolved = Resolve-SchemaRef -Schema $Property
                $Body.Add((Get-ParameterObject -ApiName $Name -In 'body' -Schema $Resolved -Description $Resolved.description -Required (@($Schema.required) -contains $Name)))
            }

        }
        elseif ($Content.Contains('application/octet-stream')) {

            $BodyType = 'File'
            $Description = "Defines the path of the file that is sent as the request body`n`n$(ConvertTo-HelpText -Text $Operation.requestBody.description)".TrimEnd()
            $Body.Add([PSCustomObject]@{
                Name        = 'Path'
                ApiName     = 'path'
                In          = 'file'
                PsType      = '[string]'
                Mandatory   = $true
                Enum        = @()
                Range       = $null
                Min         = $null
                Max         = $null
                Default     = $null
                Description = $Description
                Aliases     = @('FilePath')
                IsToken     = $false
            })

        }
        else { throw "The request body media types [ $($Content.Keys -join ', ') ] of [ $Path ] are not supported" }

    }

    # Parameter names must be unique within one function
    $Names = @($Path_ + $Query + $Body | ForEach-Object { $_.Name.ToLowerInvariant() })
    $Duplicate = $Names | Group-Object | Where-Object Count -gt 1
    if ($Duplicate) { throw "The parameter [ $($Duplicate.Name -join ', ') ] is used more than once by [ $Path ]" }

    $PathParameters = @($Path_)
    $Query          = @(Get-OrdinalSortedItem -Items @($Query) -Key { $_.Name.ToLowerInvariant() })
    $Body           = @($Body | Where-Object { $_ })

    # The first paging parameter decides how AllResults pages through the results
    $Paging = if ($Query | Where-Object { $_.Name -eq 'Cursor' }) { 'Cursor' } elseif ($Query | Where-Object { $_.Name -eq 'Page' }) { 'Page' } else { $null }

    # The property of the response that holds the results, an array is preferred when there is more than one property
    $ResultProperty = $null
    foreach ($Code in '200', '201') {
        $Response = $Operation.responses[$Code]
        if (-not $Response) { continue }
        $Schema = Resolve-SchemaRef -Schema $Response.content['application/json'].schema
        $Candidates = @($Schema.properties.Keys | Where-Object { $_ -ne 'success' })
        if ($Candidates.Count -eq 1) { $ResultProperty = $Candidates[0] }
        elseif ($Candidates.Count -gt 1) { $ResultProperty = $Candidates | Where-Object { (Resolve-SchemaRef -Schema $Schema.properties[$_]).type -eq 'array' } | Select-Object -First 1 }
        break
    }

    return [PSCustomObject]@{
        PathParameters      = $PathParameters
        QueryParameters     = $Query
        BodyParameters      = $Body
        BodyType            = $BodyType
        Paging              = $Paging
        ResultProperty      = $ResultProperty
        LimitParameter      = $Query | Where-Object { $_.Name -eq 'Limit' } | Select-Object -First 1
        RenamedParameters   = @($Query | Where-Object { (ConvertTo-ApiName -Text $_.Name) -cne $_.ApiName })
        OrderedParameters   = @(
                                $PathParameters | Where-Object { -not $_.IsToken }
                                $PathParameters | Where-Object { $_.IsToken }
                                $Body | Where-Object Mandatory
                                $Query | Where-Object Mandatory
                                $Query | Where-Object { -not $_.Mandatory }
                                $Body | Where-Object { -not $_.Mandatory }
                            ) | Where-Object { $_ }
    }
}

function Get-MemberCode {
    # Creates the code that builds the request for one endpoint of a function
    param (
        $Member,
        [string]$Pad
    )

    $Model      = $Member.Model
    $Endpoint   = $Member.Endpoint
    $Lines      = [System.Collections.Generic.List[string]]::new()

    $UriTemplate = $Endpoint.Path
    $Inline      = $false
    foreach ($PathParameter in ($Model.PathParameters | Where-Object { -not $_.IsToken })) {
        $UriTemplate = $UriTemplate.Replace("{$($PathParameter.ApiName)}", "`$([System.Uri]::EscapeDataString(`$$($PathParameter.Name)))")
        $Inline      = $true
    }
    # The {token} placeholder is replaced by the request function so that the token is never part of messages or debug output
    if ($Inline) { $Lines.Add("$Pad`$ResourceUri = `"$UriTemplate`"") } else { $Lines.Add("$Pad`$ResourceUri = '$UriTemplate'") }

    if ($Model.QueryParameters.Count) {
        $UriCall = "$Pad`$UriParameters = Get-BirdWeatherRESTUriParameter -BoundParameter `$PSBoundParameters -Include $(($Model.QueryParameters | ForEach-Object { "'$($_.Name)'" }) -join ', ')"
        if ($Model.RenamedParameters.Count) {
            $UriCall += " -NameMap @{ $(($Model.RenamedParameters | ForEach-Object { "'$($_.Name)' = '$($_.ApiName)'" }) -join '; ') }"
        }
        $Lines.Add($UriCall)
    }
    else { $Lines.Add("$Pad`$UriParameters = @{}") }

    if ($Model.Paging -and $Model.LimitParameter) {
        $PageSize = if ($Model.LimitParameter.Max) { $Model.LimitParameter.Max } else { 100 }
        $Lines.Add("${Pad}if (`$AllResults -and -not `$PSBoundParameters.ContainsKey('$($Model.LimitParameter.Name)')) { `$UriParameters['$($Model.LimitParameter.ApiName)'] = $PageSize }")
    }

    if ($Model.BodyType -eq 'Json') {
        $Names = ($Model.BodyParameters | ForEach-Object { "'$($_.Name)'" }) -join ', '
        $Lines.Add("$Pad`$HasData = `$true")
        $Lines.Add("$Pad`$RequestData = Get-BirdWeatherRESTUriParameter -BoundParameter `$PSBoundParameters -Include $Names")
    }
    elseif ($Model.BodyType -eq 'File') {
        $Lines.Add("$Pad`$RequestFile = (Resolve-Path -LiteralPath `$Path).ProviderPath")
    }

    $Lines.Add("$Pad`$ResultProperty = $(if ($Model.ResultProperty) { "'$($Model.ResultProperty)'" } else { '$null' })")
    if ($Member.Unit.Paged) { $Lines.Add("$Pad`$Pagination = $(if ($Model.Paging) { "'$($Model.Paging)'" } else { '$null' })") }

    return $Lines
}

#EndRegion  [ Helper Functions ]

#Region     [ Read Spec ]

Write-Verbose " - (1/5) - $(Get-Date -Format MM-dd-HH:mm) - Reading OpenAPI spec"

$Spec = Get-Content -Path $JsonSpec -Raw | ConvertFrom-Json -AsHashtable -Depth 100

# Private functions, they can not be reused as public function names
$PrivateFiles       = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse) -Key { $_.FullName -replace '\\', '/' })
$PrivateFunctions   = foreach ($File in $PrivateFiles) {
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
    $Defined = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }
    foreach ($Function in $Defined) { [PSCustomObject]@{ Name = $Function.Name; File = $File } }
}

$Endpoints = [System.Collections.Generic.List[object]]::new()

foreach ($Path in (Get-OrdinalSortedItem -Items @($Spec.paths.Keys))) {
    foreach ($Method in 'get','post','put','patch','delete') {

        $Operation = $Spec.paths[$Path][$Method]
        if (-not $Operation) { continue }

        # Parameters that are shared by every operation of a path
        $Operation['parameters'] = @(@($Spec.paths[$Path]['parameters']) + @($Operation['parameters']) | Where-Object { $_ })

        $Tag        = if ($Operation.tags) { @($Operation.tags)[0] } else { 'Other' }
        $Summary    = ((ConvertTo-HelpText -Text $Operation.summary) -split "`n")[0]
        $Lookup     = ($Method -eq 'post') -and ($LookupEndpoints -contains $Path)
        $Verb       = Get-WriteVerb -Method $Method.ToUpper()

        $Endpoints.Add([PSCustomObject]@{
            Path        = $Path
            Method      = $Method.ToUpper()
            Operation   = $Operation
            Tag         = $Tag
            Category    = ConvertTo-CategoryName -Tag $Tag
            Summary     = $Summary
            IsWrite     = ($Method -ne 'get')
            Lookup      = $Lookup
            Verb        = $Verb
            Function    = $null
            Unit        = $null
            SetName     = $null
        })

    }
}

#EndRegion  [ Read Spec ]

#Region     [ Function Names ]

Write-Verbose " - (2/5) - $(Get-Date -Format MM-dd-HH:mm) - Creating unique function names"

$Reserved = @($PrivateFunctions.Name)

foreach ($Endpoint in $Endpoints) { $Endpoint.Function = "$($Endpoint.Verb)-BirdWeatherREST" + (ConvertTo-FunctionNoun -Path $Endpoint.Path -InlineParameters $false) }

# Paths that only differ by a path parameter need the parameter in the name
$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    foreach ($Endpoint in $Group.Group) { $Endpoint.Function = "$($Endpoint.Verb)-BirdWeatherREST" + (ConvertTo-FunctionNoun -Path $Endpoint.Path -InlineParameters $true) }
}

# Different methods with the same verb (such as PUT & PATCH) need the method in the name
$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    if (($Group.Group.Method | Select-Object -Unique).Count -gt 1) {
        foreach ($Endpoint in $Group.Group) { $Endpoint.Function = $Endpoint.Function + (ConvertTo-PascalCase -Text $Endpoint.Method.ToLowerInvariant()) }
    }
}

$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    foreach ($Endpoint in $Group.Group) { $Endpoint.Function = $Endpoint.Function + (ConvertTo-PascalCase -Text $Endpoint.Tag) }
}

$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
if ($Duplicates) { throw "Unable to create unique function names for [ $($Duplicates.Name -join ', ') ]" }

#EndRegion  [ Function Names ]

#Region     [ Combine Endpoints ]

Write-Verbose " - (3/5) - $(Get-Date -Format MM-dd-HH:mm) - Combining list & single item endpoints"

foreach ($Endpoint in $Endpoints) {
    $Endpoint | Add-Member -NotePropertyName Model -NotePropertyValue (Get-ParameterModel -Operation $Endpoint.Operation -Path $Endpoint.Path -Verb $Endpoint.Verb)
}

$Units = [System.Collections.Generic.List[object]]::new()

foreach ($Endpoint in $Endpoints) {

    if ($Endpoint.Unit) { continue }

    $Child  = $null
    $Parent = $Endpoint

    # An endpoint is only combined with its single item endpoint, such as /stations/{token}/detections & /stations/{token}/detections/{id}
    if ($Endpoint.Method -eq 'GET') {

        $Candidates = @($Endpoints | Where-Object {
            -not $_.Unit -and $_.Path -match '^(?<parent>.+)/\{(?<name>[^/{}]+)\}$' -and $Matches['parent'] -eq $Endpoint.Path -and $Matches['name'] -ne $TokenParameter -and
            $_.Method -eq $Endpoint.Method -and $_.Category -eq $Endpoint.Category
        })

        foreach ($Candidate in $Candidates) {

            # A parameter that is in both endpoints is shared by both parameter sets, unless its type differs
            $Conflicts = @(foreach ($ChildParameter in $Candidate.Model.OrderedParameters) {
                $ParentParameter = $Endpoint.Model.OrderedParameters | Where-Object { $_.Name -ieq $ChildParameter.Name } | Select-Object -First 1
                if ($ParentParameter -and ($ParentParameter.PsType -ne $ChildParameter.PsType -or ($ParentParameter.Enum -join '|') -ne ($ChildParameter.Enum -join '|'))) { $ChildParameter.Name }
                elseif ($ChildParameter.Name -in 'Raw', 'AllResults') { $ChildParameter.Name }
            })

            if ($Conflicts.Count -eq 0) { $Child = $Candidate; break }
            Write-Verbose "Not combining [ $($Candidate.Function) ] into [ $($Endpoint.Function) ], parameters with different types [ $($Conflicts -join ', ') ]"

        }

    }

    $Unit = [PSCustomObject]@{
        Function        = $Parent.Function
        Verb            = $Parent.Verb
        Method          = $Parent.Method
        Category        = $Parent.Category
        IsWrite         = $Parent.IsWrite
        Lookup          = $Parent.Lookup
        Members         = @()
        OldNames        = @()
    }

    $Members = @( [PSCustomObject]@{ Endpoint = $Parent; Model = $Parent.Model; Unit = $Unit; SetName = $null } )

    if ($Child) {
        $Members[0].SetName = 'List'
        $Members += [PSCustomObject]@{ Endpoint = $Child; Model = $Child.Model; Unit = $Unit; SetName = 'ById' }
        $Unit.OldNames      = @($Child.Function)
        $Child.Unit         = $Unit
        $Child.Function     = $Parent.Function
        $Child.SetName      = 'ById'
    }

    $Unit.Members   = $Members
    $Unit | Add-Member -NotePropertyName Paged -NotePropertyValue ([bool]($Members.Model | Where-Object Paging))
    $Parent.Unit    = $Unit
    $Units.Add($Unit)

}

$Units = @(Get-OrdinalSortedItem -Items @($Units) -Key { "$($_.Category)|$($_.Function)" })

#EndRegion  [ Combine Endpoints ]

#Region     [ Generate Functions ]

Write-Verbose " - (4/5) - $(Get-Date -Format MM-dd-HH:mm) - Generating [ $($Units.Count) ] functions"

if ($PSCmdlet.ShouldProcess($PublicPath, 'Prepare the public function folder')) {
    # Existing files are overwritten, files that are no longer generated are moved to the archive folder below
    if (-not (Test-Path -Path $PublicPath)) { New-Item -Path $PublicPath -ItemType Directory > $null }
}

$GeneratedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Unit in $Units) {

    $FunctionName   = $Unit.Function
    $Merged         = $Unit.Members.Count -gt 1
    $Members        = $Unit.Members
    $AllModels      = @($Members.Model)

    $AllNames       = @($AllModels.OrderedParameters.Name)
    $AnyPaging      = [bool]($AllModels | Where-Object Paging)
    $AnyToken       = [bool]($AllModels.PathParameters | Where-Object IsToken)
    $AnyJson        = [bool]($AllModels | Where-Object { $_.BodyType -eq 'Json' })
    $AnyFile        = [bool]($AllModels | Where-Object { $_.BodyType -eq 'File' })

    #Region     [ Help ]

    $Help = [System.Collections.Generic.List[string]]::new()
    $Help.Add('<#')
    $Help.Add('    .SYNOPSIS')
    $Help.Add((Format-HelpBlock -Text (($Members | ForEach-Object { $_.Endpoint.Summary } | Select-Object -Unique) -join ' / ')))
    $Help.Add('')
    $Help.Add('    .DESCRIPTION')

    foreach ($Member in $Members) {

        $Endpoint       = $Member.Endpoint
        $Summary        = if ($Endpoint.Summary) { $Endpoint.Summary } else { "Calls the $($Endpoint.Path) endpoint" }
        $Description    = ConvertTo-HelpText -Text $Endpoint.Operation.description

        $Prefix = if ($Merged) { "Parameter set [ $($Member.SetName) ] - " } else { '' }
        $Help.Add((Format-HelpBlock -Text "${Prefix}The $FunctionName cmdlet invokes the $($Endpoint.Method) method of the $($Endpoint.Path) endpoint ($($Summary.TrimEnd('.')))"))
        $Help.Add('')
        if ($Description) {
            $Help.Add((Format-HelpBlock -Text $Description))
            $Help.Add('')
        }

    }

    if ($Unit.IsWrite -and -not $Unit.Lookup) {
        $Help.Add('        This is a write function. It changes data in BirdWeather. Use -WhatIf to see the request without sending it')
    }
    elseif ($Help[$Help.Count - 1] -eq '') { $Help.RemoveAt($Help.Count - 1) }

    $Documented = @{}
    foreach ($Member in $Members) {
        foreach ($Parameter in $Member.Model.OrderedParameters) {

            if ($Documented.ContainsKey($Parameter.Name)) { continue }
            $Documented[$Parameter.Name] = $true

            $Help.Add('')
            $Help.Add("    .PARAMETER $($Parameter.Name)")
            $Help.Add((Format-HelpBlock -Text $Parameter.Description))

            if ($Parameter.Enum.Count -gt 0) {
                $Help.Add('')
                $Help.Add('        Allowed values:')
                $Help.Add("        $(($Parameter.Enum | ForEach-Object { "'$_'" }) -join ', ')")
            }

            if ($Parameter.Range) {
                $Help.Add('')
                $Help.Add("        Valid range: $($Parameter.Range[0]) - $($Parameter.Range[1])".Replace('9223372036854775807', [string]::Format('{0}', [int64]::MaxValue)))
            }

            if ($Parameter.PsType -like '*[[]]') {
                $Help.Add('')
                $Help.Add('        Accepts multiple values')
            }

        }
    }

    if ($AnyPaging) {
        $Help.Add('')
        $Help.Add('    .PARAMETER AllResults')
        $Help.Add('        Returns all items from the endpoint by following the pagination')
        $Help.Add('')
        $Help.Add('        When using this parameter there is no need to use the cursor or page parameters')
        $Help.Add('        Unless the limit parameter is set, the largest page size is used')
    }

    $Help.Add('')
    $Help.Add('    .PARAMETER Raw')
    $Help.Add('        Returns the full API response (including the success flag) instead of only the results')

    foreach ($Member in $Members) {

        $Endpoint   = $Member.Endpoint
        $Model      = $Member.Model

        $MandatorySplat = ($Model.OrderedParameters | Where-Object { $_.Mandatory } | ForEach-Object { "-$($_.Name) $(Get-SampleValue -Parameter $_)" }) -join ' '
        $BaseCommand    = (@($FunctionName, $MandatorySplat) | Where-Object { $_ }) -join ' '
        $WhatIfText     = if ($Endpoint.IsWrite) { ' -WhatIf' } else { '' }

        $Help.Add('')
        $Help.Add('    .EXAMPLE')
        $Help.Add("        $BaseCommand$WhatIfText")
        $Help.Add('')

        if ($Endpoint.IsWrite) { $Help.Add("        Shows the $($Endpoint.Method) request to the $($Endpoint.Path) endpoint without sending it") }
        else                   { $Help.Add("        Returns the result of the $($Endpoint.Path) endpoint") }

        if ($Model.PathParameters | Where-Object IsToken) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $((@($BaseCommand) + '-Token 21934') -join ' ')$WhatIfText")
            $Help.Add('')
            $Help.Add("        Uses the defined station token (or station ID) instead of the station token that was stored with Add-BirdWeatherAPIKey")
        }

        if (-not $Endpoint.IsWrite -and $Model.LimitParameter) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -$($Model.LimitParameter.Name) 10")
            $Help.Add('')
            $Help.Add("        Returns the result of the $($Endpoint.Path) endpoint limited to 10 items")
        }

        if ($Model.Paging) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -AllResults")
            $Help.Add('')
            $Help.Add("        Returns every item from the $($Endpoint.Path) endpoint by following the pagination")
        }

    }

    $Help.Add('')
    $Help.Add('    .NOTES')

    foreach ($Member in $Members) { $Help.Add("        Endpoint : $($Member.Endpoint.Method) $($Member.Endpoint.Path)") }

    $Help.Add('')
    $Help.Add('    .LINK')
    $Help.Add("        $GitHubPageUri/site/$ApiName/$($Unit.Category)/$FunctionName.html")
    $Help.Add('#>')

    #EndRegion  [ Help ]

    #Region     [ Code ]

    $Aliases = @(@($FunctionName -replace '-BirdWeatherREST', '-BWR') + @($Unit.OldNames) + @($Unit.OldNames | ForEach-Object { $_ -replace '-BirdWeatherREST', '-BWR' }))
    $Aliases = @($Aliases | Select-Object -Unique)
    $Unit | Add-Member -NotePropertyName Aliases -NotePropertyValue $Aliases -Force

    $Binding = @()
    if ($Merged) { $Binding += "DefaultParameterSetName = 'List'" }
    if ($Unit.IsWrite) {
        $Binding += 'SupportsShouldProcess = $true'
        $Binding += "ConfirmImpact = '$(if ($Unit.Lookup) { 'None' } else { 'High' })'"
    }

    $Code = [System.Collections.Generic.List[string]]::new()
    $Code.Add("function $FunctionName {")
    foreach ($Line in $Help) { $Code.Add($Line) }
    $Code.Add('')
    $Code.Add("    [CmdletBinding($($Binding -join ', '))]")
    $Code.Add("    [Alias($(($Aliases | ForEach-Object { "'$_'" }) -join ', '))]")
    $Code.Add('    param (')

    $ParamLines = [System.Collections.Generic.List[string]]::new()

    # A parameter that is in more than one parameter set is only declared once
    $Declared = [ordered]@{}
    foreach ($Member in $Members) {
        $Position = 0
        foreach ($Parameter in $Member.Model.OrderedParameters) {
            $Key = $Parameter.Name.ToLowerInvariant()
            if (-not $Declared.Contains($Key)) { $Declared[$Key] = [System.Collections.Generic.List[object]]::new() }
            $Declared[$Key].Add([PSCustomObject]@{ Member = $Member; Parameter = $Parameter; Position = $(if ($Parameter.In -eq 'path' -and -not $Parameter.IsToken) { $Position++; $Position - 1 }) })
        }
    }

    foreach ($Entries in $Declared.Values) {

        $First  = $Entries[0].Parameter
        $Lines  = [System.Collections.Generic.List[string]]::new()

        foreach ($Entry in $Entries) {

            $SetText = if ($Entry.Member.SetName) { ", ParameterSetName = '$($Entry.Member.SetName)'" } else { '' }

            if ($Entry.Parameter.In -eq 'path' -and -not $Entry.Parameter.IsToken) {
                $Lines.Add("        [Parameter(Mandatory = `$true, Position = $($Entry.Position), ValueFromPipelineByPropertyName = `$true$SetText)]")
            }
            else {
                $Lines.Add("        [Parameter(Mandatory = `$$($Entry.Parameter.Mandatory.ToString().ToLower())$SetText)]")
            }

        }

        $ParameterAliases = [System.Collections.Generic.List[string]]::new()
        foreach ($Alias in $First.Aliases) { $ParameterAliases.Add("'$Alias'") }
        if ($First.In -eq 'path' -and -not $First.IsToken -and $First.Name -ine $First.ApiName) { $ParameterAliases.Add("'$($First.ApiName)'") }
        if ($ParameterAliases.Count) { $Lines.Add("        [Alias($($ParameterAliases -join ', '))]") }

        if ($First.In -eq 'path' -or $First.In -eq 'file' -or ($First.Mandatory -and $First.PsType -eq '[string]')) { $Lines.Add('        [ValidateNotNullOrEmpty()]') }
        if ($First.In -eq 'file') { $Lines.Add('        [ValidateScript({ Test-Path -LiteralPath $_ -PathType Leaf })]') }
        if ($First.Enum.Count -gt 0) { $Lines.Add("        [ValidateSet($(($First.Enum | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ', '))]") }
        if ($First.Range) { $Lines.Add("        [ValidateRange($($First.Range[0]), $($First.Range[1]))]") }

        $Lines.Add("        $($First.PsType)`$$($First.Name)")
        $ParamLines.Add(($Lines -join "`n"))

    }

    if ($AnyPaging) {
        $PagingSet = ($Members | Where-Object { $_.Model.Paging } | Select-Object -First 1).SetName
        $PagingSetText = if ($PagingSet) { ", ParameterSetName = '$PagingSet'" } else { '' }
        $ParamLines.Add("        [Parameter(Mandatory = `$false$PagingSetText)]`n        [switch]`$AllResults")
    }
    $ParamLines.Add("        [Parameter(Mandatory = `$false)]`n        [switch]`$Raw")

    $Code.Add(($ParamLines -join ",`n`n"))
    $Code.Add('    )')
    $Code.Add('')
    $Code.Add('    begin {')
    $Code.Add('')
    $Code.Add('        $FunctionName   = $MyInvocation.InvocationName')
    $Code.Add('        $ParameterName  = $FunctionName + ''_Parameters'' -replace ''-'',''_''')
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    process {')
    $Code.Add('')
    $Code.Add('        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"')
    $Code.Add('')

    if ($AnyJson) { $Code.Add('        $HasData = $false'); $Code.Add('        $RequestData = $null') }
    if ($AnyFile) { $Code.Add('        $RequestFile = $null') }
    if ($AnyJson -or $AnyFile) { $Code.Add('') }

    if ($Merged) {

        $Code.Add('        switch ($PSCmdlet.ParameterSetName) {')
        foreach ($Member in ($Members | Sort-Object { $_.SetName -ne 'ById' })) {
            $Label = if ($Member.SetName -eq 'List') { 'default' } else { "'$($Member.SetName)'" }
            $Code.Add("            $Label {")
            foreach ($Line in (Get-MemberCode -Member $Member -Pad '                ')) { $Code.Add($Line) }
            $Code.Add('            }')
        }
        $Code.Add('        }')

    }
    else {
        foreach ($Line in (Get-MemberCode -Member $Members[0] -Pad '        ')) { $Code.Add($Line) }
    }

    $Code.Add('')
    $Code.Add('        $InvokeParams = @{')
    $Code.Add("            Method          = '$($Unit.Method)'")
    $Code.Add('            ResourceURI     = $ResourceUri')
    $Code.Add('            UriFilter       = $UriParameters')
    $Code.Add('            ResultProperty  = $ResultProperty')
    if ($AnyPaging) { $Code.Add('            AllResults      = $AllResults') }
    $Code.Add('            Raw             = $Raw')
    if ($AnyToken)  { $Code.Add('            Token           = $Token') }
    $Code.Add('        }')
    if ($AnyPaging) { $Code.Add('        if ($Pagination) { $InvokeParams.Pagination = $Pagination }') }
    if ($AnyJson)   { $Code.Add('        if ($HasData) { $InvokeParams.Data = $RequestData }') }
    if ($AnyFile)   { $Code.Add('        if ($RequestFile) { $InvokeParams.InFile = $RequestFile }') }

    $Code.Add('')
    if ($AnyToken) {
        # Keeps the station token out of the debug variable
        $Code.Add('        $DebugParams = $InvokeParams.Clone()')
        $Code.Add('        if ($DebugParams.Token) { $DebugParams.Token = ''*******'' }')
        $Code.Add('        Set-Variable -Name $ParameterName -Value $DebugParams -Scope Global -Force -Confirm:$false -WhatIf:$false')
    }
    else { $Code.Add('        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false') }
    $Code.Add('')

    if ($Unit.IsWrite) {
        $Code.Add("        if (`$PSCmdlet.ShouldProcess(`$ResourceUri, `"`$FunctionName ($($Unit.Method))`")) {")
        $Code.Add('            return Invoke-BirdWeatherRequest -Api REST @InvokeParams')
        $Code.Add('        }')
    }
    else {
        $Code.Add('        return Invoke-BirdWeatherRequest -Api REST @InvokeParams')
    }

    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    end {}')
    $Code.Add('')
    $Code.Add('}')

    #EndRegion  [ Code ]

    $FolderPath = Join-Path -Path $PublicPath -ChildPath $Unit.Category
    $FilePath   = Join-Path -Path $FolderPath -ChildPath "$FunctionName.ps1"

    if ($PSCmdlet.ShouldProcess($FilePath, 'Create public function')) {
        if (-not (Test-Path -Path $FolderPath)) { New-Item -Path $FolderPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllText($FilePath, (($Code -join "`n") + "`n"), $Utf8NoBom)
    }

    $GeneratedFiles.Add($FilePath)

}

# Nothing is deleted. Files that are no longer generated (such as functions of an older spec) are moved to the archive folder
# because ModuleBuilder would add every file in the Public folder to the built module
$GeneratedSet = [System.Collections.Generic.HashSet[string]]::new([string[]]@($GeneratedFiles), [System.StringComparer]::OrdinalIgnoreCase)
$StaleFiles   = @(Get-ChildItem -Path $PublicPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object { -not $GeneratedSet.Contains($_.FullName) })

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

# The rows of the endpoints.csv file, the manifest & the file are written by build\New-Command.ps1
$CsvRows = [System.Collections.Generic.List[object]]::new()

foreach ($Endpoint in (Get-OrdinalSortedItem -Items @($Endpoints) -Key { "$($_.Path)|$(@('GET','POST','PUT','PATCH','DELETE').IndexOf($_.Method))" })) {

    $Notes = [System.Collections.Generic.List[string]]::new()

    if ($Endpoint.SetName) { $Notes.Add("Parameter set $($Endpoint.SetName)") }
    if ($Endpoint.Lookup) { $Notes.Add('Lookup only') }
    elseif ($Endpoint.IsWrite) { $Notes.Add('Write') }
    if ($Endpoint.Model.BodyType -eq 'File') { $Notes.Add('Uploads a file') }

    $Example = if ($ExampleMap.ContainsKey($Endpoint.Function) -and -not $Endpoint.IsWrite) { $ExampleMap[$Endpoint.Function] } else { '' }

    $CsvRows.Add([PSCustomObject]@{ Category = "$ApiName/$($Endpoint.Category)"; EndpointUri = $Endpoint.Path; Method = $Endpoint.Method; Function = $Endpoint.Function; Example = $Example; Complete = 'Yes'; Notes = ($Notes -join '; ') })

}

#EndRegion  [ Endpoint Rows ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$MergedCount    = @($Units | Where-Object { $_.Members.Count -gt 1 }).Count
$WriteCount     = @($Units | Where-Object IsWrite).Count

Write-Verbose "Generated [ $($Units.Count) ] REST functions ([ $WriteCount ] write, [ $MergedCount ] combined) across [ $(($Units.Category | Select-Object -Unique).Count) ] categories, tracked [ $($Endpoints.Count) ] endpoints"

return $CsvRows.ToArray()
