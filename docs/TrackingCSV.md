---
title: Tracking CSV
parent: Home
nav_order: 2
---

# Tracking CSV

When updating the documentation for this project, the tracking CSV plays a huge part in organizing of the markdown documents. Any new functions or endpoints should be added to the tracking CSV when publishing an updated module or documentation version.

{: .warning }
I recommend downloading the CSV from the link provided rather then viewing the table below.

[Tracking CSV](https://github.com/Celerium/Celerium.BirdWeather/blob/main/docs/endpoints.csv)

---

## CSV markdown table

|Category|EndpointUri|Method|Function|Example|Complete|Notes|
|--------|-----------|------|--------|-------|--------|-----|
|Internal||GET|ConvertTo-BirdWeatherGraphQLQuery|N/A|Yes||
|Internal||GET|ConvertTo-BirdWeatherGraphQLSelection|N/A|Yes||
|Internal||GET|Get-BirdWeatherGraphQLVariable|N/A|Yes||
|Internal||GET|Invoke-BirdWeatherGraphQLRequest|N/A|Yes||
|Internal||GET|ConvertTo-BirdWeatherRESTQueryString|N/A|Yes||
|Internal||GET|Get-BirdWeatherRESTUriParameter|N/A|Yes||
|Internal||GET|Invoke-BirdWeatherRESTRequest|N/A|Yes||
|Internal||GET|Invoke-BirdWeatherRequest|N/A|Yes||
|Internal||PUT|Add-BirdWeatherAPIKey|N/A|Yes||
|Internal||GET|Get-BirdWeatherAPIKey|N/A|Yes||
|Internal||DELETE|Remove-BirdWeatherAPIKey|N/A|Yes||
|Internal||GET|Test-BirdWeatherAPIKey|N/A|Yes||
|Internal||PUT|Add-BirdWeatherBaseURI|N/A|Yes||
|Internal||GET|ConvertTo-BirdWeatherBaseUri|N/A|Yes||
|Internal||GET|Get-BirdWeatherBaseURI|N/A|Yes||
|Internal||DELETE|Remove-BirdWeatherBaseURI|N/A|Yes||
|Internal||PUT|Export-BirdWeatherModuleSettings|N/A|Yes||
|Internal||GET|Get-BirdWeatherModuleSettings|N/A|Yes||
|Internal||GET|Import-BirdWeatherModuleSettings|N/A|Yes||
|Internal||DELETE|Remove-BirdWeatherModuleSettings|N/A|Yes||
|REST/Detections|/detections/{id}|GET|Get-BirdWeatherRESTDetectionsById||Yes||
|REST/Species|/species/lookup|POST|New-BirdWeatherRESTSpeciesLookup||Yes|Lookup only|
|REST/Species|/species/{id}|GET|Get-BirdWeatherRESTSpeciesById||Yes||
|REST/Stations|/stations/{token}/config|POST|New-BirdWeatherRESTStationConfig||Yes|Write|
|REST/Detections|/stations/{token}/detections/{id}|GET|Get-BirdWeatherRESTStationDetections|Invoke-DetectionExportExample|Yes|Parameter set ById|
|REST/Detections|/stations/{token}/detections|GET|Get-BirdWeatherRESTStationDetections|Invoke-DetectionExportExample|Yes||
|REST/Detections|/stations/{token}/detections|POST|New-BirdWeatherRESTStationDetections||Yes|Write|
|REST/Soundscapes|/stations/{token}/soundscapes/{id}|GET|Get-BirdWeatherRESTStationSoundscapes||Yes|Parameter set ById|
|REST/Soundscapes|/stations/{token}/soundscapes|GET|Get-BirdWeatherRESTStationSoundscapes||Yes||
|REST/Soundscapes|/stations/{token}/soundscapes|POST|New-BirdWeatherRESTStationSoundscapes||Yes|Write; Uploads a file|
|REST/Stations|/stations/{token}/species|GET|Get-BirdWeatherRESTStationSpecies|Invoke-RESTStationOverviewExample|Yes||
|REST/Stations|/stations/{token}/stats|GET|Get-BirdWeatherRESTStationStats|Invoke-RESTStationOverviewExample|Yes||
|GraphQL/Custom|Query (any)|GET|Get-BirdWeatherGraphQLQuery||Yes|Custom|
|GraphQL/Species|Query.allSpecies|GET|Get-BirdWeatherGraphQLAllSpecies||Yes|Connection|
|GraphQL/Sightings|Query.birdnetSightings|GET|Get-BirdWeatherGraphQLBirdnetSightings||Yes|Connection|
|GraphQL/Counts|Query.counts|GET|Get-BirdWeatherGraphQLCounts|Invoke-TopSpeciesExample|Yes||
|GraphQL/Detections|Query.dailyDetectionCounts|GET|Get-BirdWeatherGraphQLDailyDetectionCounts||Yes||
|GraphQL/Detections|Query.detections|GET|Get-BirdWeatherGraphQLDetections||Yes|Connection|
|GraphQL/Sightings|Query.ebirdSightings|GET|Get-BirdWeatherGraphQLEbirdSightings||Yes||
|GraphQL/Species|Query.searchSpecies|GET|Get-BirdWeatherGraphQLSearchSpecies||Yes|Connection|
|GraphQL/Species|Query.species|GET|Get-BirdWeatherGraphQLSpecies||Yes|Parameter sets ById, ByScientificName|
|GraphQL/Species|Query.species.detectedStations|GET|Get-BirdWeatherGraphQLSpeciesDetectedStations||Yes||
|GraphQL/Species|Query.species.detectionCounts|GET|Get-BirdWeatherGraphQLSpeciesDetectionCounts||Yes||
|GraphQL/Species|Query.species.latestDetections|GET|Get-BirdWeatherGraphQLSpeciesLatestDetections||Yes||
|GraphQL/Species|Query.species.probabilities|GET|Get-BirdWeatherGraphQLSpeciesProbabilities||Yes||
|GraphQL/Species|Query.species.stations|GET|Get-BirdWeatherGraphQLSpeciesStations||Yes||
|GraphQL/Species|Query.species.topDetections|GET|Get-BirdWeatherGraphQLSpeciesTopDetections||Yes|Connection|
|GraphQL/Species|Query.species.translations|GET|Get-BirdWeatherGraphQLSpeciesTranslations||Yes||
|GraphQL/Stations|Query.station|GET|Get-BirdWeatherGraphQLStation|Invoke-GraphQLStationOverviewExample|Yes||
|GraphQL/Stations|Query.station.counts|GET|Get-BirdWeatherGraphQLStationCounts||Yes||
|GraphQL/Stations|Query.station.detectionCounts|GET|Get-BirdWeatherGraphQLStationDetectionCounts||Yes||
|GraphQL/Stations|Query.station.detections|GET|Get-BirdWeatherGraphQLStationDetections|Invoke-GraphQLStationOverviewExample|Yes|Connection|
|GraphQL/Stations|Query.station.sensors|GET|Get-BirdWeatherGraphQLStationSensors||Yes||
|GraphQL/Sensors|Query.station.sensors.accelHistory|GET|Get-BirdWeatherGraphQLStationAccelHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.detectionsHistory|GET|Get-BirdWeatherGraphQLStationDetectionsHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.environmentHistory|GET|Get-BirdWeatherGraphQLStationEnvironmentHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.lightHistory|GET|Get-BirdWeatherGraphQLStationLightHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.locationHistory|GET|Get-BirdWeatherGraphQLStationLocationHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.magHistory|GET|Get-BirdWeatherGraphQLStationMagHistory||Yes|Connection|
|GraphQL/Sensors|Query.station.sensors.systemHistory|GET|Get-BirdWeatherGraphQLStationSystemHistory||Yes|Connection|
|GraphQL/Stations|Query.station.timeOfDayDetectionCounts|GET|Get-BirdWeatherGraphQLStationTimeOfDayDetectionCounts||Yes||
|GraphQL/Stations|Query.station.topSpecies|GET|Get-BirdWeatherGraphQLStationTopSpecies|Invoke-GraphQLStationOverviewExample|Yes||
|GraphQL/Stations|Query.stations|GET|Get-BirdWeatherGraphQLStations||Yes|Connection|
|GraphQL/Detections|Query.timeOfDayDetectionCounts|GET|Get-BirdWeatherGraphQLTimeOfDayDetectionCounts||Yes||
|GraphQL/Species|Query.topBirdnetSpecies|GET|Get-BirdWeatherGraphQLTopBirdnetSpecies||Yes||
|GraphQL/Species|Query.topSpecies|GET|Get-BirdWeatherGraphQLTopSpecies|Invoke-TopSpeciesExample|Yes||
|GraphQL/Subscriptions|Subscription.newDetection|GET|||No|Subscription (WebSocket) is not supported|
