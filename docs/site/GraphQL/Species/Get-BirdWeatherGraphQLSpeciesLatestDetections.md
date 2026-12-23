---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
grand_parent: GraphQL
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesLatestDetections.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: GraphQL Species
PlatyPS schema version: 2024-05-01
title: Get-BirdWeatherGraphQLSpeciesLatestDetections
---

# Get-BirdWeatherGraphQLSpeciesLatestDetections

## SYNOPSIS

Most recent valid detection per station (one per station), newest first

## SYNTAX

### __AllParameterSets

```
Get-BirdWeatherGraphQLSpeciesLatestDetections [-SpeciesId] <string> [-Limit <int>]
 [-Property <string[]>] [-Raw] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-BWGSpeciesLatestDetections

## DESCRIPTION

The Get-BirdWeatherGraphQLSpeciesLatestDetections cmdlet invokes the species.latestDetections query of the BirdWeather GraphQL API

Most recent valid detection per station (one per station), newest first

By default the following properties are returned, use the Property parameter to select other properties:
behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
eclipse, id, mode, probability, ref, score, species.id, species.commonName,
species.scientificName, speciesId, station.id, station.name, timestamp

## EXAMPLES

### EXAMPLE 1

```powershell
Get-BirdWeatherGraphQLSpeciesLatestDetections -SpeciesId '123'
```

Returns the result of the species.latestDetections query of the BirdWeather GraphQL API

### EXAMPLE 2

```powershell
Get-BirdWeatherGraphQLSpeciesLatestDetections -SpeciesId '123' -Property 'behavior', 'behaviorCode'
```

Only returns the defined properties

## PARAMETERS

### -Limit

Maximum number of stations to return (default 20, max 50)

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

### -Property

The properties (GraphQL fields) of the Detection to return
Nested properties are defined with a dot, such as species.commonName
Default values:
behavior, behaviorCode, behaviorConfidence, certainty, confidence, coords.lat, coords.lon,
eclipse, id, mode, probability, ref, score, species.id, species.commonName,
species.scientificName, speciesId, station.id, station.name, timestamp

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

GraphQL : Query.species.latestDetections
Returns : Detection


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesLatestDetections.html)
