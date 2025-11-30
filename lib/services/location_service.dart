import 'dart:async';
import 'package:geolocator/geolocator.dart';

class LocationModel {
  final double speedKmh;
  final double altitude;
  final double latitude;
  final double longitude;

  LocationModel({
    required this.speedKmh,
    required this.altitude,
    required this.latitude,
    required this.longitude,
  });
}

class LocationService {
  final LocationSettings _locationSettings = const LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 5,
  );

  Stream<LocationModel> getLocationStream() async* {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Geo is off.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Geo is not allowed');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
          'Location permissions are permanently denied. Please enable them in settings.');
    }

    await for (Position position in Geolocator.getPositionStream(
      locationSettings: _locationSettings,
    )) {
      double speedKmh = position.speed * 3.6;

      if (speedKmh < 1.0) speedKmh = 0.0;

      yield LocationModel(
        speedKmh: speedKmh,
        altitude: position.altitude,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    }
  }
}