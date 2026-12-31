# DriverDrowsy

**DriverDrowsy** is a Flutter Material 3 automobile-safety application for real-time driver drowsiness monitoring, GPS tracking, nearby rest-stop discovery, and offline-first trip history.

## Features
- **Material 3 Automobile-Safety UI**: High-contrast dark night-driving theme (with light mode toggle) and responsive mobile (`NavigationBar`) + tablet/web (`NavigationRail`) layouts.
- **First-Launch Onboarding**: Explains Camera and Location permissions before entering the app.
- **Live Monitoring**: Front-camera preview (`CameraService`), throttled on-device ML Kit face/landmark detection (`FaceDetectionService`), Eye Aspect Ratio (EAR) & Mouth Aspect Ratio (MAR) fatigue detection (`DrowsinessDetectorService`), and real-time classification (`DrowsinessClassifierService`).
- **Intelligent Audio & Haptic Alerts**: Distinct warning and critical alerts with cooldowns, duplicate-alert prevention, volume/mute controls, and vibration (`AlertService`).
- **Session Management**: Start, pause, resume, and stop controls with active duration, interruption, and camera failure tracking (`MonitoringSessionManager`).
- **GPS & Rest-Stop Discovery**: Active-only GPS tracking with manual fallback (`LocationService`) and nearby fuel stations, parking areas, and rest facilities via OpenStreetMap Overpass API (`RestStopService`).
- **Driving History & Analytics**: Offline-first SQLite (`sqflite`) / Web `SharedPreferences` persistence (`DatabaseService`), date-filtered history, session details, and observation charts (`HistoryScreen`, `AnalyticsScreen`).
- **Settings & Privacy**: Persistent sensitivity thresholds, reminder intervals, permission shortcuts, and data deletion (`SettingsScreen`).

## Setup & Installation
1. Ensure **Flutter SDK** (Dart `^3.14.3`) is installed and on your `PATH`.
2. Install dependencies:
   ```bash
   cd Source-Code
   flutter pub get
   ```
3. Run static analysis and unit tests:
   ```bash
   flutter analyze
   flutter test
   ```
4. Build release artifacts (Android):
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```

## Privacy & Limitations
- **On-Device Camera Processing**: Camera frames are analyzed in memory and are never recorded, stored, or uploaded.
- **External API**: Only approximate coordinates are sent to the OpenStreetMap Overpass API when searching for nearby rest stops.
- **Non-Medical Disclaimer**: Drowsiness classifications, risk scores, and analytics charts are heuristic estimates / recorded observations only — they are **not** medical diagnoses or scientifically validated predictions of accident risk.
- **Web Support**: On-device ML Kit face detection requires Android; Web provides live camera preview, GPS/manual fallback, rest-stop discovery, and local persistence.
