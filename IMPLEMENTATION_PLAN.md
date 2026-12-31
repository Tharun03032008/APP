# DriverDrowsy — Implementation Plan

## 1. Overview
**DriverDrowsy** is a Flutter application designed to monitor driver alertness in real time using on-device camera processing and facial landmark analysis, trigger multi-stage drowsiness alerts, track trip telemetry via GPS, discover nearby rest stops when fatigue is detected, and persist trip/alert history locally.

---

## 2. Flutter Architecture
DriverDrowsy follows a **layered, service-oriented architecture** with reactive state management:

- **Presentation Layer (`screens/`, `widgets/`, `theme/`, `routes/`)**:
  - Stateless/Stateful UI widgets consuming state from `providers/`.
  - Centralized Material 3 theming (`app_theme.dart`) with high-contrast dark mode optimized for night driving.
- **State Management Layer (`providers/`)**:
  - `ChangeNotifier` / `Provider` (or `Riverpod`) controllers managing:
    - `MonitoringProvider`: camera lifecycle, frame processing state, current drowsiness score, alert state.
    - `LocationProvider`: GPS stream, current speed, coordinates, nearby rest stops.
    - `HistoryProvider`: trip sessions, fatigue events, calibration settings.
    - `SettingsProvider`: sensitivity thresholds, alarm audio/vibration preferences, units.
- **Service Layer (`services/`)**:
  - `CameraService`: abstracts camera initialization, frame streaming, and platform differences.
  - `DrowsinessDetectorService`: computes Eye Aspect Ratio (EAR), Mouth Aspect Ratio (MAR / yawn detection), blink duration, and head-pose/nodding heuristics.
  - `AlertService`: manages audio alarms, haptic/vibration feedback, and visual overlay escalation.
  - `LocationService`: wraps `geolocator` for position updates and speed tracking.
  - `RestStopService`: queries nearby rest stops (e.g., Overpass/OpenStreetMap API or Places API with offline/cached fallback).
  - `DatabaseService`: local persistence for trips, drowsiness events, and cached rest stops.
- **Domain & Data Layer (`models/`, `core/`)**:
  - Immutable data models (`TripSession`, `DrowsinessEvent`, `RestStop`, `DriverMetrics`, `AlertLevel`).
  - `core/` constants, thresholds, error types, and platform capability helpers.

---

## 3. Android & Web Support

| Capability | Android (Primary Target) | Web (Secondary / Companion) |
| :--- | :--- | :--- |
| **Camera Input** | `camera` plugin (front-facing camera, YUV420/NV21 stream) | `camera` web / `getUserMedia` (browser permission prompt, HTTPS/localhost) |
| **Face / Landmark Detection** | `google_mlkit_face_detection` (on-device, low latency) | Web-compatible fallback: TensorFlow.js / MediaPipe FaceMesh via JS interop, or simulated/manual test mode when unavailable |
| **Audio & Haptics** | `audioplayers` / `flutter_ringtone_player` + `vibration` | Web Audio API (`audioplayers` web); vibration skipped/visual-only if unsupported |
| **GPS / Location** | `geolocator` (FusedLocationProvider, background-capable) | Browser Geolocation API (`geolocator` web) |
| **Local Database** | `sqflite` (SQLite) + `shared_preferences` | `shared_preferences` (localStorage) + `sqflite_common_ffi_web` (IndexedDB) or in-memory/JSON store |
| **Navigation / Maps** | `url_launcher` to Google Maps / OsmAnd | `url_launcher` to open Google Maps / OpenStreetMap in new tab |

---

## 4. Folder Structure
Aligned with the existing `Source-Code/lib/` layout:

```text
Source-Code/lib/
├── main.dart                     # App entry point, provider initialization
├── app.dart                      # MaterialApp, theme, and named route/navigation setup
├── core/
│   ├── constants.dart            # Default EAR/MAR thresholds, timers, API endpoints
│   ├── platform_capabilities.dart# Runtime checks for Android vs Web features
│   └── logger.dart               # Structured debug logging
├── models/
│   ├── alert_level.dart          # none, warning, critical
│   ├── driver_metrics.dart       # EAR, MAR, blinkRate, headPitch, timestamp
│   ├── drowsiness_event.dart     # Logged fatigue event with GPS & severity
│   ├── rest_stop.dart            # Name, category, lat/lng, distance, rating
│   └── trip_session.dart         # Start/end time, distance, max alert level, events
├── providers/
│   ├── monitoring_provider.dart  # Camera + detector + alert orchestration
│   ├── location_provider.dart    # GPS + rest-stop discovery state
│   ├── history_provider.dart     # Trip & event history CRUD
│   └── settings_provider.dart    # User thresholds & preferences
├── routes/
│   └── app_routes.dart           # Route names and route generator
├── screens/
│   ├── dashboard_screen.dart     # Home overview, quick-start monitoring, last trip summary
│   ├── monitor_screen.dart       # Live camera preview, EAR/MAR HUD, alert banner, SOS/rest-stop CTA
│   ├── rest_stops_screen.dart    # Nearby rest stops list/map, distance, one-tap navigation
│   ├── history_screen.dart       # Past trips & drowsiness event timeline
│   ├── guide_screen.dart         # Calibration guide, safety tips, threshold explanation
│   └── settings_screen.dart      # Sensitivity, alarm sound, camera/GPS permissions status
├── services/
│   ├── camera_service.dart
│   ├── drowsiness_detector_service.dart
│   ├── alert_service.dart
│   ├── location_service.dart
│   ├── rest_stop_service.dart
│   └── database_service.dart
├── theme/
│   └── app_theme.dart            # High-contrast night-driving Material 3 theme
├── utils/
│   ├── math_utils.dart           # Euclidean distance for EAR/MAR calculations
│   └── formatters.dart           # Duration, distance, speed formatting
└── widgets/
    ├── metric_gauge.dart         # Visual EAR / alertness indicator
    ├── alert_overlay.dart        # Full-screen / high-visibility drowsiness warning
    ├── rest_stop_card.dart       # Rest stop item with distance & navigate button
    └── permission_banner.dart    # Actionable prompt for missing camera/location permissions
```

---

## 5. Screen Navigation
- **Bottom Navigation Bar** (4 primary tabs in `app.dart`):
  1. **Dashboard** (`DashboardScreen`): Quick-start button, current GPS/permission readiness, recent trip summary.
  2. **Monitor** (`MonitorScreen`): Live camera feed, real-time alertness HUD, start/stop trip toggle, emergency rest-stop shortcut.
  3. **Rest Stops** (`RestStopsScreen`): Nearby rest areas, fuel stations, and cafes sorted by distance.
  4. **History** (`HistoryScreen`): Chronological list of trips and logged drowsiness events.
- **Secondary / Modal Routes** (`routes/app_routes.dart`):
  - `/guide` (`GuideScreen`): Safety instructions & camera positioning guide.
  - `/settings` (`SettingsScreen`): Threshold tuning, alarm volume/sound, calibration.

---

## 6. Camera Processing Pipeline
1. **Initialization**: Request camera permission → select front-facing camera (`CameraLensDirection.front`) at medium resolution (e.g., `ResolutionPreset.medium` / 480p–720p) to balance accuracy and battery/CPU.
2. **Frame Throttling**: Process frames at **5–10 FPS** (e.g., 100–200 ms throttle) to prevent UI jank and thermal throttling.
3. **Orientation & Format Conversion**: Convert `CameraImage` (YUV420/BGRA8888) to `InputImage` with correct sensor rotation on Android; pass canvas/video frame on Web.
4. **Lifecycle Management**: Pause stream on app background (`AppLifecycleState.paused`) and resume cleanly on foreground.

---

## 7. Drowsiness Detection Engine
- **Eye Aspect Ratio (EAR)**:
  - Computed from 6 eye landmarks per eye:
    $$\text{EAR} = \frac{\|p_2 - p_6\| + \|p_3 - p_5\|}{2 \|p_1 - p_4\|}$$
  - **Closed-eye threshold**: $\text{EAR} < 0.22$ (configurable in Settings).
  - **PERCLOS / Prolonged Closure**: If eyes remain closed for $> 1.5\text{ s}$ (or $\ge 8$ consecutive sampled frames), escalate to `AlertLevel.critical`.
- **Mouth Aspect Ratio (MAR) / Yawn Detection**:
  - Computed from inner/outer lip landmarks; sustained $\text{MAR} > 0.60$ for $> 1.5\text{ s}$ increments fatigue score and triggers `AlertLevel.warning`.
- **Head Pose (Nodding)**:
  - Track `headEulerAngleX` (pitch). Sudden/sustained downward pitch ($< -15^\circ$) contributes to fatigue score.
- **Alert Escalation**:
  - `AlertLevel.none`: Normal driving.
  - `AlertLevel.warning`: Visual banner + gentle chime + "Consider taking a break" prompt.
  - `AlertLevel.critical`: Loud looping alarm + continuous vibration + pulsing red overlay + one-tap "Find Rest Stop" button.

---

## 8. GPS & Location Services
- **Tracking**: `geolocator` stream with `LocationAccuracy.high` and `distanceFilter: 15` meters during active monitoring.
- **Telemetry**: Track current speed (km/h), total trip distance, and coordinates for each `DrowsinessEvent`.
- **Stationary Guard**: Optionally suppress critical alarms if vehicle speed is $< 5\text{ km/h}$ (parked/stopped), configurable in Settings.

---

## 9. Rest-Stop Discovery
- **Data Source**: Query nearby amenities (`amenity=fuel`, `highway=rest_area`, `highway=services`, `amenity=cafe`) within a 10 km radius using the **Overpass API (OpenStreetMap)** (no API key required).
- **Caching & Offline Fallback**: Cache the most recent query results in the local database so rest stops remain viewable if cellular signal drops.
- **Action**: Display distance, bearing/direction, and a **Navigate** button that launches the device's default maps app (`geo:` / Google Maps URL).

---

## 10. Local Database & Persistence
- **Structured Data (`DatabaseService`)**:
  - `trips` table: `id`, `start_time`, `end_time`, `distance_km`, `event_count`, `max_alert_level`.
  - `drowsiness_events` table: `id`, `trip_id`, `timestamp`, `alert_level`, `ear_value`, `mar_value`, `latitude`, `longitude`.
  - `cached_rest_stops` table: `id`, `name`, `category`, `latitude`, `longitude`, `updated_at`.
- **Preferences (`shared_preferences`)**:
  - `ear_threshold`, `mar_threshold`, `alarm_volume`, `vibration_enabled`, `speed_guard_enabled`.

---

## 11. Permissions
- **Android (`AndroidManifest.xml`)**:
  - `CAMERA`: Front-camera drowsiness monitoring.
  - `ACCESS_FINE_LOCATION` & `ACCESS_COARSE_LOCATION`: GPS speed and rest-stop discovery.
  - `VIBRATE`: Haptic alert feedback.
  - `INTERNET`: Overpass API rest-stop queries.
  - `WAKE_LOCK`: Keep screen awake during active driving monitor.
- **Web**:
  - Browser `getUserMedia` (Camera) and `navigator.geolocation` (Location) prompts handled gracefully with `PermissionBanner` fallbacks if denied.

---

## 12. Testing Strategy
- **Unit Tests (`Source-Code/test/`)**:
  - `math_utils_test.dart`: EAR and MAR calculation accuracy.
  - `drowsiness_detector_test.dart`: State transitions (`none` → `warning` → `critical`) across simulated landmark sequences.
  - `rest_stop_service_test.dart`: Overpass JSON parsing and distance sorting.
- **Widget Tests**:
  - Navigation between tabs, `AlertOverlay` rendering, `RestStopCard` display, `SettingsScreen` threshold updates.
- **Integration / Device Verification**:
  - `flutter analyze` and `flutter test` on every milestone.
  - Android APK build (`flutter build apk --debug`) and Web build (`flutter build web`) verification.

---

## 13. Implementation Milestones

1. **Milestone 1: Project Foundation & Navigation Shell**
   - Clean up template placeholders, configure `pubspec.yaml` dependencies, set up `core/`, `models/`, `theme/app_theme.dart`, `routes/app_routes.dart`, and 4-tab navigation in `app.dart`.
2. **Milestone 2: Camera Pipeline & Platform Abstraction**
   - Implement `CameraService` with Android/Web support, frame throttling, lifecycle handling, and `MonitorScreen` live preview.
3. **Milestone 3: Drowsiness Detection Engine & Alerting**
   - Implement `math_utils.dart`, `DrowsinessDetectorService` (EAR, MAR, head pitch), `AlertService` (audio + vibration), and `AlertOverlay` UI.
4. **Milestone 4: GPS Tracking & Rest-Stop Discovery**
   - Implement `LocationService`, `RestStopService` (Overpass API + caching), `RestStopsScreen`, and external map navigation.
5. **Milestone 5: Local Database, History & Settings**
   - Implement `DatabaseService` (SQLite/Web fallback), `HistoryProvider`, `HistoryScreen`, `SettingsProvider`, and `SettingsScreen`.
6. **Milestone 6: Testing, Polish & Build Verification**
   - Write unit and widget tests, run `flutter analyze` and `flutter test`, verify Android APK and Web builds, and update documentation.
