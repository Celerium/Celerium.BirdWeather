---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
grand_parent: GraphQL
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStationSensors.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: GraphQL Stations
PlatyPS schema version: 2024-05-01
title: Get-BirdWeatherGraphQLStationSensors
---

# Get-BirdWeatherGraphQLStationSensors

## SYNOPSIS

Get the sensors of a station

## SYNTAX

### __AllParameterSets

```
Get-BirdWeatherGraphQLStationSensors [-StationId] <string> [-SensorType <string>]
 [-FieldName <string>] [-Property <string[]>] [-Raw] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-BWGStationSensors

## DESCRIPTION

The Get-BirdWeatherGraphQLStationSensors cmdlet invokes the station.sensors query of the BirdWeather GraphQL API

By default the following properties are returned, use the Property parameter to select other properties:
accel.timestamp, accel.x, accel.y, accel.z, environment.aqi,
environment.barometricPressure, environment.eco2, environment.humidity,
environment.soundPressureLevel, environment.temperature, environment.timestamp,
environment.voc, light.clear, light.f1, light.f2, light.f3, light.f4, light.f5, light.f6,
light.f7, light.f8, light.nir, light.timestamp, location.altitude, location.lat,
location.lon, location.satellites, location.timestamp, mag.timestamp, mag.x, mag.y, mag.z,
system.batteryVoltage, system.firmware, system.powerSource, system.sdAvailable,
system.sdCapacity, system.timestamp, system.uploadingCompleted, system.uploadingTotal,
system.usbVoltage, system.wifiRssi

## EXAMPLES

### EXAMPLE 1

```powershell
Get-BirdWeatherGraphQLStationSensors -StationId '21934'
```

Returns the result of the station.sensors query of the BirdWeather GraphQL API

### EXAMPLE 2

```powershell
Get-BirdWeatherGraphQLStationSensors -StationId '21934' -Property 'accel.timestamp', 'accel.x'
```

Only returns the defined properties

## PARAMETERS

### -FieldName

The FieldName value of the station.sensors query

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

The properties (GraphQL fields) of the Sensors to return
Nested properties are defined with a dot, such as species.commonName
Default values:
accel.timestamp, accel.x, accel.y, accel.z, environment.aqi,
environment.barometricPressure, environment.eco2, environment.humidity,
environment.soundPressureLevel, environment.temperature, environment.timestamp,
environment.voc, light.clear, light.f1, light.f2, light.f3, light.f4, light.f5, light.f6,
light.f7, light.f8, light.nir, light.timestamp, location.altitude, location.lat,
location.lon, location.satellites, location.timestamp, mag.timestamp, mag.x, mag.y, mag.z,
system.batteryVoltage, system.firmware, system.powerSource, system.sdAvailable,
system.sdCapacity, system.timestamp, system.uploadingCompleted, system.uploadingTotal,
system.usbVoltage, system.wifiRssi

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

### -SensorType

The SensorType value of the station.sensors query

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

GraphQL : Query.station.sensors
Returns : Sensors


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStationSensors.html)
