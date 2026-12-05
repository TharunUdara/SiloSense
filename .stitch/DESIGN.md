# SiloSense — Liquid Glass Industrial IoT Design System

## 1. Visual Theme & Atmosphere
Modern Industrial Dark Mode engineered around tactile **Liquid Glass (Glassmorphism)** surfaces for mission-critical grain silo telemetry.
- **Canvas Background**: Deep Midnight Slate (`#090E1A`) with soft radial ambient light orbs behind glass containers — Warm Grain Amber (`#F59E0B` at 12% opacity) and Emerald/Cyan (`#10B981` at 10% opacity) — creating optical depth through frosted glass layers.
- **Liquid Glass Surfaces**: Translucent frosted glass containers (`BackdropFilter` with `ImageFilter.blur(sigmaX: 16, sigmaY: 16)`), semi-transparent fill (`Colors.white.withOpacity(0.06)`), subtle diagonal top-left specular inner highlight gradient, and crisp 1px translucent glass borders (`Colors.white.withOpacity(0.15)`), rounded corners (`20px`–`24px`).

## 2. Color Palette & Semantic Roles
- **Primary Brand Accent**: Warm Grain Amber (`#F59E0B`)
- **Safe / Live Telemetry**: Emerald Green (`#10B981`)
- **Warning**: Warm Amber (`#F59E0B`)
- **Critical / Mold Risk / Low Stock (<20%)**: Crimson Red (`#EF4444`)
- **Canvas**: Deep Midnight Slate (`#090E1A`)

## 3. Typography
- **Headlines & Hero Metrics**: `Space Grotesk` (Bold / ExtraBold)
- **Body & Storage Advisory**: `Plus Jakarta Sans` (Regular / Medium / SemiBold)
- **Hardware Telemetry & Sensor Tags**: `JetBrains Mono` (`LIVE • ESP32`, `32.0 cm`, `/silo_01`)
