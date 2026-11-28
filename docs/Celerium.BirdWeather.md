---
document type: module
Help Version: 1.0.0.0
HelpInfoUri: 
Locale: en-US
Module Guid: c12491bc-0cb0-47a5-a4ab-5f7d96455a2e
Module Name: Celerium.BirdWeather
PlatyPS schema version: 2024-05-01
title: Celerium.BirdWeather Module
parent: Home
---

# Celerium.BirdWeather Module

## Description

This module provides a PowerShell wrapper for the BirdWeather REST API (v1) and the BirdWeather GraphQL API. REST (GET) and GraphQL query requests work as normal, write requests (REST POST) change data on your BirdWeather station, support -WhatIf, & ask for confirmation before a request is sent. GraphQL mutations are blocked. Supports Windows PowerShell 5.1 and PowerShell 7+ on Windows, Linux, & macOS

## Celerium.BirdWeather

### [Add-BirdWeatherAPIKey](site/Internal/Add-BirdWeatherAPIKey.md)

Sets your station token & API key used to authenticate API calls

### [Add-BirdWeatherBaseURI](site/Internal/Add-BirdWeatherBaseURI.md)

Sets the base URI for the BirdWeather API connections

### [ConvertTo-BirdWeatherBaseUri](site/Internal/ConvertTo-BirdWeatherBaseUri.md)

Converts a BirdWeather url to the base URI that the module uses

### [ConvertTo-BirdWeatherGraphQLQuery](site/Internal/ConvertTo-BirdWeatherGraphQLQuery.md)

Builds a GraphQL document from a field path

### [ConvertTo-BirdWeatherGraphQLSelection](site/Internal/ConvertTo-BirdWeatherGraphQLSelection.md)

Converts a list of property paths into a GraphQL selection set

### [ConvertTo-BirdWeatherRESTQueryString](site/Internal/ConvertTo-BirdWeatherRESTQueryString.md)

Converts uri filter parameters into a query string

### [Export-BirdWeatherModuleSettings](site/Internal/Export-BirdWeatherModuleSettings.md)

Exports the BirdWeather BaseURI, station token, API key, & JSON configuration information to file

### [Get-BirdWeatherAPIKey](site/Internal/Get-BirdWeatherAPIKey.md)

Gets the BirdWeather station token or API key

### [Get-BirdWeatherBaseURI](site/Internal/Get-BirdWeatherBaseURI.md)

Shows the BirdWeather base URI

### [Get-BirdWeatherGraphQLAllSpecies](site/GraphQL/Species/Get-BirdWeatherGraphQLAllSpecies.md)

Lookup multiple species by IDs

### [Get-BirdWeatherGraphQLBirdnetSightings](site/GraphQL/Sightings/Get-BirdWeatherGraphQLBirdnetSightings.md)

Get the birdnet sightings

### [Get-BirdWeatherGraphQLCounts](site/GraphQL/Counts/Get-BirdWeatherGraphQLCounts.md)

Get the counts

### [Get-BirdWeatherGraphQLDailyDetectionCounts](site/GraphQL/Detections/Get-BirdWeatherGraphQLDailyDetectionCounts.md)

Get the daily detection counts

### [Get-BirdWeatherGraphQLDetections](site/GraphQL/Detections/Get-BirdWeatherGraphQLDetections.md)

List all detections

### [Get-BirdWeatherGraphQLEbirdSightings](site/GraphQL/Sightings/Get-BirdWeatherGraphQLEbirdSightings.md)

Get the ebird sightings

### [Get-BirdWeatherGraphQLQuery](site/GraphQL/Custom/Get-BirdWeatherGraphQLQuery.md)

Sends a custom GraphQL query to the BirdWeather GraphQL API

### [Get-BirdWeatherGraphQLSearchSpecies](site/GraphQL/Species/Get-BirdWeatherGraphQLSearchSpecies.md)

Search for species by common or scientific name

### [Get-BirdWeatherGraphQLSpecies](site/GraphQL/Species/Get-BirdWeatherGraphQLSpecies.md)

Fetch species by ID or exact scientific name

### [Get-BirdWeatherGraphQLSpeciesDetectedStations](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesDetectedStations.md)

Stations with a valid detection of this species, most recently active first. Capped (default/max 5000)

### [Get-BirdWeatherGraphQLSpeciesDetectionCounts](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesDetectionCounts.md)

Get the detection counts of a species

### [Get-BirdWeatherGraphQLSpeciesLatestDetections](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesLatestDetections.md)

Most recent valid detection per station (one per station), newest first

### [Get-BirdWeatherGraphQLSpeciesProbabilities](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesProbabilities.md)

Get the probabilities of a species

### [Get-BirdWeatherGraphQLSpeciesStations](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesStations.md)

List stations with species detection

### [Get-BirdWeatherGraphQLSpeciesTopDetections](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesTopDetections.md)

List top detection for each station the species was detected at

### [Get-BirdWeatherGraphQLSpeciesTranslations](site/GraphQL/Species/Get-BirdWeatherGraphQLSpeciesTranslations.md)

Get the translations of a species

### [Get-BirdWeatherGraphQLStation](site/GraphQL/Stations/Get-BirdWeatherGraphQLStation.md)

Get the station

### [Get-BirdWeatherGraphQLStationAccelHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationAccelHistory.md)

Accelerometer sensor data reading history

### [Get-BirdWeatherGraphQLStationCounts](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationCounts.md)

Get the counts of a station

### [Get-BirdWeatherGraphQLStationDetectionCounts](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationDetectionCounts.md)

Get the detection counts of a station

### [Get-BirdWeatherGraphQLStationDetections](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationDetections.md)

Get the detections of a station

### [Get-BirdWeatherGraphQLStationDetectionsHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationDetectionsHistory.md)

Detection counts history

### [Get-BirdWeatherGraphQLStationEnvironmentHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationEnvironmentHistory.md)

Environmental sensor data reading history

### [Get-BirdWeatherGraphQLStationLightHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationLightHistory.md)

Light sensor data reading history

### [Get-BirdWeatherGraphQLStationLocationHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationLocationHistory.md)

Location sensor data reading history

### [Get-BirdWeatherGraphQLStationMagHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationMagHistory.md)

Magnetometer sensor data reading history

### [Get-BirdWeatherGraphQLStations](site/GraphQL/Stations/Get-BirdWeatherGraphQLStations.md)

List all public stations

### [Get-BirdWeatherGraphQLStationSensors](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationSensors.md)

Get the sensors of a station

### [Get-BirdWeatherGraphQLStationSystemHistory](site/GraphQL/Sensors/Get-BirdWeatherGraphQLStationSystemHistory.md)

System info reading history

### [Get-BirdWeatherGraphQLStationTimeOfDayDetectionCounts](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationTimeOfDayDetectionCounts.md)

Get the time of day detection counts of a station

### [Get-BirdWeatherGraphQLStationTopSpecies](site/GraphQL/Stations/Get-BirdWeatherGraphQLStationTopSpecies.md)

Get the top species of a station

### [Get-BirdWeatherGraphQLTimeOfDayDetectionCounts](site/GraphQL/Detections/Get-BirdWeatherGraphQLTimeOfDayDetectionCounts.md)

Get the time of day detection counts

### [Get-BirdWeatherGraphQLTopBirdnetSpecies](site/GraphQL/Species/Get-BirdWeatherGraphQLTopBirdnetSpecies.md)

Get the top birdnet species

### [Get-BirdWeatherGraphQLTopSpecies](site/GraphQL/Species/Get-BirdWeatherGraphQLTopSpecies.md)

Get the top species

### [Get-BirdWeatherGraphQLVariable](site/Internal/Get-BirdWeatherGraphQLVariable.md)

Gets the GraphQL variables from the parameters of a public function

### [Get-BirdWeatherModuleSettings](site/Internal/Get-BirdWeatherModuleSettings.md)

Gets the saved BirdWeather configuration settings

### [Get-BirdWeatherRESTDetectionsById](site/REST/Detections/Get-BirdWeatherRESTDetectionsById.md)

Detection Info

### [Get-BirdWeatherRESTSpeciesById](site/REST/Species/Get-BirdWeatherRESTSpeciesById.md)

Lookup Species Info

### [Get-BirdWeatherRESTStationDetections](site/REST/Detections/Get-BirdWeatherRESTStationDetections.md)

List Detections / Detection Info

### [Get-BirdWeatherRESTStationSoundscapes](site/REST/Soundscapes/Get-BirdWeatherRESTStationSoundscapes.md)

List Soundscapes / Soundscape Info

### [Get-BirdWeatherRESTStationSpecies](site/REST/Stations/Get-BirdWeatherRESTStationSpecies.md)

Top Species

### [Get-BirdWeatherRESTStationStats](site/REST/Stations/Get-BirdWeatherRESTStationStats.md)

Fetch Stats

### [Get-BirdWeatherRESTUriParameter](site/Internal/Get-BirdWeatherRESTUriParameter.md)

Gets the query string or request body parameters from a public function

### [Import-BirdWeatherModuleSettings](site/Internal/Import-BirdWeatherModuleSettings.md)

Imports the BirdWeather BaseURI, station token, API key, & JSON configuration information to the current session

### [Invoke-BirdWeatherGraphQLRequest](site/Internal/Invoke-BirdWeatherGraphQLRequest.md)

Makes an API request to BirdWeather GraphQL

### [Invoke-BirdWeatherRequest](site/Internal/Invoke-BirdWeatherRequest.md)

Makes an API request to BirdWeather

### [Invoke-BirdWeatherRESTRequest](site/Internal/Invoke-BirdWeatherRESTRequest.md)

Makes an API request to BirdWeather

### [New-BirdWeatherRESTSpeciesLookup](site/REST/Species/New-BirdWeatherRESTSpeciesLookup.md)

Lookup Multiple Species

### [New-BirdWeatherRESTStationConfig](site/REST/Stations/New-BirdWeatherRESTStationConfig.md)

Update Station Config

### [New-BirdWeatherRESTStationDetections](site/REST/Detections/New-BirdWeatherRESTStationDetections.md)

Post Detection

### [New-BirdWeatherRESTStationSoundscapes](site/REST/Soundscapes/New-BirdWeatherRESTStationSoundscapes.md)

Upload Soundscape

### [Remove-BirdWeatherAPIKey](site/Internal/Remove-BirdWeatherAPIKey.md)

Removes the station token & API key from the global variables

### [Remove-BirdWeatherBaseURI](site/Internal/Remove-BirdWeatherBaseURI.md)

Removes the BirdWeather base URI global variable

### [Remove-BirdWeatherModuleSettings](site/Internal/Remove-BirdWeatherModuleSettings.md)

Removes the stored BirdWeather configuration folder

### [Test-BirdWeatherAPIKey](site/Internal/Test-BirdWeatherAPIKey.md)

Test the BirdWeather connection & credentials
