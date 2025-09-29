import ballerina/http;

// HTTP clients for external APIs
final http:Client aviationStackClient = check new (aviationStackBaseUrl, 
    config = {timeout: 30}
);

final http:Client openMeteoClient = check new (openMeteoBaseUrl, 
    config = {timeout: 30}
);

final http:Client geocodingClient = check new (openMeteoGeocodingUrl, 
    config = {timeout: 30}
);
