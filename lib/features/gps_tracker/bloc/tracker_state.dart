import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

enum TrackerStatus { initial, permissionDenied, idle, tracking, saving, saved, error }

class CustomMarker extends Equatable {
  final String id;
  final LatLng position;
  final DateTime timestamp;

  const CustomMarker({
    required this.id,
    required this.position,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [id, position, timestamp];
}

class TrackerState extends Equatable {
  final TrackerStatus status;
  final List<LatLng> pathPoints;
  final List<CustomMarker> markers;
  final LatLng? currentPosition;
  final String? screenshotPath;
  final String? errorMessage;
  final double totalDistanceMeters;

  const TrackerState({
    this.status = TrackerStatus.initial,
    this.pathPoints = const [],
    this.markers = const [],
    this.currentPosition,
    this.screenshotPath,
    this.errorMessage,
    this.totalDistanceMeters = 0,
  });

  bool get isTracking => status == TrackerStatus.tracking;
  bool get hasPath => pathPoints.isNotEmpty;

  TrackerState copyWith({
    TrackerStatus? status,
    List<LatLng>? pathPoints,
    List<CustomMarker>? markers,
    LatLng? currentPosition,
    String? screenshotPath,
    String? errorMessage,
    double? totalDistanceMeters,
  }) {
    return TrackerState(
      status: status ?? this.status,
      pathPoints: pathPoints ?? this.pathPoints,
      markers: markers ?? this.markers,
      currentPosition: currentPosition ?? this.currentPosition,
      screenshotPath: screenshotPath ?? this.screenshotPath,
      errorMessage: errorMessage ?? this.errorMessage,
      totalDistanceMeters: totalDistanceMeters ?? this.totalDistanceMeters,
    );
  }

  String get formattedDistance {
    if (totalDistanceMeters < 1000) {
      return '${totalDistanceMeters.toStringAsFixed(0)} m';
    }
    return '${(totalDistanceMeters / 1000).toStringAsFixed(2)} km';
  }

  @override
  List<Object?> get props => [
        status,
        pathPoints,
        markers,
        currentPosition,
        screenshotPath,
        errorMessage,
        totalDistanceMeters,
      ];
}
