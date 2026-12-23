---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
grand_parent: GraphQL
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStation.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: GraphQL Stations
PlatyPS schema version: 2024-05-01
title: Get-BirdWeatherGraphQLStation
---

# Get-BirdWeatherGraphQLStation

## SYNOPSIS

Get the station

## SYNTAX

### __AllParameterSets

```
Get-BirdWeatherGraphQLStation [-StationId] <string> [-Property <string[]>] [-Raw]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-BWGStation

## DESCRIPTION

The Get-BirdWeatherGraphQLStation cmdlet invokes the station query of the BirdWeather GraphQL API

By default the following properties are returned, use the Property parameter to select other properties:
audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
portableDetections, source, state, timezone, type, videoUrl

## EXAMPLES

### EXAMPLE 1

```powershell
Get-BirdWeatherGraphQLStation -StationId '21934'
```

Returns the result of the station query of the BirdWeather GraphQL API

### EXAMPLE 2

```powershell
Get-BirdWeatherGraphQLStation -StationId '21934' -Property 'audioUrl', 'continent'
```

Only returns the defined properties

## PARAMETERS

### -Property

The properties (GraphQL fields) of the Station to return
Nested properties are defined with a dot, such as species.commonName
Default values:
audioUrl, continent, coords.lat, coords.lon, country, earliestDetectionAt, eclipse,
edition, hasProbabilities, id, latestDetectionAt, location, locationPrivacy,
locationPrivacyRadius, minConfidence, minProbability, minScore, name, notes, openWeather,
portableDetections, source, state, timezone, type, videoUrl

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

### -StationId

Station ID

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

GraphQL : Query.station
Returns : Station


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStation.html)
