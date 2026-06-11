import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../data/gps_repository.dart';
import 'tracker_event.dart';
import 'tracker_state.dart';

// ---------------------------------------------------------------------------
// Conditional imports for screenshot / gallery save (not available on web)
// ---------------------------------------------------------------------------
import 'screenshot_controller_stub.dart'
    if (dart.library.io) 'screenshot_controller_native.dart';

class TrackerBloc extends Bloc<TrackerEvent, TrackerState> {
  final GpsRepository _repo;
  final ScreenshotCapture screenshotCapture;
  StreamSubscription<Position>? _positionSubscription;
  static const _uuid = Uuid();

  TrackerBloc({
    required GpsRepository repo,
    required this.screenshotCapture,
  })  : _repo = repo,
        super(const TrackerState()) {
    on<TrackerPermissionRequested>(_onPermissionRequested);
    on<TrackerStarted>(_onStarted);
    on<TrackerStopped>(_onStopped);
    on<TrackerLocationUpdated>(_onLocationUpdated);
    on<TrackerMarkerAdded>(_onMarkerAdded);
    on<TrackerScreenshotRequested>(_onScreenshotRequested);
    on<TrackerReset>(_onReset);
  }

  Future<void> _onPermissionRequested(
    TrackerPermissionRequested event,
    Emitter<TrackerState> emit,
  ) async {
    final granted = await _repo.requestPermission();
    if (!granted) {
      emit(state.copyWith(
        status: TrackerStatus.permissionDenied,
        errorMessage: 'Location permission is required to use the GPS tracker.',
      ));
    } else {
      final pos = await _repo.getCurrentPosition();
      if (pos != null) {
        emit(state.copyWith(
          status: TrackerStatus.idle,
          currentPosition: LatLng(pos.latitude, pos.longitude),
        ));
      } else {
        emit(state.copyWith(status: TrackerStatus.idle));
      }
    }
  }

  Future<void> _onStarted(
    TrackerStarted event,
    Emitter<TrackerState> emit,
  ) async {
    emit(state.copyWith(status: TrackerStatus.tracking));
    _positionSubscription?.cancel();
    _positionSubscription = _repo.getPositionStream().listen(
      (position) {
        final latLng = LatLng(position.latitude, position.longitude);
        if (_repo.isValidPoint(position, state.currentPosition)) {
          add(TrackerLocationUpdated(latLng));
        }
      },
      onError: (e) => emit(state.copyWith(
        status: TrackerStatus.error,
        errorMessage: 'GPS error: $e',
      )),
    );
  }

  void _onLocationUpdated(
    TrackerLocationUpdated event,
    Emitter<TrackerState> emit,
  ) {
    final newPoints = [...state.pathPoints, event.position];
    double extraDist = 0;
    if (state.pathPoints.isNotEmpty) {
      extraDist = _haversine(
        state.pathPoints.last.latitude,
        state.pathPoints.last.longitude,
        event.position.latitude,
        event.position.longitude,
      );
    }
    emit(state.copyWith(
      currentPosition: event.position,
      pathPoints: newPoints,
      totalDistanceMeters: state.totalDistanceMeters + extraDist,
    ));
  }

  void _onMarkerAdded(TrackerMarkerAdded event, Emitter<TrackerState> emit) {
    final pos = state.currentPosition;
    if (pos == null) return;
    emit(state.copyWith(markers: [
      ...state.markers,
      CustomMarker(id: _uuid.v4(), position: pos, timestamp: DateTime.now()),
    ]));
  }

  Future<void> _onStopped(
    TrackerStopped event,
    Emitter<TrackerState> emit,
  ) async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    emit(state.copyWith(status: TrackerStatus.idle));
  }

  Future<void> _onScreenshotRequested(
    TrackerScreenshotRequested event,
    Emitter<TrackerState> emit,
  ) async {
    emit(state.copyWith(status: TrackerStatus.saving));
    try {
      final path = await screenshotCapture.captureAndSave();
      emit(state.copyWith(status: TrackerStatus.saved, screenshotPath: path));
    } catch (e) {
      emit(state.copyWith(
        status: TrackerStatus.error,
        errorMessage: 'Failed to save screenshot: $e',
      ));
    }
  }

  void _onReset(TrackerReset event, Emitter<TrackerState> emit) {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    emit(const TrackerState(status: TrackerStatus.idle));
  }

  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _toRad(double deg) => deg * pi / 180;

  @override
  Future<void> close() {
    _positionSubscription?.cancel();
    return super.close();
  }
}
