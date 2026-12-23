---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherRESTQueryString.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: Internal
PlatyPS schema version: 2024-05-01
title: ConvertTo-BirdWeatherRESTQueryString
---

# ConvertTo-BirdWeatherRESTQueryString

## SYNOPSIS

Converts uri filter parameters into a query string

## SYNTAX

### __AllParameterSets

```
ConvertTo-BirdWeatherRESTQueryString [[-UriFilter] <hashtable>] [[-MultiValueParameter] <string[]>]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - ConvertTo-BWRQueryString

## DESCRIPTION

The ConvertTo-BirdWeatherRESTQueryString cmdlet converts & formats a hashtable
of parameters into a url encoded query string that is later appended to
the resource uri of an API call

This is an internal helper function that is used by Invoke-BirdWeatherRESTRequest

Conversion rules:
    - $null values are skipped
    - Arrays are sent as comma separated lists
    - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ (ISO 8601)
    - Booleans are sent as lowercase true\false
    - Hashtables & objects are sent as compressed JSON

## EXAMPLES

### EXAMPLE 1

```powershell
ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ limit = 10; classification = 'bat','mammal' }
```

Returns 'classification=bat,mammal&limit=10'

### EXAMPLE 2

```powershell
ConvertTo-BirdWeatherRESTQueryString -UriFilter @{ classification = 'bat','mammal' } -MultiValueParameter 'classification'
```

Returns 'classification=bat&classification=mammal'

## PARAMETERS

### -MultiValueParameter

Defines the names of the UriFilter keys that must be sent as repeated
key\value pairs instead of a comma separated list

```yaml
Type: System.String[]
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -UriFilter

Hashtable of query string parameters

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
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

### System.Collections.Hashtable

{{ Fill in the Description }}

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.BirdWeather/site/Internal/ConvertTo-BirdWeatherRESTQueryString.html)
