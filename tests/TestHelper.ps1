# Shared helpers for the Celerium.BirdWeather Pester tests
# This file is dot-sourced by each test file & is not a test file itself

# Environment variables that auto configure the module, the old names of the REST & GraphQL modules are included
$script:TestEnvironmentVariables = @(
    'BIRDWEATHER_BASE_URI', 'BIRDWEATHER_STATION_TOKEN', 'BIRDWEATHER_ADMIN_TOKEN', 'BIRDWEATHER_API_KEY'
    'BIRDWEATHERREST_BASE_URI', 'BIRDWEATHERREST_API_KEY', 'BIRDWEATHERREST_ADMIN_TOKEN'
    'BIRDWEATHERGRAPHQL_BASE_URI', 'BIRDWEATHERGRAPHQL_API_KEY'
)

function Get-TestRootPath {
    # The tests folder lives directly under the repository root
    return (Split-Path -Path $PSScriptRoot -Parent)
}

function Get-TestModulePath {
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget
    )

    $RootPath = Get-TestRootPath

    switch ($BuildTarget) {
        'built'     { return Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath $ModuleName) -ChildPath $Version }
        'notBuilt'  { return Join-Path -Path $RootPath -ChildPath $ModuleName }
    }
}

function Import-TestModule {
    <#
        Imports the module that is being tested

        Environment variables used to auto configure the module are removed during the import so that
        unit tests always start from a clean state, unless -KeepEnvironment is used (live tests)
    #>
    param (
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $true)]
        [string]$Version,

        [Parameter(Mandatory = $true)]
        [ValidateSet('built', 'notBuilt')]
        [string]$BuildTarget,

        [switch]$KeepEnvironment
    )

    $ModulePath = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $ModulePsd1 = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }

    $Saved = @{}
    if (-not $KeepEnvironment) {
        foreach ($Name in $script:TestEnvironmentVariables) {
            $Saved[$Name] = [Environment]::GetEnvironmentVariable($Name)
            [Environment]::SetEnvironmentVariable($Name, $null)
        }
    }

    try     { Import-Module -Name $ModulePsd1 -Force -ErrorAction Stop *> $null }
    finally { foreach ($Name in $Saved.Keys) { [Environment]::SetEnvironmentVariable($Name, $Saved[$Name]) } }
}

function Remove-TestModule {
    param ([string]$ModuleName)

    $ModuleVariables = 'BirdWeatherModuleStationToken', 'BirdWeatherModuleStationTokenType', 'BirdWeatherModuleApiSecretKey', 'BirdWeatherModuleBaseUri', 'BirdWeatherModuleUserAgent', 'BirdWeatherModuleJSONConversionDepth'
    foreach ($Name in $ModuleVariables) {
        Remove-Variable -Name $Name -Scope Global -Force -ErrorAction SilentlyContinue
    }

    # Debug variables that are created by the functions
    Get-Variable -Name '*_BirdWeather*_Parameters', '*_BW?*_Parameters' -Scope Global -ErrorAction SilentlyContinue | Remove-Variable -Scope Global -Force -ErrorAction SilentlyContinue

    if (Get-Module -Name $ModuleName) { Remove-Module -Name $ModuleName -Force }
}

function Add-FakeHttpException {
    # Windows PowerShell & PowerShell Core use different exception types, this type works for both
    if (-not ('FakeHttpException' -as [type])) {
        Add-Type -TypeDefinition @'
public class FakeHttpException : System.Exception
{
    public object Response { get; set; }
    public FakeHttpException(string message) : base(message) { }
}
'@
    }
}

function New-FakeWebResponse {
    # Creates an object that has the members of a web response which are used by the module
    param (
        [Parameter(Mandatory = $true)]
        [string]$Json,

        [int]$StatusCode = 200
    )

    [PSCustomObject]@{
        StatusCode          = $StatusCode
        StatusDescription   = 'OK'
        Headers             = @{ 'Content-Type' = 'application/json' }
        RawContentStream    = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Json))
    }
}

function Get-TestEndpointData {
    # Reads the endpoints.csv tracking file used to generate the public functions & documentation
    # The categories of the REST functions start with REST/ & the categories of the GraphQL functions with GraphQL/
    param (
        [Parameter(Mandatory = $true)]
        [ValidateSet('REST', 'GraphQL')]
        [string]$Api
    )

    $CsvPath = Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'endpoints.csv'
    $Rows    = @(Import-Csv -Path $CsvPath)

    $ApiRows = @($Rows | Where-Object { $_.Category -like "$Api/*" -and $_.Category -ne "$Api/Custom" })

    $Implemented = @($ApiRows | Where-Object { $_.Function } | ForEach-Object {

        if ($Api -eq 'REST') {

            # Every function that is not a GET is a write function, the species lookup only reads data but still uses POST
            $IsWrite    = $_.Method -ne 'GET'
            $IsLookup   = $_.Notes -like '*Lookup only*'

            # The {token} placeholder is kept as is in the resource uri, every other path parameter is replaced with its value
            $Pattern = ([regex]::Escape($_.EndpointUri) -replace '\\\{(?!token\\?\})[^}]+\}', '[^/{}]+') -replace '\\\{token\\?\}', '\{token\}'

            # Pester only exposes the keys of hashtables as variables in -ForEach tests
            @{
                FunctionName    = $_.Function
                EndpointUri     = $_.EndpointUri
                HttpMethod      = $_.Method
                IsWrite         = $IsWrite
                IsLookup        = $IsLookup
                HasToken        = $_.EndpointUri -like '*{token}*'
                ParameterSet    = if ($_.Notes -like '*Parameter set ById*') { 'ById' } elseif ($_.Notes -like '*Parameter set List*') { 'List' } else { '' }
                PathPattern     = '^' + $Pattern + '$'
                PathParameters  = ([regex]::Matches($_.EndpointUri, '\{(?!token\})[^}]+\}')).Count
            }

        }
        else {

            $Segments = @($_.EndpointUri -split '\.')

            @{
                FunctionName    = $_.Function
                EndpointUri     = $_.EndpointUri
                HttpMethod      = $_.Method
                Root            = $Segments[0]
                ExpectedPath    = @($Segments | Select-Object -Skip 1)
                IsWrite         = $_.Notes -like '*Write*'
                IsConnection    = $_.Notes -like '*Connection*'
                ParameterSet    = if ($_.Notes -match 'Parameter sets ([A-Za-z]+)') { $Matches[1] } else { '' }
            }

        }

    })

    [PSCustomObject]@{
        Implemented     = $Implemented
        NotImplemented  = @($ApiRows | Where-Object { -not $_.Function })
        Internal        = @($Rows | Where-Object { $_.Category -eq 'Internal' })
        Custom          = @($Rows | Where-Object { $_.Category -eq "$Api/Custom" })
        Rows            = $Rows
        ApiRows         = $ApiRows
    }
}

function Get-TestSpecPath {
    # The newest (highest version) BirdWeatherREST-<version>.json file in the docs folder, which is the spec the REST functions are generated from
    $Files = @(Get-ChildItem -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -Filter 'BirdWeatherREST-*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        $Text = $_.BaseName -replace '^BirdWeatherREST-v?', ''
        if ($Text -match '^\d+$') { $Text += '.0' }
        $Parsed = $null
        [PSCustomObject]@{ File = $_; Version = if ([System.Version]::TryParse($Text, [ref]$Parsed)) { $Parsed } else { [System.Version]'0.0' } }
    })

    if ($Files.Count -eq 0) { return $null }
    return ($Files | Sort-Object -Property Version, @{ Expression = { $_.File.LastWriteTime } } -Descending | Select-Object -First 1).File.FullName
}

function Get-TestGraphQLSchemaPath {
    # The GraphQL introspection result the GraphQL functions are generated from
    return Join-Path -Path (Join-Path -Path (Get-TestRootPath) -ChildPath 'docs') -ChildPath 'BirdWeatherGraphQL.json'
}

function Test-IsWindowsPlatform {
    return ($PSEdition -eq 'Desktop' -or $IsWindows)
}

function Get-TestParameterValue {
    # Creates a value that is valid for a function parameter
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.ParameterMetadata]$Parameter,

        [ValidateSet('REST', 'GraphQL')]
        [string]$Api = 'REST'
    )

    $ValidateSet    = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] } | Select-Object -First 1
    $ValidateRange  = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateRangeAttribute] } | Select-Object -First 1
    $Type           = $Parameter.ParameterType
    $ElementType    = if ($Type.IsArray) { $Type.GetElementType() } else { $Type }

    $ValidateScript = $Parameter.Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateScriptAttribute] } | Select-Object -First 1

    # A parameter that validates a file path needs a file that exists, the license file is only ever referenced
    $Value = if ($ValidateSet)                                      { $ValidateSet.ValidValues[0] }
             elseif ($ValidateScript -and $ElementType -eq [string]){ Join-Path -Path (Get-TestRootPath) -ChildPath 'LICENSE' }
             elseif ($ElementType -eq [string])                     { 'abc' }
             elseif ($ElementType -eq [int64])                      { if ($ValidateRange) { [int64]$ValidateRange.MinRange } else { 5 } }
             elseif ($ElementType -eq [int])                        { if ($ValidateRange) { [int]$ValidateRange.MinRange } else { 5 } }
             elseif ($ElementType -eq [double] -and $Api -eq 'GraphQL') { if ($ValidateRange) { [double]$ValidateRange.MinRange } else { 1.5 } }
             elseif ($ElementType -eq [double])                     { if ($ValidateRange) { [double]$ValidateRange.MaxRange } else { 0.5 } }
             elseif ($ElementType -eq [bool])                       { $true }
             elseif ($ElementType -eq [datetime])                   { [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc) }
             elseif ($ElementType -eq [hashtable])                  { @{ a = 1 } }
             else                                                   { 'abc' }

    if ($Type.IsArray) { return , @($Value) }
    return $Value
}

function Get-TestParameterSet {
    # Creates a hashtable of values for either the mandatory parameters or every parameter that is not a switch
    # of one parameter set of a command
    param (
        [Parameter(Mandatory = $true)]
        [System.Management.Automation.CommandInfo]$Command,

        [string]$ParameterSetName,

        [ValidateSet('REST', 'GraphQL')]
        [string]$Api = 'REST',

        [switch]$All
    )

    $Common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
    $Set    = @{}

    $SetInfo = if ($ParameterSetName -and $Command.ParameterSets.Count -gt 1) { $Command.ParameterSets | Where-Object { $_.Name -eq $ParameterSetName } | Select-Object -First 1 }
               elseif ($Command.DefaultParameterSet) { $Command.ParameterSets | Where-Object { $_.Name -eq $Command.DefaultParameterSet } | Select-Object -First 1 }
               else { $Command.ParameterSets | Select-Object -First 1 }

    foreach ($Parameter in $SetInfo.Parameters) {

        if ($Parameter.Name -in $Common -or $Parameter.ParameterType -eq [switch]) { continue }

        if ($All -or $Parameter.IsMandatory) { $Set[$Parameter.Name] = Get-TestParameterValue -Parameter $Command.Parameters[$Parameter.Name] -Api $Api }

    }

    return $Set
}
