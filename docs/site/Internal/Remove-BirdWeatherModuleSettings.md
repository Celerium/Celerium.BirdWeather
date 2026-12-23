---
document type: cmdlet
external help file: Celerium.BirdWeather-Help.xml
HelpUri: https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherModuleSettings.html
Locale: en-US
Module Name: Celerium.BirdWeather
parent: Internal
PlatyPS schema version: 2024-05-01
title: Remove-BirdWeatherModuleSettings
---

# Remove-BirdWeatherModuleSettings

## SYNOPSIS

Removes the stored BirdWeather configuration folder

## SYNTAX

### Destroy (Default)

```
Remove-BirdWeatherModuleSettings [[-BirdWeatherConfigPath] <string>] [-AndVariables] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - Remove-BWModuleSettings

## DESCRIPTION

The Remove-BirdWeatherModuleSettings cmdlet removes the BirdWeather folder and its files
This cmdlet also has the option to remove sensitive BirdWeather variables as well

By default configuration files are stored in the following location and will be removed:
    $env:USERPROFILE\Celerium.BirdWeather

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-BirdWeatherModuleSettings
```

Checks to see if the default configuration folder exists and removes it if it does

The default location of the BirdWeather configuration folder is:
    $env:USERPROFILE\Celerium.BirdWeather

### EXAMPLE 2

```powershell
Remove-BirdWeatherModuleSettings -BirdWeatherConfigPath C:\Celerium.BirdWeather -AndVariables
```

Checks to see if the defined configuration folder exists and removes it if it does
If sensitive BirdWeather variables exist then they are removed as well

The location of the BirdWeather configuration folder in this example is:
    C:\Celerium.BirdWeather

## PARAMETERS

### -AndVariables

Define if sensitive BirdWeather variables should be removed as well

By default the variables are not removed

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

### -BirdWeatherConfigPath

Define the location of the BirdWeather configuration folder

By default the configuration folder is located at:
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

- [](https://celerium.github.io/Celerium.BirdWeather/site/Internal/Remove-BirdWeatherModuleSettings.html)
