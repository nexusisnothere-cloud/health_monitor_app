import 'dart:async';

import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';

class ActivityReading {
  final int steps;
  final double movement;

  const ActivityReading({required this.steps, required this.movement});
}

class ActivityService {
  ActivityService._();

  static Stream<ActivityReading> watch() {
    final controller = StreamController<ActivityReading>();
    StreamSubscription<StepCount>? stepsSubscription;
    StreamSubscription<AccelerometerEvent>? accelerometerSubscription;
    var latestSteps = 0;
    var movement = 0.0;

    stepsSubscription = Pedometer.stepCountStream.listen((event) {
      latestSteps = event.steps;
      controller.add(ActivityReading(steps: latestSteps, movement: movement));
    }, onError: controller.addError);
    accelerometerSubscription = accelerometerEventStream().listen((event) {
      movement = (event.x * event.x + event.y * event.y + event.z * event.z);
    }, onError: (_) {});

    controller.onCancel = () async {
      await stepsSubscription?.cancel();
      await accelerometerSubscription?.cancel();
    };
    return controller.stream;
  }
}

class ActivityCalculator {
  ActivityCalculator._();

  static double distanceKm({required int steps, required double heightCm}) {
    final strideMeters = (heightCm * 0.414) / 100;
    return steps * strideMeters / 1000;
  }

  static double caloriesBurned({
    required int steps,
    required double weightKg,
    required double heightCm,
    int age = 30,
  }) {
    if (steps <= 0 || weightKg <= 0 || heightCm <= 0) return 0;
    final distance = distanceKm(steps: steps, heightCm: heightCm);
    final walkingSpeedKmh = 4.5;
    final hours = distance / walkingSpeedKmh;
    final met = age >= 65
        ? 2.8
        : age < 18
        ? 3.2
        : 3.5;
    return met * weightKg * hours;
  }
}
