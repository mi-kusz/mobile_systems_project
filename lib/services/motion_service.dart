import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import '../models/motion_type.dart';

class MotionService {
  late Stream<AccelerometerEvent> _accelerometerStream;

  // Lista do wygładzania zmian przyspieszenia
  final List<double> _recentDeltas = [];
  double _lastMagnitude = 0.0;

  MotionService() {
    _accelerometerStream = accelerometerEvents;
  }

  /// Strumień emitujący aktualny typ ruchu
  Stream<MotionType> motionStream() async* {
    await for (var event in _accelerometerStream) {
      yield _detectMotion(event.x, event.y, event.z);
    }
  }

  /// Oblicza średnią zmianę przyspieszenia (delta) dla wygładzenia szumów
  double _getSmoothedDelta(double x, double y, double z) {
    double mag = sqrt(x * x + y * y + z * z);
    double delta = (mag - _lastMagnitude).abs();
    _lastMagnitude = mag;

    _recentDeltas.add(delta);
    if (_recentDeltas.length > 5) {
      _recentDeltas.removeAt(0);
    }

    double sum = _recentDeltas.fold(0.0, (a, b) => a + b);
    return sum / _recentDeltas.length;
  }

  /// Detekcja ruchu na podstawie średniej zmiany przyspieszenia
  MotionType _detectMotion(double x, double y, double z) {
    double delta = _getSmoothedDelta(x, y, z);

    if (delta < 0.6) return MotionType.standing;   // brak ruchu
    if (delta < 2.0) return MotionType.walking;    // chodzenie
    return MotionType.running;                      // bieganie / duże ruchy
  }
}
