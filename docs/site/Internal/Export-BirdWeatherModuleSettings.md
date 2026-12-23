---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/Internal/Export-BirdWeatherModuleSettings.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: Internal
PlatyPS schema version: 2024-05-01
title: Export-BirdWeatherModuleSettings
---

# Export-BirdWeatherModuleSettings

## SYNOPSIS

Exports the BirdWeather BaseURI, station token, API key, & JSON configuration information to file

## SYNTAX

### Set (Default)

```
Export-BirdWeatherModuleSettings [[-BirdWeatherConfigPath] <string>]
 [[-BirdWeatherConfigFile] <string>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Export-BWModuleSettings

## DESCRIPTION

The Export-BirdWeatherModuleSettings cmdlet exports the BirdWeather BaseURI, API, & JSON configuration information to file

Making use of PowerShell's System.Security.SecureString type, exporting module settings encrypts your station token & API key in a format
that can only be unencrypted with the your Windows account as this encryption is tied to your user principal
This means that you cannot copy your configuration file to another computer or user account and expect it to work

On Linux & macOS the SecureString is NOT encrypted, it is recommended to use the BIRDWEATHER_BASE_URI,
BIRDWEATHER_STATION_TOKEN, & BIRDWEATHER_API_KEY environment variables or a secret store instead

## EXAMPLES

### EXAMPLE 1

```powershell
Export-BirdWeatherModuleSettings
```

Validates that the BaseURI and JSON depth are set then exports their values
to the current user's BirdWeather configuration file located at:
    $env:USERPROFILE\Celerium.BirdWeather\config.psd1

### EXAMPLE 2

```powershell
Export-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -BirdWeatherConfigFile MyConfig.psd1
```

Validates that the BaseURI and JSON depth are set then exports their values
to the current user's BirdWeather configuration file located at:
    C:\Celerium.BirdWeather\MyConfig.psd1

## PARAMETERS

### -BirdWeatherConfigFile

Define the name of the BirdWeather configuration file

By default the configuration file is named:
    config.psd1

```yaml
Type: System.String
DefaultValue: config.psd1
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

### -BirdWeatherConfigPath

Define the location to store the BirdWeather configuration file

By default the configuration file is stored in the following location:
    $env:USERPROFILE\Celerium.BirdWeather

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $Home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.BirdWeather"}else{".Celerium.BirdWeather"}) )
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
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

- [](https://celerium.github.io/Celerium.BirdWeather/site/Internal/Export-BirdWeatherModuleSettings.html)
