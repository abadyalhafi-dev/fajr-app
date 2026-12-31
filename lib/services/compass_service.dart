import 'package:flutter/services.dart';

/// One reading of the phone's compass. See CompassStream.kt.
class CompassReading {
  /// Where the phone points, in degrees clockwise from true north.
  final double heading;

  /// Magnetic field in microtesla: measured, and normal for this place.
  final double strength;
  final double expectedStrength;

  /// The sensor's own opinion: 0 = unusable … 3 = good.
  final int accuracy;

  const CompassReading({
    required this.heading,
    required this.strength,
    required this.expectedStrength,
    required this.accuracy,
  });

  CompassState get state {
    if (expectedStrength > 0) {
      final ratio = strength / expectedStrength;
      if (ratio < 0.7 || ratio > 1.35) return CompassState.disturbed;
    }
    return accuracy <= 1 ? CompassState.needsCalibration : CompassState.good;
  }
}

enum CompassState {
  good,

  /// The phone asks for the figure 8 movement.
  needsCalibration,

  /// A magnet or metal is close to the phone.
  disturbed,
}

class CompassService {
  static const EventChannel _channel = EventChannel('ishraq/compass');

  static Stream<CompassReading> readings(double latitude, double longitude) =>
      _channel
          .receiveBroadcastStream({'lat': latitude, 'lng': longitude})
          .map((event) {
        final values = (event as List).cast<double>();
        return CompassReading(
          heading: values[0],
          strength: values[1],
          expectedStrength: values[2],
          accuracy: values[3].round(),
        );
      });
}
