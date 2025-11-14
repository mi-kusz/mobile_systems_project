import 'dart:async';
import 'package:pedometer/pedometer.dart';

class StepService {
  late Stream<StepCount> _stepStream;

  StepService() {
    _stepStream = Pedometer.stepCountStream;
  }

  Stream<int> stepsStream() async* {
    await for (var stepEvent in _stepStream) {
      yield stepEvent.steps;
    }
  }

  double calculateDistance(int steps, {double stepLength = 0.78}) {
    return steps * stepLength; // meters
  }
}
