import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'location_service.dart';
import 'stable_motion_service.dart';
import 'step_service.dart';

class HybridSpeedService {
  final LocationService _locationService;
  final MotionService _motionService;
  final StepService _stepService;

  final _speedController = StreamController<double>.broadcast();

  StreamSubscription? _locationSub;
  StreamSubscription? _accelSub;

  final List<double> _energyBuffer = [];
  final int _bufferSize = 15;

  double _gpsSpeed = 0.0;
  double _gpsAccuracy = 999.0;
  DateTime _lastGpsUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  double _filteredSpeed = 0.0;

  HybridSpeedService({
    required LocationService locationService,
    required MotionService motionService,
    required StepService stepService,
  })  : _locationService = locationService,
        _motionService = motionService,
        _stepService = stepService {
    _init();
  }

  void _init() {
    _locationSub = _locationService.getLocationStream().listen((location) {
      _gpsSpeed = location.speedKmh;
      _gpsAccuracy = location.accuracy;
      _lastGpsUpdate = DateTime.now();

      if (_isGpsGood()) {
        _updateOutput(_gpsSpeed);
      }
    });

    _accelSub = userAccelerometerEvents.listen((event) {
      if (_isGpsGood()) return;
      double magnitude = sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      _energyBuffer.add(magnitude);
      if (_energyBuffer.length > _bufferSize) {
        _energyBuffer.removeAt(0);
      }

      double avgEnergy = _energyBuffer.fold(0.0, (a, b) => a + b) / _energyBuffer.length;

      double estimatedSpeed = 0.0;
      if (avgEnergy < 0.25) {
        estimatedSpeed = 0.0;
      } else {
        estimatedSpeed = (avgEnergy - 0.25) * 3.6;
      }

      if (estimatedSpeed > 10.0) estimatedSpeed = 10.0;

      _updateOutput(estimatedSpeed);
    });
  }

  bool _isGpsGood() {
    return _gpsAccuracy < 20.0 &&
        DateTime.now().difference(_lastGpsUpdate).inSeconds < 3 &&
        _gpsSpeed > 2.0;
  }

  void _updateOutput(double targetSpeed) {
    double alpha;
    if (targetSpeed == 0.0) {
      _filteredSpeed = 0.0;
      _speedController.add(0.0);
      return;
    }

    if (targetSpeed > _filteredSpeed) {
      alpha = 0.1;
    } else {
      alpha = 0.3;
    }

    _filteredSpeed = _filteredSpeed + alpha * (targetSpeed - _filteredSpeed);
    if (_filteredSpeed < 0.3) {
      _speedController.add(0.0);
    } else {
      _speedController.add(_filteredSpeed);
    }
  }

  Stream<double> get speedStream => _speedController.stream;

  void dispose() {
    _locationSub?.cancel();
    _accelSub?.cancel();
    _speedController.close();
  }
}