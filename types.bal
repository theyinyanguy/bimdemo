// Flight related types
public type FlightData record {
    string departure;
    string arrival;
    string airline;
    string flightNumber;
    string departureTime;
    string arrivalTime;
    string status;
};

public type FlightResponse record {
    FlightData[] flights;
    int totalFlights;
};

// Weather related types
public type WeatherData record {
    string location;
    decimal temperature;
    decimal humidity;
    string description;
    string date;
};

public type WeatherResponse record {
    WeatherData[] forecast;
    string location;
};

// Combined response type with weather for both cities
public type FlightWeatherResponse record {
    FlightResponse flightData;
    WeatherResponse departureWeather;
    WeatherResponse arrivalWeather;
};

// Geocoding types
public type CityCoordinates record {
    string cityName;
    decimal latitude;
    decimal longitude;
    string country;
};

// Error response type
public type ErrorResponse record {
    string message;
    string code;
};
