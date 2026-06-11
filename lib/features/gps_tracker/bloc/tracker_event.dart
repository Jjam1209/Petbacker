import 'package:equatable/equatable.dart';
import 'package:latlong2/latlong.dart';

abstract class TrackerEvent extends Equatable {
  const TrackerEvent();
  @override
  List<Object?> get props => [];
}

class TrackerStarted extends TrackerEvent {
  const TrackerStarted();
}

class TrackerStopped extends TrackerEvent {
  const TrackerStopped();
}

class TrackerLocationUpdated extends TrackerEvent {
  final LatLng position;
  const TrackerLocationUpdated(this.position);
  @override
  List<Object?> get props => [position];
}

class TrackerMarkerAdded extends TrackerEvent {
  const TrackerMarkerAdded();
}

class TrackerScreenshotRequested extends TrackerEvent {
  const TrackerScreenshotRequested();
}

class TrackerPermissionRequested extends TrackerEvent {
  const TrackerPermissionRequested();
}

class TrackerReset extends TrackerEvent {
  const TrackerReset();
}
