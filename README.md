# AlDente Pro – MacBook Battery Care & Monitoring

[![macOS](https://img.shields.io/badge/macOS-13.0%2B-blue.svg)](https://apple.com/macos)
[![Swift](https://img.shields.io/badge/Swift-6.0%2B-orange.svg)](https://swift.org)
[![Apple Silicon & Intel](https://img.shields.io/badge/Architecture-Apple%20Silicon%20%7C%20Intel-green.svg)](https://apple.com)
[![License](https://img.shields.io/badge/License-MIT-purple.svg)](LICENSE)

> **Extend battery health and protect your MacBook.** AlDente gives you all the tools to take optimal care of your MacBook’s lithium-ion battery — easily, automatically, and efficiently.

---

## ⚡ Features

### 🛡️ Core Protection
- **Charge Limiter**: Set maximum charge percentage (50%–80% recommended for battery longevity).
- **Discharge & Automatic Discharge**: Discharge your MacBook while plugged in whenever current SoC is above your limit.
- **Heat Protection**: Halts charging automatically when battery cell temperature surpasses safe thresholds (with a 5-minute cooldown hysteresis state machine).
- **Sailing Mode**: Allows natural micro-discharges within a configurable delta window (e.g. 75%–80%) to eliminate continuous micro-charging wear.
- **Calibration Mode**: Automated 6-step cycle to realign battery capacity estimates and fix miscalibration drift.
- **Top Up**: One-click temporary charge to 100% (automatically resets to target limit when unplugged).
- **MagSafe LED Control**: Dynamic hardware LED syncing (Green at limit, Orange when charging/discharging, Blinking on discharge, Always Off).

### 📊 Real-Time Analytics & UI
- **Power Flow (Sankey Diagram)**: Real-time animated vector visualization of power distribution from Charger & Battery to MacBook System Load.
- **True Hardware Battery Percentage**: Direct BMS register readout vs smoothed macOS UI percentage.
- **Diagnostics & Health**: Cycle counts, factory design capacity vs raw current maximum, cell temperature in °C/°F, instantaneous voltage, amperage, and wattage.
- **Automated Task Scheduler**: Schedule recurring top-ups, calibrations, and limit profiles (Daily, Weekdays, Weekly, Biweekly, Monthly) with sleep catch-up logic.
- **Background Menu Bar Agent**: Seamless background monitoring with Dock icon toggle and automatic login/boot launch.

---

## 💻 CLI Companion (`aldentectl`)

Control AlDente Pro and automate your workflow via Terminal or Apple Shortcuts:

```bash
# Query live battery & power telemetry
aldentectl status

# Read battery percentage (or --hardware for BMS register)
aldentectl get-percentage

# Read cell temperature in °C
aldentectl get-temperature

# Set charge limit
aldentectl set-limit 80

# Force discharge down to 75% while plugged in
aldentectl discharge 75

# Activate one-time Top Up to 100%
aldentectl top-up

# Start automated battery calibration cycle
aldentectl calibrate start

# Control MagSafe LED
aldentectl set-magsafe green
```

---

## 🛠️ Building & Installing

### Prerequisites
- macOS 13.0 (Ventura) or newer
- Swift 5.9+ / Xcode Command Line Tools

### Build and Install Application
```bash
# Clone the repository
git clone https://github.com/vinayakpachauri/aldente-pro.git
cd aldente-pro

# Build release bundle & install into /Applications
chmod +x build_app.sh
./build_app.sh

# Launch the app
open "/Applications/AlDente Pro.app"
```

### Running Tests
```bash
swift run AlDenteTests
```

---

## 📄 License
MIT License.
