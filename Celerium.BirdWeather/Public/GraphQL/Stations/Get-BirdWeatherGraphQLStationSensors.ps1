function Get-BirdWeatherGraphQLStationSensors {
<#
    .SYNOPSIS
        Get the sensors of a station

    .DESCRIPTION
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

    .PARAMETER StationId
        Station ID

    .PARAMETER SensorType
        The SensorType value of the station.sensors query

    .PARAMETER FieldName
        The FieldName value of the station.sensors query

    .PARAMETER Property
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

    .PARAMETER Raw
        Returns the full API response (data & errors) instead of only the requested data

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSensors -StationId '21934'

        Returns the result of the station.sensors query of the BirdWeather GraphQL API

    .EXAMPLE
        Get-BirdWeatherGraphQLStationSensors -StationId '21934' -Property 'accel.timestamp', 'accel.x'

        Only returns the defined properties

    .NOTES
        GraphQL : Query.station.sensors
        Returns : Sensors

    .LINK
        https://celerium.github.io/Celerium.BirdWeather/site/GraphQL/Stations/Get-BirdWeatherGraphQLStationSensors.html
#>

    [CmdletBinding()]
    [Alias('Get-BWGStationSensors')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$StationId,

        [Parameter(Mandatory = $false)]
        [string]$SensorType,

        [Parameter(Mandatory = $false)]
        [string]$FieldName,

        [Parameter(Mandatory = $false)]
        [string[]]$Property,

        [Parameter(Mandatory = $false)]
        [switch]$Raw
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = ($FunctionName + '_Parameters') -replace '-','_'

        $Path = @('station', 'sensors')

        $DefaultProperty = @(
            'accel.timestamp',
            'accel.x',
            'accel.y',
            'accel.z',
            'environment.aqi',
            'environment.barometricPressure',
            'environment.eco2',
            'environment.humidity',
            'environment.soundPressureLevel',
            'environment.temperature',
            'environment.timestamp',
            'environment.voc',
            'light.clear',
            'light.f1',
            'light.f2',
            'light.f3',
            'light.f4',
            'light.f5',
            'light.f6',
            'light.f7',
            'light.f8',
            'light.nir',
            'light.timestamp',
            'location.altitude',
            'location.lat',
            'location.lon',
            'location.satellites',
            'location.timestamp',
            'mag.timestamp',
            'mag.x',
            'mag.y',
            'mag.z',
            'system.batteryVoltage',
            'system.firmware',
            'system.powerSource',
            'system.sdAvailable',
            'system.sdCapacity',
            'system.timestamp',
            'system.uploadingCompleted',
            'system.uploadingTotal',
            'system.usbVoltage',
            'system.wifiRssi'
        )

        $VariableMap = @(
            @{ Parameter = 'StationId'; Name = 'id'; Variable = 'id'; Type = 'ID!'; Level = 0 },
            @{ Parameter = 'SensorType'; Name = 'sensorType'; Variable = 'sensorType'; Type = 'String'; Level = 1 },
            @{ Parameter = 'FieldName'; Name = 'fieldName'; Variable = 'fieldName'; Type = 'String'; Level = 1 }
        )

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $Variables = @(Get-BirdWeatherGraphQLVariable -BoundParameter $PSBoundParameters -Map $VariableMap)
        $Selection = ConvertTo-BirdWeatherGraphQLSelection -Property $Property -Default $DefaultProperty

        $InvokeParams = @{
            Path            = $Path
            Variable        = $Variables
            Selection       = $Selection
            OperationType   = 'Query'
            OperationName   = 'StationSensors'
            Raw             = $Raw
        }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

        return Invoke-BirdWeatherRequest -Api GraphQL @InvokeParams

    }

    end {}

}
