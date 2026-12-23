---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherAPIKey.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: Internal
PlatyPS schema version: 2024-05-01
title: Remove-BirdWeatherAPIKey
---

# Remove-BirdWeatherAPIKey

## SYNOPSIS

Removes the station token & API key from the global variables

## SYNTAX

### Destroy (Default)

```
Remove-BirdWeatherAPIKey [-StationToken] [-ApiKey] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Remove-BWAPIKey

## DESCRIPTION

The Remove-BirdWeatherAPIKey cmdlet removes the station token (REST) & the
API key (GraphQL) from the global variables

Use -StationToken or -ApiKey to only remove one of them

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-BirdWeatherAPIKey
```

Removes the station token & the API key from the global variables

### EXAMPLE 2

```powershell
Remove-BirdWeatherAPIKey -ApiKey
```

Only removes the GraphQL API key

## PARAMETERS

### -ApiKey

Only removes the GraphQL API key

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

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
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

### -StationToken

Only removes the station token (and its type)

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

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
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

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherAPIKey.html)
