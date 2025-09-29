import ballerina/http;
import ballerina/log;

// REST API service
service /api on new http:Listener(servicePort) {

    // Get flight options
    resource function get flights(string departure, string arrival, string date) returns FlightResponse|ErrorResponse {
        log:printInfo(string `Flight request: ${departure} to ${arrival} on ${date}`);
        
        FlightResponse|error result = getFlightOptions(departure, arrival, date);

        if result is error {
            // This should rarely happen now since getFlightOptions returns mock data on errors
            log:printError("Unexpected flight data fetch error", result);
            return {
                message: "Failed to fetch flight data: " + result.message(),
                code: "FLIGHT_ERROR"
            };
        }

        log:printInfo(string `Successfully returned ${result.totalFlights} flights`);
        return result;
    }

    // Get weather forecast by city name
    resource function get weather(string city, int days = 5) returns WeatherResponse|ErrorResponse {
        log:printInfo(string `Weather request for city: ${city}, days: ${days}`);
        
        WeatherResponse|error result = getWeatherForecastByCity(city, days);

        if result is error {
            log:printError("Weather data fetch failed", result);
            return {
                message: "Failed to fetch weather data: " + result.message(),
                code: "WEATHER_ERROR"
            };
        }

        return result;
    }

    // Get weather forecast by coordinates (keeping for backward compatibility)
    resource function get weathercoords(decimal latitude, decimal longitude, int days = 5) returns WeatherResponse|ErrorResponse {
        log:printInfo(string `Weather request: lat=${latitude}, lon=${longitude}, days=${days}`);
        
        WeatherResponse|error result = getWeatherForecast(latitude, longitude, days);

        if result is error {
            log:printError("Weather data fetch failed", result);
            return {
                message: "Failed to fetch weather data: " + result.message(),
                code: "WEATHER_ERROR"
            };
        }

        return result;
    }

    // Get combined flight and weather data using city names
    resource function get flightweather(string departure, string arrival, string date, string departureCity, string arrivalCity) returns FlightWeatherResponse|ErrorResponse {
        log:printInfo(string `Combined request: ${departure} to ${arrival} on ${date}, weather for ${departureCity} and ${arrivalCity}`);
        
        FlightWeatherResponse|error result = getFlightWithWeatherByCities(departure, arrival, date, departureCity, arrivalCity);

        if result is error {
            log:printError("Combined data fetch failed", result);
            return {
                message: "Failed to fetch combined data: " + result.message(),
                code: "COMBINED_ERROR"
            };
        }

        return result;
    }

    // Get city coordinates (utility endpoint)
    resource function get coordinates(string city) returns CityCoordinates|ErrorResponse {
        log:printInfo(string `Coordinates request for city: ${city}`);
        
        CityCoordinates|error result = getCityCoordinates(city);

        if result is error {
            log:printError("Failed to get city coordinates", result);
            return {
                message: "Failed to get coordinates: " + result.message(),
                code: "GEOCODING_ERROR"
            };
        }

        return result;
    }

    // Health check endpoint
    resource function get health() returns map<string> {
        return {
            "status": "UP",
            "service": "Flight Weather API"
        };
    }
}
