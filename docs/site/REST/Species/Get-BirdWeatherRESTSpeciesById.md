---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
grand_parent: REST
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/REST/Species/Get-BirdWeatherRESTSpeciesById.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: REST Species
PlatyPS schema version: 2024-05-01
title: Get-BirdWeatherRESTSpeciesById
---

# Get-BirdWeatherRESTSpeciesById

## SYNOPSIS

Lookup Species Info

## SYNTAX

### __AllParameterSets

```
Get-BirdWeatherRESTSpeciesById [-Id] <long> [-Raw] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Get-BWRSpeciesById

## DESCRIPTION

The Get-BirdWeatherRESTSpeciesById cmdlet invokes the GET method of the /species/{id} endpoint (Lookup Species Info)

## EXAMPLES

### EXAMPLE 1

```powershell
Get-BirdWeatherRESTSpeciesById -Id 12297900660
```

Returns the result of the /species/{id} endpoint

## PARAMETERS

### -Id

Species ID.

Valid range: 1 - 9223372036854775807

```yaml
Type: System.Int64
DefaultValue: 0
SupportsWildcards: false
Aliases: []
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

### -Raw

Returns the full API response (including the success flag) instead of only the results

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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.Int64

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /species/{id}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/REST/Species/Get-BirdWeatherRESTSpeciesById.html)
