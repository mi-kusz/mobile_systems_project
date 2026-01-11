import 'dart:async';
import 'package:flutter/material.dart';

import 'models/motion_type.dart';
import 'services/stable_motion_service.dart';
import 'services/step_service.dart';
import 'services/location_service.dart';
import 'services/hybrid_speed_service.dart';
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
  late HybridSpeedService _hybridSpeedService;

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
  StreamSubscription<double>? _speedSub;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lastUpdate = DateTime.now();

    _hybridSpeedService = HybridSpeedService(
      locationService: _locationService,
      motionService: _motionService,
      stepService: _stepService,
    );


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

    _speedSub = _hybridSpeedService.speedStream.listen((speed) {
      setState(() {
        _speedKmh = speed;
      });
    });

    _locationSub = _locationService.getLocationStream().listen((data) {
      setState(() {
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
    _speedSub?.cancel();
    _hybridSpeedService.dispose();
    _timer?.cancel();
    super.dispose();
  }

  Color _getMotionColor(MotionType type) {
    switch (type) {
      case MotionType.running:
        return Colors.orangeAccent;
      case MotionType.walking:
        return Colors.greenAccent.shade700;
      case MotionType.standing:
      default:
        return Colors.indigoAccent;
    }
  }

  IconData _getMotionIcon(MotionType type) {
    switch (type) {
      case MotionType.running:
        return Icons.directions_run;
      case MotionType.walking:
        return Icons.directions_walk;
      case MotionType.standing:
      default:
        return Icons.accessibility_new;
    }
  }

  String _translateMotion(MotionType type) {
    switch (type) {
      case MotionType.running:
        return 'Running';
      case MotionType.walking:
        return 'Walking';
      case MotionType.standing:
      default:
        return 'Standing';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = _getMotionColor(_motionType);

    return Scaffold(
        appBar: AppBar(
          title: Text('User Motion Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
        ),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 30.0, horizontal: 20.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [currentColor.withOpacity(0.8), currentColor],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: currentColor.withOpacity(0.4),
                        blurRadius: 15,
                        offset: Offset(0, 8),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(_getMotionIcon(_motionType), size: 60, color: Colors.white),
                      SizedBox(height: 10),
                      Text(
                        _translateMotion(_motionType).toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        "Current status",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 25),

                Text("Statistics", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(child: _buildStatCard("Steps", "$_steps", Icons.directions_walk, Colors.blue)),
                    SizedBox(width: 15),
                    Expanded(child: _buildStatCard("Distance", "${_distance.toStringAsFixed(2)} m", Icons.map, Colors.purple)),
                  ],
                ),
                SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(child: _buildStatCard("Speed", "${_speedKmh.toStringAsFixed(1)} km/h", Icons.speed, Colors.redAccent)),
                    SizedBox(width: 15),
                    Expanded(child: _buildStatCard("Altitude", "${_altitude.toStringAsFixed(1)} m", Icons.terrain, Colors.teal)),
                  ],
                ),

                SizedBox(height: 30),

                Text("Time Summary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                SizedBox(height: 15),

                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: Offset(0, 4))
                    ],
                  ),
                  child: Column(
                    children: [
                      _buildActivityRow("Standing", _activityTime[MotionType.standing]!, Icons.accessibility_new, Colors.indigoAccent),
                      SizedBox(height: 10),
                      _buildActivityRow("Walking", _activityTime[MotionType.walking]!, Icons.directions_walk, Colors.green),
                      SizedBox(height: 10),
                      _buildActivityRow("Running", _activityTime[MotionType.running]!, Icons.directions_run, Colors.orange),
                    ],
                  ),
                ),

              ],
            )
        )
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: Offset(0, 5))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          SizedBox(height: 4),
          Text(title, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildActivityRow(String label, Duration duration, IconData icon, Color color) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 20),
            ),
            SizedBox(width: 15),
            Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            Spacer(),
            Text(
              formatDuration(duration),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            )
          ],
        )
    );
  }
}