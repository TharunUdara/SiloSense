<div align="center">
  <img src="docs/images/cover_banner.jpg" alt="SiloSense Smart Grain Monitoring Banner" width="380" />

  <h1>🌾 SiloSense — IoT Smart Grain Silo Monitor</h1>
  <p>
    Production-grade Flutter mobile application and ESP32 firmware for monitoring industrial grain silos in real time using <strong>Feature-First Clean Architecture</strong>, <strong>Riverpod</strong>, <strong>Firebase Realtime Database</strong>, <strong>3D GLB Visualization (<code>model_viewer_plus</code>)</strong>, <strong><code>fl_chart</code></strong>, and <strong><code>flutter_tts</code></strong>.
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
    <img src="https://img.shields.io/badge/ESP32-Arduino_C++-E7352C?style=for-the-badge&logo=espressif&logoColor=white" alt="ESP32" />
    <img src="https://img.shields.io/badge/Firebase-Realtime_DB-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase" />
    <img src="https://img.shields.io/badge/State_Management-Riverpod-00A8E8?style=for-the-badge&logo=riverpod&logoColor=white" alt="Riverpod" />
  </p>
</div>

---

## 📸 App Screenshots & Hardware Prototype

<div align="center">
  <table>
    <tr>
      <td align="center"><strong>3D Silo Overview & Live Telemetry</strong></td>
      <td align="center"><strong>Spoilage Analytics & Threshold Alerts</strong></td>
      <td align="center"><strong>ESP32 & Sensor Breadboard Prototype</strong></td>
    </tr>
    <tr>
      <td><img src="docs/images/silo_overview.jpg" alt="SiloSense 3D Overview" width="250" /></td>
      <td><img src="docs/images/silo_analytics.jpg" alt="SiloSense Analytics & Alerts" width="250" /></td>
      <td><img src="docs/images/hardware_prototype.jpg" alt="ESP32 Hardware Setup" width="250" /></td>
    </tr>
  </table>
</div>

---

## ✨ Key Features

- **Page 1 — Live Silo Carousel & 3D Telemetry Overview:**
  - `LIVE` / `OFFLINE` frosted status badge with an automatic `>5s` ESP32 connection watchdog.
  - Horizontal Liquid Glass selector for **Silo #01 — Wheat Flour** (live Firebase RTDB `/silo_01`), **Silo #02 — White Rice** (simulated), and **Silo #03 — Ceylon Tea** (simulated).
  - Interactive 360° rotatable 3D silo viewer (`assets/models/grain_silo.glb`) overlaid with a perspective-clipped volumetric grain fill (`SiloBodyClipper`) featuring 60fps continuous fluid-flow interpolation, automatic `<20%` Crimson Red `LOW STOCK` visual transition, and a floating percentage & weight pill.
  - 2-column live Temperature (`°C`) and Humidity (`%`) telemetry cards.
- **Page 2 — Spoilage Analytics, Live Trends & Smart Controls:**
  - Spoilage & Mold Risk engine (`LOW RISK`, `MEDIUM RISK`, `HIGH RISK`) computing a `0–100` risk score with actionable storage guidance.
  - Smooth dual-spline real-time chart (`fl_chart`) tracking the last 20 temperature and humidity readings.
  - **Threshold Alerts & Background Monitoring:** Configurable per-silo Max Temperature (`15–60 °C`) and Max Humidity (`30–99 %`) limits with single-fire heads-up push notifications (`flutter_local_notifications` + `flutter_background_service`) that alert once per breach both inside and outside the app.
  - `flutter_tts` English Voice Status Summary CTA button.

---

## 🛠️ ESP32 Hardware & Firmware

| Component | Role | Interface |
| :--- | :--- | :--- |
| **ESP32 Dev

🚀 Running the Project
1. ESP32 Firmware Setup
Open SmartGrainSilo/SmartGrainSilo.ino in Arduino IDE.

Copy SmartGrainSilo/secrets.example.h to SmartGrainSilo/secrets.h and enter your Wi-Fi credentials and Firebase RTDB URL/secret.

Flash the sketch to your ESP32 board.

2. Flutter Mobile App
Bash
git clone [https://github.com/TharunUdara/SiloSense.git](https://github.com/TharunUdara/SiloSense.git)
cd SiloSense
flutter pub get
flutter run
👨‍💻 Author
Tharun Udara

Faculty of Technology, University of Colombo

GitHub: @TharunUdara