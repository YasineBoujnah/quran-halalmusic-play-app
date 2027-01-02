import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pure spherical geometry utilities + native Android compass stream for Qibla direction.
class QiblaCompassService {
  QiblaCompassService._();

  static const double kaabaLatitude = 21.422487;
  static const double kaabaLongitude = 39.826206;
  static const double _earthRadiusKm = 6371.0;

  static const EventChannel _compassChannel = EventChannel(
    'com.noorify.app.quran_app/compass',
  );

  /// Great-circle initial bearing (0..360° clockwise from true North) toward the Kaaba.
  static double calculateQiblaBearing(double lat, double lon) {
    final phi1 = _degToRad(lat);
    final phi2 = _degToRad(kaabaLatitude);
    final deltaLambda = _degToRad(kaabaLongitude - lon);

    final y = math.sin(deltaLambda) * math.cos(phi2);
    final x =
        math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(deltaLambda);

    final bearingDeg = _radToDeg(math.atan2(y, x));
    return (bearingDeg % 360.0 + 360.0) % 360.0;
  }

  /// Great-circle Haversine distance in kilometers from ([lat], [lon]) to the Kaaba.
  static double distanceToMakkahKm(double lat, double lon) {
    final dLat = _degToRad(kaabaLatitude - lat);
    final dLon = _degToRad(kaabaLongitude - lon);
    final rLat1 = _degToRad(lat);
    final rLat2 = _degToRad(kaabaLatitude);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rLat1) *
            math.cos(rLat2) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Shortest signed angular difference in degrees (`-180..+180°`) from [heading] to [target].
  /// Positive means rotate clockwise (right); negative means rotate counter-clockwise (left).
  static double angularDifference(double heading, double target) {
    final normalized = ((target - heading) % 360.0 + 360.0) % 360.0;
    return normalized > 180.0 ? normalized - 360.0 : normalized;
  }

  /// 16-point compass cardinal label (e.g. `ESE` / `شرق جنوب شرق`).
  static String cardinalDirection(double bearing, {bool arabic = false}) {
    const enLabels = [
      'N', 'NNE', 'NE', 'ENE',
      'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW',
      'W', 'WNW', 'NW', 'NNW',
    ];
    const arLabels = [
      'شمال', 'شمال شرق', 'شمال شرق', 'شرق شمال شرق',
      'شرق', 'شرق جنوب شرق', 'جنوب شرق', 'جنوب شرق',
      'جنوب', 'جنوب غرب', 'جنوب غرب', 'غرب جنوب غرب',
      'غرب', 'غرب شمال غرب', 'شمال غرب', 'شمال غرب',
    ];
    final normalized = (bearing % 360.0 + 360.0) % 360.0;
    final idx = ((normalized + 11.25) / 22.5).floor() % 16;
    return arabic ? arLabels[idx] : enLabels[idx];
  }

  /// Streams smoothed compass heading degrees (`0..360°`) from Android SensorManager.
  /// Returns an empty stream safely on Web, desktop, or widget tests without platform channels.
  static Stream<double> headingStream() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream<double>.empty();
    }
    late final StreamController<double> controller;
    StreamSubscription<dynamic>? sub;

    controller = StreamController<double>.broadcast(
      onListen: () {
        try {
          sub = _compassChannel.receiveBroadcastStream().listen(
            (event) {
              if (event is num && !controller.isClosed) {
                final normalized = (event.toDouble() % 360.0 + 360.0) % 360.0;
                controller.add(normalized);
              }
            },
            onError: (_) {
              // Gracefully stay silent if sensor/channel is unavailable.
            },
            onDone: () {
              if (!controller.isClosed) controller.close();
            },
          );
        } catch (_) {
          // MissingPluginException or unsupported runtime: remain gracefully silent.
        }
      },
      onCancel: () {
        sub?.cancel();
        sub = null;
      },
    );
    return controller.stream;
  }

  static double _degToRad(double deg) => deg * math.pi / 180.0;
  static double _radToDeg(double rad) => rad * 180.0 / math.pi;
}

/// Top-level convenience wrappers matching pure-function call sites.
double calculateQiblaBearing(double lat, double lon) =>
    QiblaCompassService.calculateQiblaBearing(lat, lon);

double distanceToMakkahKm(double lat, double lon) =>
    QiblaCompassService.distanceToMakkahKm(lat, lon);

double angularDifference(double heading, double target) =>
    QiblaCompassService.angularDifference(heading, target);

Stream<double> headingStream() => QiblaCompassService.headingStream();
