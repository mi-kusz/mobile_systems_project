import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/motion_type.dart';

class MotionService {

  late Stream<UserAccelerometerEvent> _sensorStream;

  final List<double> _magnitudeBuffer = [];
  final int _bufferSize = 20;

  MotionType _currentMotion = MotionType.standing;
  int _consecutiveCount = 0;
  final int _stabilityThreshold = 2;

  MotionService() {
    _sensorStream = userAccelerometerEvents;
  }

  Stream<MotionType> motionStream() async* {
    await for (var event in _sensorStream) {
      double magnitude = sqrt(pow(event.x, 2) + pow(event.y, 2) + pow(event.z, 2));
      _magnitudeBuffer.add(magnitude);

      if (_magnitudeBuffer.length >= _bufferSize) {
        double avgMagnitude = _magnitudeBuffer.reduce((a, b) => a + b) / _bufferSize;
        _magnitudeBuffer.clear();

        MotionType detected = _detectFromMagnitude(avgMagnitude);

        if (detected != _currentMotion) {
          if (_consecutiveCount >= _stabilityThreshold) {
            _currentMotion = detected;
            _consecutiveCount = 0;
            yield _currentMotion;
          } else {
            _consecutiveCount++;
          }
        } else {
          _consecutiveCount = 0;
        }
      }
    }
  }

  MotionType _detectFromMagnitude(double magnitude) {
    if (magnitude < 1.2) {
      return MotionType.standing;
    } else if (magnitude < 4) {
      return MotionType.walking;
    } else {
      return MotionType.running;
    }
  }

}