---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
grand_parent: GraphQL
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesStations.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: GraphQL Species
PlatyPS schema version: 2024-05-01
title: Get-BirdWeatherGraphQLSpeciesStations
---

# Get-BirdWeatherGraphQLSpeciesStations

## SYNOPSIS

List stations with species detection

## SYNTAX

### __AllParameterSets

```
Get-BirdWeatherGraphQLSpeciesStations [-SpeciesId] <string> [-PeriodCount <int>]
 [-PeriodUnit <string>] [-PeriodFrom <datetime>] [-PeriodTo <datetime>] [-PeriodTimezone <string>]
 [-NorthEastLat <double>] [-NorthEastLon <double>] [-SouthWestLat <double>] [-SouthWestLon <double>]
 [-StationTypes <string[]>] [-Property <string[]>] [-Raw] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-BWGSpeciesStations

## DESCRIPTION

The Get-BirdWeatherGraphQLSpeciesStations cmdlet invokes the species.stations query of the BirdWeather GraphQL API

List stations with species detection

By default the following properties are returned, use the Property parameter to select other properties:
count, station.id, station.name

## EXAMPLES

### EXAMPLE 1

```powershell
Get-BirdWeatherGraphQLSpeciesStations -SpeciesId '123'
```

Returns the result of the species.stations query of the BirdWeather GraphQL API

### EXAMPLE 2

```powershell
Get-BirdWeatherGraphQLSpeciesStations -SpeciesId '123' -PeriodCount 7 -PeriodUnit 'day'
```

Returns the result for the last 7 days

### EXAMPLE 3

```powershell
Get-BirdWeatherGraphQLSpeciesStations -SpeciesId '123' -Property 'count', 'station.id'
```

Only returns the defined properties

## PARAMETERS

### -NorthEastLat

North-east bounding box coordinates - Latitude

```yaml
Type: System.Double
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NorthEastLon

North-east bounding box coordinates - Longitude

```yaml
Type: System.Double
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PeriodCount

Time period for query (defaults to last 24 hours) - Number of units of time

```yaml
Type: System.Int32
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PeriodFrom

Time period for query (defaults to last 24 hours) - From date, or an exact ISO 8601 date-time

```yaml
Type: System.DateTime
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PeriodTimezone

Time period for query (defaults to last 24 hours) - Timezone for from/to dates (and date-times without an offset)

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PeriodTo

Time period for query (defaults to last 24 hours) - To date, or an exact ISO 8601 date-time

```yaml
Type: System.DateTime
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PeriodUnit

Time period for query (defaults to last 24 hours) - Unit of time (minute/hour/day/week/month/year)

Allowed values:
'minute', 'hour', 'day', 'week', 'month', 'year'

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Property

The properties (GraphQL fields) of the StationCount to return
Nested properties are defined with a dot, such as species.commonName
Default values:
count, station.id, station.name

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Raw

Returns the full API response (data & errors) instead of only the requested data

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SouthWestLat

South-west bounding box coordinates - Latitude

```yaml
Type: System.Double
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SouthWestLon

South-west bounding box coordinates - Longitude

```yaml
Type: System.Double
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SpeciesId

Species ID

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- Id
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -StationTypes

Array of station types to filter on (optional).
One or more of: puc, puc:standard, puc:bat, birdnetpi, stream_youtube, stream_audio, app.
puc:standard and puc:bat partition puc and never overlap; a PUC with no recorded edition counts as standard.

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

GraphQL : Query.species.stations
Returns : StationCount


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesStations.html)
