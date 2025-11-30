import 'dart:async';
import 'package:flutter/material.dart';

import 'models/motion_type.dart';
import 'services/motion_service.dart';
import 'services/step_service.dart';
import 'services/location_service.dart';
import 'utils/duration_formatter.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'User Motion Tracker',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: MotionHomePage(),
    );
  }
}

class MotionHomePage extends StatefulWidget {
  @override
  _MotionHomePageState createState() => _MotionHomePageState();
}

class _MotionHomePageState extends State<MotionHomePage> {
  final MotionService _motionService = MotionService();
  final StepService _stepService = StepService();
  final LocationService _locationService = LocationService();

  MotionType _motionType = MotionType.standing;
  int _steps = 0;
  double _distance = 0;

  double _speedKmh = 0.0;
  double _altitude = 0.0;

  Map<MotionType, Duration> _activityTime = {
    MotionType.standing: Duration.zero,
    MotionType.walking: Duration.zero,
    MotionType.running: Duration.zero,
  };

  DateTime? _lastUpdate;
  StreamSubscription<MotionType>? _motionSub;
  StreamSubscription<int>? _stepSub;
  StreamSubscription<LocationModel>? _locationSub;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lastUpdate = DateTime.now();

    _motionSub = _motionService.motionStream().listen((motion) {
      setState(() {
        _motionType = motion;
      });
    });

    _stepSub = _stepService.stepsStream().listen((steps) {
      setState(() {
        _steps = steps;
        _distance = _stepService.calculateDistance(_steps);
      });
    });

    _locationSub = _locationService.getLocationStream().listen((data) {
      setState(() {
        _speedKmh = data.speedKmh;
        _altitude = data.altitude;
      });
    });

    _timer = Timer.periodic(Duration(seconds: 1), (_) {
      _updateActivityTime();
      setState(() {});
    });
  }

  void _updateActivityTime() {
    DateTime now = DateTime.now();
    if (_lastUpdate != null) {
      Duration delta = now.difference(_lastUpdate!);
      _activityTime[_motionType] = _activityTime[_motionType]! + delta;
    }
    _lastUpdate = now;
  }

  @override
  void dispose() {
    _motionSub?.cancel();
    _stepSub?.cancel();
    _locationSub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('User Motion Tracker')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current motion: ${_motionType.name}', style: TextStyle(fontSize: 20)),
            SizedBox(height: 10),
            Text('Steps: $_steps', style: TextStyle(fontSize: 20)),
            Text('Distance: ${_distance.toStringAsFixed(2)} m', style: TextStyle(fontSize: 20)),
            SizedBox(height: 20),

            Text('GPS Data:', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('Speed: ${_speedKmh.toStringAsFixed(1)} km/h', style: TextStyle(fontSize: 18)),
            Text('Altitude: ${_altitude.toStringAsFixed(1)} m', style: TextStyle(fontSize: 18)),

            SizedBox(height: 20),
            Text('Activity time:', style: TextStyle(fontSize: 20)),
            Text('Standing: ${formatDuration(_activityTime[MotionType.standing]!)}', style: TextStyle(fontSize: 18)),
            Text('Walking: ${formatDuration(_activityTime[MotionType.walking]!)}', style: TextStyle(fontSize: 18)),
            Text('Running: ${formatDuration(_activityTime[MotionType.running]!)}', style: TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }
}