# Automation & Samples

A place for BirdWeather's user community to learn ways of automating their documentation & reporting

Every example only uses read-only requests (REST GET requests & GraphQL queries). The examples import `Celerium.BirdWeather` version 1.0.0 or newer.

- The REST examples use the station token that is stored with `Add-BirdWeatherAPIKey -StationToken` (or the `BIRDWEATHER_STATION_TOKEN` environment variable) or the `-Token` parameter of the script
- The GraphQL examples work without an API key because the BirdWeather GraphQL API is public. A key that is stored with `Add-BirdWeatherAPIKey -ApiKey` (or the `BIRDWEATHER_API_KEY` environment variable) is used when it is set

|Script                                    |API     |Description                                                                                |
|------------------------------------------|--------|-------------------------------------------------------------------------------------------|
|Invoke-RESTStationOverviewExample.ps1     |REST    |Shows the counts, top species, & latest detections of a station                            |
|Invoke-DetectionExportExample.ps1         |REST    |Returns (and optionally exports to CSV) the detections of a station                        |
|Invoke-GraphQLStationOverviewExample.ps1  |GraphQL |Shows the details, counts, top species, latest detections, & sensors of a station          |
|Invoke-TopSpeciesExample.ps1              |GraphQL |Shows the network counts & the top species, optionally by classification & exported to CSV |

```posh
./examples/Invoke-RESTStationOverviewExample.ps1 -Token 21934
./examples/Invoke-DetectionExportExample.ps1 -Days 7
./examples/Invoke-GraphQLStationOverviewExample.ps1 -StationId 21934
./examples/Invoke-TopSpeciesExample.ps1 -Classification avian -PeriodDays 30 -Top 5
```

BirdWeather API documentation:

- [BirdWeather REST API v1](https://app.birdweather.com/api/v1)
- [BirdWeather OpenAPI spec](https://github.com/Celerium/BirdWeather-OpenAPI/blob/main/BirdWeather.json) (unofficial)
- [BirdWeather GraphQL API documentation](https://app.birdweather.com/api/index.html)
- [BirdWeather](https://www.birdweather.com)
