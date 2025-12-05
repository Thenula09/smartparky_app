import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class LocationService {
  // Add your Google API Key here
  static const String _googleApiKey = 'AIzaSyCFt6FEZBj_M7_RbDvEraRmqIM7tA7-J0U';
  static const String _geocodingBaseUrl = 'https://maps.googleapis.com/maps/api/geocode/json';
  static const String _placesBaseUrl = 'https://maps.googleapis.com/maps/api/place/nearbysearch/json';

  // Check location permission
  Future<bool> checkLocationPermission() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('Location services are disabled');
        return false;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        print('Requesting location permission...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('Location permission denied');
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('Location permission permanently denied');
        return false;
      }

      print('Location permission granted');
      return true;
    } catch (e) {
      print('Error checking location permission: $e');
      return false;
    }
  }

  // Get current location
  Future<Position?> getCurrentLocation() async {
    try {
      bool hasPermission = await checkLocationPermission();
      if (!hasPermission) {
        print('No location permission');
        return null;
      }

      print('Getting current location...');
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      );

      print('Location obtained: ${position.latitude}, ${position.longitude}');
      return position;
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }

  // Get address from coordinates using Google Geocoding API
  Future<String> getAddressFromLatLng(double lat, double lng) async {
    try {
      print('Calling Google Geocoding API for: $lat, $lng');
      
      final response = await http.get(
        Uri.parse('$_geocodingBaseUrl?latlng=$lat,$lng&key=$_googleApiKey'),
      );

      print('Geocoding API response status: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Geocoding API response: ${data['status']}');
        
        if (data['status'] == 'OK' && data['results'].isNotEmpty) {
          // Get the formatted address
          final address = data['results'][0]['formatted_address'];
          print('Address found: $address');
          return address;
        } else {
          print('Geocoding API error: ${data['status']}');
          print('Error message: ${data['error_message']}');
          return _getFallbackAddress(lat, lng);
        }
      } else {
        print('HTTP error: ${response.statusCode}');
        print('Response body: ${response.body}');
        return _getFallbackAddress(lat, lng);
      }
    } catch (e) {
      print('Error in getAddressFromLatLng: $e');
      return _getFallbackAddress(lat, lng);
    }
  }

  // Get simplified place name
  Future<String> getPlaceNameFromLatLng(double lat, double lng) async {
    try {
      final fullAddress = await getAddressFromLatLng(lat, lng);
      
      // Extract a shorter, more readable place name
      final parts = fullAddress.split(',');
      if (parts.length >= 2) {
        // Return the first two parts (e.g., "123 Main Street, Colombo")
        return '${parts[0]}, ${parts[1]}';
      } else {
        return fullAddress;
      }
    } catch (e) {
      print('Error getting place name: $e');
      return "Current Location";
    }
  }

  // Get nearby places (optional - for parking spots)
  Future<List<Map<String, dynamic>>> getNearbyPlaces(double lat, double lng) async {
    try {
      final response = await http.get(
        Uri.parse('$_placesBaseUrl?location=$lat,$lng&radius=1000&type=parking&key=$_googleApiKey'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['status'] == 'OK') {
          List<Map<String, dynamic>> places = [];
          for (var place in data['results']) {
            places.add({
              'name': place['name'],
              'address': place['vicinity'],
              'latitude': place['geometry']['location']['lat'],
              'longitude': place['geometry']['location']['lng'],
              'rating': place['rating']?.toDouble(),
            });
          }
          return places;
        }
      }
      
      return [];
    } catch (e) {
      print('Error getting nearby places: $e');
      return [];
    }
  }

  // Fallback address if API fails
  String _getFallbackAddress(double lat, double lng) {
    return "Current Location (${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)})";
  }

  // Validate Google API Key
  Future<bool> validateApiKey() async {
    try {
      // Test the API key with a simple geocoding request
      final response = await http.get(
        Uri.parse('$_geocodingBaseUrl?latlng=6.9271,79.8612&key=$_googleApiKey'), // Colombo coordinates
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['status'] == 'OK';
      }
      return false;
    } catch (e) {
      print('Error validating API key: $e');
      return false;
    }
  }
}