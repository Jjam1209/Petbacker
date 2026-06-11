import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import '../bloc/screenshot_controller_stub.dart'
    if (dart.library.io) '../bloc/screenshot_controller_native.dart';
import '../bloc/tracker_bloc.dart';
import '../bloc/tracker_event.dart';
import '../bloc/tracker_state.dart';
import '../data/gps_repository.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({super.key});

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  late final ScreenshotCapture _screenshotCapture;
  late final TrackerBloc _bloc;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _screenshotCapture = createScreenshotCapture(null);
    _bloc = TrackerBloc(
      repo: GpsRepository(),
      screenshotCapture: _screenshotCapture,
    );
    _bloc.add(const TrackerPermissionRequested());
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  void _animateToPosition(LatLng position) {
    _mapController.move(position, _mapController.camera.zoom);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<TrackerBloc, TrackerState>(
        listener: (context, state) {
          if (state.currentPosition != null && state.isTracking) {
            _animateToPosition(state.currentPosition!);
          }
          if (state.status == TrackerStatus.saved) {
            _showSavedSnackbar(context);
          }
          if (state.status == TrackerStatus.error) {
            _showErrorSnackbar(context, state.errorMessage ?? 'Unknown error');
          }
        },
        builder: (context, state) {
          return Scaffold(
            backgroundColor: AppTheme.bg,
            body: Stack(
              children: [
                // Map
                _MapView(
                  state: state,
                  mapController: _mapController,
                ),

                // Top overlay
                SafeArea(
                  child: Column(
                    children: [
                      _TopBar(state: state),
                      if (state.hasPath) _StatsBar(state: state),
                    ],
                  ),
                ),

                // Permission denied overlay
                if (state.status == TrackerStatus.permissionDenied)
                  _PermissionOverlay(),

                // Bottom controls
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: _BottomControls(state: state),
                  ),
                ),

                // Saving indicator
                if (state.status == TrackerStatus.saving)
                  const _SavingOverlay(),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSavedSnackbar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.secondary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Text(
              'Map screenshot saved to gallery!',
              style: GoogleFonts.outfit(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          message,
          style: GoogleFonts.outfit(color: Colors.white),
        ),
      ),
    );
  }
}

class _MapView extends StatelessWidget {
  final TrackerState state;
  final MapController mapController;

  const _MapView({required this.state, required this.mapController});

  @override
  Widget build(BuildContext context) {
    final center = state.currentPosition ?? const LatLng(3.1390, 101.6869); // KL default

    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: center,
        initialZoom: 16,
        maxZoom: 19,
        minZoom: 3,
      ),
      children: [
        // Dark map tiles
        TileLayer(
          urlTemplate:
              'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
          subdomains: const ['a', 'b', 'c', 'd'],
          userAgentPackageName: 'com.petbacker.assessment',
          maxZoom: 19,
        ),

        // Path polyline
        if (state.pathPoints.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: state.pathPoints,
                color: AppTheme.primary,
                strokeWidth: 4.0,
                borderColor: AppTheme.primaryDark.withOpacity(0.6),
                borderStrokeWidth: 2.0,
              ),
            ],
          ),

        // Custom markers
        MarkerLayer(
          markers: [
            // Custom dropped markers
            ...state.markers.map(
              (m) => Marker(
                point: m.position,
                width: 36,
                height: 36,
                child: _CustomMapMarker(index: state.markers.indexOf(m) + 1),
              ),
            ),

            // Current position marker
            if (state.currentPosition != null)
              Marker(
                point: state.currentPosition!,
                width: 60,
                height: 60,
                child: _CurrentLocationMarker(isTracking: state.isTracking),
              ),
          ],
        ),
      ],
    );
  }
}

class _CurrentLocationMarker extends StatefulWidget {
  final bool isTracking;
  const _CurrentLocationMarker({required this.isTracking});

  @override
  State<_CurrentLocationMarker> createState() => _CurrentLocationMarkerState();
}

class _CurrentLocationMarkerState extends State<_CurrentLocationMarker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: false);
    _anim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        return Stack(
          alignment: Alignment.center,
          children: [
            if (widget.isTracking)
              Container(
                width: 60 * _anim.value,
                height: 60 * _anim.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primary.withOpacity(0.3 * (1 - _anim.value)),
                ),
              ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: widget.isTracking ? AppTheme.primary : AppTheme.textSecondary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: (widget.isTracking ? AppTheme.primary : AppTheme.textSecondary)
                        .withOpacity(0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CustomMapMarker extends StatelessWidget {
  final int index;
  const _CustomMapMarker({required this.index});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.warning,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.warning.withOpacity(0.5),
            blurRadius: 8,
          ),
        ],
      ),
      child: Center(
        child: Text(
          '$index',
          style: GoogleFonts.outfit(
            color: Colors.black,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final TrackerState state;
  const _TopBar({required this.state});

  String get _statusLabel {
    switch (state.status) {
      case TrackerStatus.tracking:
        return 'Recording GPS Path';
      case TrackerStatus.idle:
        return 'Ready to Track';
      case TrackerStatus.saving:
        return 'Saving Screenshot...';
      case TrackerStatus.saved:
        return 'Screenshot Saved!';
      default:
        return 'GPS Tracker';
    }
  }

  Color get _statusColor {
    switch (state.status) {
      case TrackerStatus.tracking:
        return AppTheme.accent;
      case TrackerStatus.saved:
        return AppTheme.secondary;
      default:
        return AppTheme.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GlassContainer(
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: AppTheme.surfaceElevated.withValues(alpha: 0.65),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.map_rounded, color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GPS Tracker',
                    style: GoogleFonts.outfit(
                      color: AppTheme.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    children: [
                      if (state.isTracking)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: const BoxDecoration(
                            color: AppTheme.accent,
                            shape: BoxShape.circle,
                          ),
                        ).animate(onPlay: (c) => c.repeat())
                            .fadeIn(duration: 600.ms)
                            .then()
                            .fadeOut(duration: 600.ms),
                      Text(
                        _statusLabel,
                        style: GoogleFonts.outfit(
                          color: _statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsBar extends StatelessWidget {
  final TrackerState state;
  const _StatsBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassContainer(
        borderRadius: 16,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: AppTheme.surfaceElevated.withValues(alpha: 0.65),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatItem(
              label: 'Points',
              value: '${state.pathPoints.length}',
              icon: Icons.linear_scale_rounded,
            ),
            _StatItem(
              label: 'Distance',
              value: state.formattedDistance,
              icon: Icons.straighten_rounded,
            ),
            _StatItem(
              label: 'Markers',
              value: '${state.markers.length}',
              icon: Icons.location_on_rounded,
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.3),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppTheme.primary, size: 14),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.outfit(
                color: AppTheme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: AppTheme.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _BottomControls extends StatelessWidget {
  final TrackerState state;
  const _BottomControls({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<TrackerBloc>();
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 96), // account for floating nav bar
      child: GlassContainer(
        borderRadius: 24,
        padding: const EdgeInsets.all(20),
        color: AppTheme.bg.withValues(alpha: 0.65),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Row(
            children: [
              // Start / Stop button
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () {
                    if (state.isTracking) {
                      bloc.add(const TrackerStopped());
                    } else {
                      bloc.add(const TrackerStarted());
                    }
                  },
                  child: Container(
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: state.isTracking
                            ? [AppTheme.accent, const Color(0xFFCC3333)]
                            : [AppTheme.primary, AppTheme.primaryDark],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: (state.isTracking ? AppTheme.accent : AppTheme.primary)
                              .withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          state.isTracking
                              ? Icons.stop_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          state.isTracking ? 'Stop' : 'Start',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Add marker button
              _CircleButton(
                icon: Icons.add_location_alt_rounded,
                label: 'Marker',
                color: AppTheme.warning,
                enabled: state.currentPosition != null,
                onTap: () => bloc.add(const TrackerMarkerAdded()),
              ),
              const SizedBox(width: 10),

              // Screenshot button
              _CircleButton(
                icon: Icons.screenshot_rounded,
                label: 'Save',
                color: AppTheme.secondary,
                enabled: state.hasPath,
                onTap: () => bloc.add(const TrackerScreenshotRequested()),
              ),
              const SizedBox(width: 10),

              // Reset button
              _CircleButton(
                icon: Icons.refresh_rounded,
                label: 'Reset',
                color: AppTheme.surfaceCard,
                enabled: state.hasPath || state.markers.isNotEmpty,
                onTap: () => bloc.add(const TrackerReset()),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.4,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: color.withOpacity(0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                color: AppTheme.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bg.withOpacity(0.92),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_off_rounded,
                    color: AppTheme.accent, size: 56),
              ),
              const SizedBox(height: 24),
              Text(
                'Location Permission Required',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Please grant location permission in your device settings to use the GPS tracker.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: AppTheme.textSecondary,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => context
                    .read<TrackerBloc>()
                    .add(const TrackerPermissionRequested()),
                icon: const Icon(Icons.settings_rounded),
                label: const Text('Grant Permission'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SavingOverlay extends StatelessWidget {
  const _SavingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.4),
      child: Center(
        child: GlassContainer(
          borderRadius: 20,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppTheme.primary),
              const SizedBox(height: 16),
              Text(
                'Capturing screenshot...',
                style: GoogleFonts.outfit(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
