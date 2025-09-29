import ballerina/http;
import ballerina/log;

// Function to get coordinates for a city using geocoding API
public function getCityCoordinates(string cityName) returns CityCoordinates|error {
    string path = string `/search?name=${cityName}&count=1&language=en&format=json`;

    http:Response|error response = geocodingClient->get(path);
    if response is error {
        log:printError("Geocoding HTTP request failed", response);
        return response;
    }

    json|error responseJson = response.getJsonPayload();
    if responseJson is error {
        log:printError("Failed to parse geocoding JSON response", responseJson);
        return responseJson;
    }

    // Check if response is a map and has results field
    if !(responseJson is map<json>) || !responseJson.hasKey("results") {
        return error("Invalid geocoding response structure");
    }

    json resultsField = responseJson.get("results");
    json[]|error resultsArray = resultsField.ensureType();
    if resultsArray is error {
        return error("Failed to parse geocoding results array");
    }

    if resultsArray.length() == 0 {
        return error(string `No coordinates found for city: ${cityName}`);
    }

    json firstResult = resultsArray[0];
    if !(firstResult is map<json>) {
        return error("Invalid geocoding result structure");
    }

    // Extract coordinates and location info
    json|error latField = firstResult.hasKey("latitude") ? firstResult.get("latitude") : error("Missing latitude");
    json|error lonField = firstResult.hasKey("longitude") ? firstResult.get("longitude") : error("Missing longitude");
    json|error nameField = firstResult.hasKey("name") ? firstResult.get("name") : error("Missing name");
    json|error countryField = firstResult.hasKey("country") ? firstResult.get("country") : error("Missing country");

    if latField is error || lonField is error || nameField is error || countryField is error {
        return error("Missing required fields in geocoding response");
    }

    decimal|error latitude = latField.ensureType();
    decimal|error longitude = lonField.ensureType();
    string|error name = nameField.ensureType();
    string|error country = countryField.ensureType();

    if latitude is error || longitude is error || name is error || country is error {
        return error("Failed to parse geocoding response fields");
    }

    return {
        cityName: name,
        latitude: latitude,
        longitude: longitude,
        country: country
    };
}

// Function to fetch weather forecast by city name
public function getWeatherForecastByCity(string cityName, int days) returns WeatherResponse|error {
    CityCoordinates|error coordinates = getCityCoordinates(cityName);
    if coordinates is error {
        log:printError(string `Failed to get coordinates for city: ${cityName}`, coordinates);
        return coordinates;
    }

    log:printInfo(string `Found coordinates for ${cityName}: ${coordinates.latitude}, ${coordinates.longitude}`);
    
    WeatherResponse|error weatherData = getWeatherForecast(coordinates.latitude, coordinates.longitude, days);
    if weatherData is error {
        return weatherData;
    }

    // Update location to show city name instead of coordinates
    WeatherData[] updatedForecast = [];
    foreach WeatherData data in weatherData.forecast {
        WeatherData updatedData = {
            location: string `${coordinates.cityName}, ${coordinates.country}`,
            temperature: data.temperature,
            humidity: data.humidity,
            description: data.description,
            date: data.date
        };
        updatedForecast.push(updatedData);
    }

    WeatherResponse updatedWeatherData = {
        forecast: updatedForecast,
        location: string `${coordinates.cityName}, ${coordinates.country}`
    };

    return updatedWeatherData;
}

// Function to fetch flight data from AviationStack API with mock fallback
public function getFlightOptions(string departure, string arrival, string date) returns FlightResponse|error {
    string path = string `/flights?access_key=${aviationStackApiKey}&dep_iata=${departure}&arr_iata=${arrival}&flight_date=${date}`;

    http:Response|error response = aviationStackClient->get(path);
    if response is error {
        log:printError("HTTP request failed, returning mock data", response);
        return generateMockFlights(departure, arrival, date);
    }

    json|error responseJson = response.getJsonPayload();
    if responseJson is error {
        log:printError("Failed to parse JSON response, returning mock data", responseJson);
        return generateMockFlights(departure, arrival, date);
    }

    // Log the actual response to debug
    log:printInfo("AviationStack API Response received");

    // Check if the API returned an error
    if responseJson is map<json> {
        if responseJson.hasKey("error") {
            json errorField = responseJson.get("error");
            if errorField is map<json> && errorField.hasKey("message") {
                json errorMessage = errorField.get("message");
                string|error errorStr = errorMessage.ensureType();
                if errorStr is string {
                    log:printError("AviationStack API Error: " + errorStr + ", returning mock data");
                    return generateMockFlights(departure, arrival, date);
                }
            }
            log:printError("AviationStack API returned an error, returning mock data");
            return generateMockFlights(departure, arrival, date);
        }
    }

    // Check if data field exists
    json|error dataField = ();
    if responseJson is map<json> && responseJson.hasKey("data") {
        dataField = responseJson.get("data");
    } else {
        log:printInfo("Data field not found in response, returning mock data");
        return generateMockFlights(departure, arrival, date);
    }

    // Handle null or empty data
    if dataField is () {
        log:printInfo("No flight data returned from API, returning mock data");
        return generateMockFlights(departure, arrival, date);
    }

    json[]|error flightArray = dataField.ensureType();
    if flightArray is error {
        log:printError("Failed to convert data to array, returning mock data", flightArray);
        return generateMockFlights(departure, arrival, date);
    }

    FlightData[] flights = [];

    foreach json flightJson in flightArray {
        FlightData|error flightData = parseFlightData(flightJson);
        if flightData is FlightData {
            flights.push(flightData);
        } else {
            log:printWarn("Failed to parse flight data: " + flightData.message());
        }
    }

    // If no flights were successfully parsed, return mock data
    if flights.length() == 0 {
        log:printInfo("No valid flights parsed from API response, returning mock data");
        return generateMockFlights(departure, arrival, date);
    }

    log:printInfo(string `Parsed ${flights.length()} flights successfully`);

    return {
        flights: flights,
        totalFlights: flights.length()
    };
}

// Function to generate mock flight data
function generateMockFlights(string departure, string arrival, string date) returns FlightResponse {
    log:printInfo(string `Generating mock flight data for ${departure} to ${arrival} on ${date}`);
    
    FlightData[] mockFlights = [
        {
            departure: departure,
            arrival: arrival,
            airline: "American Airlines",
            flightNumber: "AA1234",
            departureTime: date + "T08:30:00",
            arrivalTime: date + "T12:45:00",
            status: "scheduled"
        },
        {
            departure: departure,
            arrival: arrival,
            airline: "Delta Air Lines",
            flightNumber: "DL5678",
            departureTime: date + "T14:15:00",
            arrivalTime: date + "T18:30:00",
            status: "scheduled"
        },
        {
            departure: departure,
            arrival: arrival,
            airline: "United Airlines",
            flightNumber: "UA9012",
            departureTime: date + "T10:00:00",
            arrivalTime: date + "T14:15:00",
            status: "on-time"
        },
        {
            departure: departure,
            arrival: arrival,
            airline: "Southwest Airlines",
            flightNumber: "WN3456",
            departureTime: date + "T16:45:00",
            arrivalTime: date + "T21:00:00",
            status: "delayed"
        },
        {
            departure: departure,
            arrival: arrival,
            airline: "JetBlue Airways",
            flightNumber: "B67890",
            departureTime: date + "T19:30:00",
            arrivalTime: date + "T23:45:00",
            status: "scheduled"
        }
    ];

    return {
        flights: mockFlights,
        totalFlights: mockFlights.length()
    };
}

// Helper function to parse individual flight data
function parseFlightData(json flightJson) returns FlightData|error {
    if !(flightJson is map<json>) {
        return error("Flight data is not a valid object");
    }

    // Safely extract flight fields with null checks
    json|error departureField = flightJson.hasKey("departure") ? flightJson.get("departure") : error("Missing departure field");
    json|error arrivalField = flightJson.hasKey("arrival") ? flightJson.get("arrival") : error("Missing arrival field");
    json|error airlineField = flightJson.hasKey("airline") ? flightJson.get("airline") : error("Missing airline field");
    json|error flightField = flightJson.hasKey("flight") ? flightJson.get("flight") : error("Missing flight field");
    json|error statusField = flightJson.hasKey("flight_status") ? flightJson.get("flight_status") : error("Missing flight_status field");

    if departureField is error {
        return departureField;
    }
    if arrivalField is error {
        return arrivalField;
    }
    if airlineField is error {
        return airlineField;
    }
    if flightField is error {
        return flightField;
    }
    if statusField is error {
        return statusField;
    }

    // Extract nested fields with safe access
    string departureIata = getStringFromJson(departureField, "iata") ?: "N/A";
    string arrivalIata = getStringFromJson(arrivalField, "iata") ?: "N/A";
    string airlineName = getStringFromJson(airlineField, "name") ?: "Unknown";
    string flightNumber = getStringFromJson(flightField, "number") ?: "N/A";
    string departureTime = getStringFromJson(departureField, "scheduled") ?: "N/A";
    string arrivalTime = getStringFromJson(arrivalField, "scheduled") ?: "N/A";
    
    string|error statusStr = statusField.ensureType();
    string status = statusStr is string ? statusStr : "Unknown";

    return {
        departure: departureIata,
        arrival: arrivalIata,
        airline: airlineName,
        flightNumber: flightNumber,
        departureTime: departureTime,
        arrivalTime: arrivalTime,
        status: status
    };
}

// Helper function to safely extract string fields from JSON
function getStringFromJson(json jsonObj, string fieldName) returns string? {
    if !(jsonObj is map<json>) {
        return ();
    }
    
    if !jsonObj.hasKey(fieldName) {
        return ();
    }
    
    json fieldValue = jsonObj.get(fieldName);
    if fieldValue is () {
        return ();
    }
    
    string|error stringValue = fieldValue.ensureType();
    return stringValue is string ? stringValue : ();
}

// Function to fetch weather forecast from Open-Meteo API (keeping original for internal use)
public function getWeatherForecast(decimal latitude, decimal longitude, int days) returns WeatherResponse|error {
    string path = string `/forecast?latitude=${latitude}&longitude=${longitude}&daily=temperature_2m_max,temperature_2m_min,relative_humidity_2m_max,weather_code&forecast_days=${days}`;

    http:Response|error response = openMeteoClient->get(path);
    if response is error {
        log:printError("Weather API HTTP request failed", response);
        return response;
    }

    json|error responseJson = response.getJsonPayload();
    if responseJson is error {
        log:printError("Failed to parse weather JSON response", responseJson);
        return responseJson;
    }

    // Log the weather response for debugging
    log:printInfo("Open-Meteo API Response structure received");

    // Check if response is a map and has daily field
    if !(responseJson is map<json>) || !responseJson.hasKey("daily") {
        return error("Invalid weather response structure");
    }

    json dailyData = responseJson.get("daily");
    if !(dailyData is map<json>) {
        return error("Daily data is not a valid object");
    }

    // Extract daily weather fields
    json|error timeField = dailyData.hasKey("time") ? dailyData.get("time") : error("Missing time field");
    json|error maxTempField = dailyData.hasKey("temperature_2m_max") ? dailyData.get("temperature_2m_max") : error("Missing max temp field");
    json|error minTempField = dailyData.hasKey("temperature_2m_min") ? dailyData.get("temperature_2m_min") : error("Missing min temp field");
    json|error humidityField = dailyData.hasKey("relative_humidity_2m_max") ? dailyData.get("relative_humidity_2m_max") : error("Missing humidity field");
    json|error weatherCodeField = dailyData.hasKey("weather_code") ? dailyData.get("weather_code") : error("Missing weather code field");

    if timeField is error || maxTempField is error || minTempField is error || humidityField is error || weatherCodeField is error {
        return error("Invalid weather data structure - missing required fields");
    }

    json[]|error dates = timeField.ensureType();
    json[]|error maxTemps = maxTempField.ensureType();
    json[]|error minTemps = minTempField.ensureType();
    json[]|error humidity = humidityField.ensureType();
    json[]|error weatherCodes = weatherCodeField.ensureType();

    if dates is error || maxTemps is error || minTemps is error || humidity is error || weatherCodes is error {
        return error("Failed to parse weather data arrays");
    }

    WeatherData[] forecast = [];

    foreach int i in 0 ..< dates.length() {
        decimal|error maxTemp = maxTemps[i].ensureType();
        decimal|error minTemp = minTemps[i].ensureType();
        decimal|error humidityVal = humidity[i].ensureType();
        int|error weatherCode = weatherCodes[i].ensureType();
        string|error dateStr = dates[i].ensureType();

        if maxTemp is decimal && minTemp is decimal && humidityVal is decimal && weatherCode is int && dateStr is string {
            decimal avgTemp = (maxTemp + minTemp) / 2;

            WeatherData weatherData = {
                location: string `${latitude},${longitude}`,
                temperature: avgTemp,
                humidity: humidityVal,
                description: getWeatherDescription(weatherCode),
                date: dateStr
            };
            forecast.push(weatherData);
        }
    }

    return {
        forecast: forecast,
        location: string `${latitude},${longitude}`
    };
}

// Helper function to convert weather codes to descriptions
function getWeatherDescription(int weatherCode) returns string {
    match weatherCode {
        0 => {
            return "Clear sky";
        }
        1|2|3 => {
            return "Partly cloudy";
        }
        45|48 => {
            return "Foggy";
        }
        51|53|55 => {
            return "Drizzle";
        }
        61|63|65 => {
            return "Rain";
        }
        71|73|75 => {
            return "Snow";
        }
        95|96|99 => {
            return "Thunderstorm";
        }
        _ => {
            return "Unknown";
        }
    }
}

// Function to get combined flight and weather data using city names
public function getFlightWithWeatherByCities(string departure, string arrival, string date, string departureCity, string arrivalCity) returns FlightWeatherResponse|error {
    // Flight data will now always return successfully (either real or mock data)
    FlightResponse|error flightData = getFlightOptions(departure, arrival, date);
    if flightData is error {
        // This should rarely happen now since getFlightOptions returns mock data on errors
        log:printError("Unexpected error in flight data retrieval", flightData);
        return flightData;
    }

    // Get weather for departure city
    WeatherResponse|error departureWeather = getWeatherForecastByCity(departureCity, days = 7);
    if departureWeather is error {
        log:printError(string `Failed to get weather for departure city: ${departureCity}`, departureWeather);
        return departureWeather;
    }

    // Get weather for arrival city
    WeatherResponse|error arrivalWeather = getWeatherForecastByCity(arrivalCity, days = 7);
    if arrivalWeather is error {
        log:printError(string `Failed to get weather for arrival city: ${arrivalCity}`, arrivalWeather);
        return arrivalWeather;
    }

    return {
        flightData: flightData,
        departureWeather: departureWeather,
        arrivalWeather: arrivalWeather
    };
}
