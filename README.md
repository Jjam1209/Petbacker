# PetBacker Flutter Developer Technical Assessment

## Developer: Mohamad Ikhzam

---

## Overview

This Flutter application is a complete implementation of the PetBacker technical assessment. It consists of two tasks demonstrating Flutter proficiency, state management, and mobile-native resourcefulness.

---

## Architecture

```
Clean Architecture + BLoC Pattern
```

- **State Management**: `flutter_bloc` (BLoC pattern)
- **Repository Pattern**: Business logic separated from UI
- **Data Layer**: `data/` — models + repositories
- **BLoC Layer**: `bloc/` — events, states, BLoC
- **UI Layer**: `ui/` — screens and widgets

---

## Task 1: GPS Tracker & Map Screenshot

### Features
- ✅ **Map View**: Dark-themed OSM map via `flutter_map`
- ✅ **Start/Stop Recording**: BLoC-driven GPS tracking
- ✅ **Real-time Polyline**: Drawn on map as you move
- ✅ **Current Position Marker**: Animated pulsing blue dot
- ✅ **(+) Marker Button**: Drop numbered markers at current location
- ✅ **GPS Noise Filter**: Dual threshold — accuracy > 30m rejected, minimum 5m displacement required (Haversine distance)
- ✅ **Map Screenshot**: Captures full map (path + markers) and saves to gallery
- ✅ **Stats Bar**: Live distance, point count, marker count

### How GPS Noise Filtering Works
```
if (position.accuracy > 30m) → reject (poor GPS fix)
if (distance(lastPoint, newPoint) < 5m) → reject (stationary / noise)
→ else accept
```

---

## Task 2: Infinite Scroll Media Feed

### Features
- ✅ **API Integration**: `GET https://pbapi.forwen.com/v5/moments?refresh=1&type=0&auth=0&per_page=0`
- ✅ **Tag-based Pagination**: Extracts `Tag` header from response; sends it as header in next request
- ✅ **Preload Trigger**: Fires `FeedLoadMore` when scroll offset reaches 5 card-heights from end
- ✅ **Loading State**: Shimmer cards while initial load; circular progress + text while paginating
- ✅ **Content Display**: Title, Description, first image from `medias` array
- ✅ **Cached Images**: `cached_network_image` for efficient loading
- ✅ **Pull-to-Refresh**: Resets state and reloads from page 1
- ✅ **Error State**: Full-screen error view with retry button
- ✅ **End State**: "You're all caught up!" when no more pages

---

## Setup & Run

### Prerequisites
- Flutter SDK ≥ 3.0
- Android Studio / Xcode

### Steps
```bash
# 1. Navigate to project
cd petbacker_assessment

# 2. Install dependencies
flutter pub get

# 3. Run on device/emulator
flutter run

# 4. Build APK (release)
flutter build apk --release
```

### Android Permissions Required
- `ACCESS_FINE_LOCATION`
- `ACCESS_COARSE_LOCATION`
- `WRITE_EXTERNAL_STORAGE` (API ≤ 28)
- `READ_MEDIA_IMAGES` (API ≥ 33)
- `INTERNET`

### iOS Permissions Required
- `NSLocationWhenInUseUsageDescription`
- `NSPhotoLibraryAddUsageDescription`

---

## Tech Stack

| Library | Version | Purpose |
|---------|---------|---------|
| `flutter_bloc` | ^8.1.6 | State management |
| `equatable` | ^2.0.5 | Value equality |
| `flutter_map` | ^7.0.2 | Map rendering (OSM) |
| `geolocator` | ^12.0.0 | GPS location |
| `latlong2` | ^0.9.1 | Lat/Long coordinates |
| `screenshot` | ^3.0.0 | Map capture |
| `image_gallery_saver_plus` | ^3.0.4 | Save to gallery |
| `path_provider` | ^2.1.4 | File paths |
| `permission_handler` | ^11.3.1 | Runtime permissions |
| `http` | ^1.2.2 | API calls |
| `cached_network_image` | ^3.4.1 | Image caching |
| `shimmer` | ^3.0.0 | Loading skeleton |
| `google_fonts` | ^6.2.1 | Typography |
| `flutter_animate` | ^4.5.0 | Animations |
| `uuid` | ^4.4.2 | Unique marker IDs |

---

## Project Structure

```
lib/
├── main.dart                          # Entry point
├── app.dart                           # Root MaterialApp
├── core/
│   └── theme/
│       └── app_theme.dart             # Dark theme + colors + gradients
└── features/
    ├── home/
    │   └── home_screen.dart           # Home + bottom nav
    ├── gps_tracker/
    │   ├── data/
    │   │   └── gps_repository.dart    # GPS stream + noise filtering
    │   ├── bloc/
    │   │   ├── tracker_bloc.dart      # GPS BLoC logic
    │   │   ├── tracker_event.dart     # Events
    │   │   └── tracker_state.dart     # States + CustomMarker model
    │   └── ui/
    │       └── tracker_screen.dart    # Full tracker UI
    └── media_feed/
        ├── data/
        │   ├── feed_repository.dart   # HTTP + Tag pagination
        │   └── moment_model.dart      # XML parsing models
        ├── bloc/
        │   ├── feed_bloc.dart         # Feed BLoC logic
        │   ├── feed_event.dart        # Events
        │   └── feed_state.dart        # States
        └── ui/
            ├── feed_screen.dart       # Infinite scroll screen
            └── moment_card.dart       # Card + shimmer widget
```
