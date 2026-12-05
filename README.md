# SiloSense — IoT Smart Grain Silo Monitor

Production-grade Flutter mobile application for monitoring industrial grain silos in real time using **Feature-First Clean Architecture**, **Riverpod**, **Firebase Realtime Database**, **3D GLB X-Ray visualization (`model_viewer_plus`)**, **`fl_chart`**, and **`flutter_tts`**.

## Architecture Overview

```text
lib/
├── main.dart
├── core/
│   ├── config/silo_firebase_config.dart
│   ├── services/voice_summary_service.dart
│   ├── theme/{app_colors.dart, app_theme.dart}
│   └── widgets/{ambient_glow_scaffold.dart, liquid_glass_card.dart}
└── features/silo_monitor/
    ├── domain/
    │   ├── entities/{silo_telemetry.dart, spoilage_assessment.dart, telemetry_point.dart}
    │   ├── repositories/silo_repository.dart
    │   └── usecases/evaluate_spoilage_risk.dart
    ├── data/
    │   ├── datasources/{firebase_silo_remote_datasource.dart, simulated_silo_datasource.dart}
    │   ├── models/silo_telemetry_model.dart
    │   └── repositories/silo_repository_impl.dart
    └── presentation/
        ├── providers/silo_monitor_providers.dart
        ├── screens/silo_dashboard_shell.dart
        └── widgets/
            ├── top_app_bar_header.dart
            ├── page_dot_indicator.dart
            ├── silo_selector_carousel.dart
            ├── hero_3d_silo_card.dart
            ├── telemetry_metric_cards_row.dart
            ├── spoilage_risk_banner.dart
            ├── live_telemetry_chart_card.dart
            ├── humidity_threshold_card.dart
            └── voice_summary_cta_button.dart
```

## Key Features
- **Page 1 — Live Silo Carousel & 3D Telemetry Overview:**
  - `LIVE • ESP32` frosted status badge with automatic `>5s` `OFFLINE` watchdog.
  - Horizontal Liquid Glass selector for **Silo #01 - Wheat Flour** (live Firebase RTDB `/silo_01`), **Silo #02 - White Rice** (simulated), and **Silo #03 - Ceylon Tea** (simulated).
  - Interactive 3D silo viewer (`assets/models/grain_silo.glb`) overlaid with a non-interactive (`IgnorePointer`) translucent X-Ray amber grain wave fill, glowing laser level line, and floating percentage & weight pill.
  - 2-column live Temperature (`°C`) and Humidity (`%`) cards.
- **Page 2 — Spoilage Analytics, Live Trends & Controls:**
  - Spoilage & Mold Risk engine (`LOW RISK`, `MEDIUM RISK`, `HIGH RISK`) with actionable storage guidance.
  - Smooth dual-spline real-time chart (`fl_chart`) tracking the last 20 readings.
  - Real-time `40%`–`95%` humidity threshold slider updating `/silo_01/max_humidity_threshold` in Firebase RTDB.
  - `flutter_tts` English Voice Status Summary CTA button.

## Running the App

```bash
flutter pub get
flutter run
```
