import SwiftUI

public struct HeatProtectionView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    private var telemetry: BatteryTelemetry {
        control.monitor.telemetry
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Main Heat Protection Card
                SettingsGroup(title: "Heat Protection", icon: "flame.fill", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: Binding(
                            get: { control.settings.heatProtectionEnabled },
                            set: {
                                control.settings.heatProtectionEnabled = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable Heat Protection")
                                    .font(.headline)
                                Text("Automatically halts charging when battery temperature exceeds threshold to protect against heat-induced degradation.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        // Live Temperature Status Box
                        HStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(tempStatusColor.opacity(0.15))
                                    .frame(width: 50, height: 50)
                                Image(systemName: "thermometer.medium")
                                    .font(.system(size: 24))
                                    .foregroundColor(tempStatusColor)
                            }
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Current Battery Temperature")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(telemetry.formattedTemperature)
                                    .font(.system(size: 24, weight: .bold, design: .rounded))
                                    .foregroundColor(tempStatusColor)
                            }
                            
                            Spacer()
                            
                            if control.isHeatThrottled {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("Protection Active")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.red)
                                    Text("Cooldown: \(control.heatThrottleCooldownRemaining / 60)m \(control.heatThrottleCooldownRemaining % 60)s")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            } else {
                                Text("Normal Operating Temperature")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(12)
                        .background(Color.primary.opacity(0.03))
                        .cornerRadius(10)
                        
                        if control.settings.heatProtectionEnabled {
                            Divider()
                            
                            // Max Temperature Slider
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Maximum Temperature Threshold:")
                                        .font(.subheadline)
                                    Spacer()
                                    Text(String(format: "%.0f°C", control.settings.maxTemperature))
                                        .font(.headline)
                                        .foregroundColor(.red)
                                }
                                
                                Slider(
                                    value: Binding(
                                        get: { control.settings.maxTemperature },
                                        set: {
                                            control.settings.maxTemperature = $0
                                            control.settings.saveSettings()
                                            control.evaluateControlLoop()
                                        }
                                    ),
                                    in: 25...45,
                                    step: 1
                                )
                                
                                HStack {
                                    Text("25°C (Strict)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("35°C (Apple Recommended)")
                                        .font(.caption2)
                                        .foregroundColor(.accentColor)
                                    Spacer()
                                    Text("45°C (Permissive)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Divider()
                            
                            // Hysteresis Duration
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Hysteresis Cooldown Buffer:")
                                        .font(.subheadline)
                                    Spacer()
                                    Text("\(control.settings.heatHysteresisMinutes) Minutes")
                                        .font(.headline)
                                        .foregroundColor(.accentColor)
                                }
                                
                                Slider(
                                    value: Binding(
                                        get: { Double(control.settings.heatHysteresisMinutes) },
                                        set: {
                                            control.settings.heatHysteresisMinutes = Int($0)
                                            control.settings.saveSettings()
                                        }
                                    ),
                                    in: 1...10,
                                    step: 1
                                )
                            }
                        }
                    }
                }
                
                // Educational Card on Thermal Degradation
                SettingsGroup(title: "Why Heat Protection Matters", icon: "info.circle.fill") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Lithium-ion batteries degrade substantially faster when charged at elevated temperatures (> 35°C). Simultaneous high CPU/GPU loads and fast charging can rapidly push internal cell temperatures past safe limits.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        Text("AlDente uses an intelligent hysteresis timer: when the limit is breached, charging is safely paused for a full 5-minute cool-down window to avoid rapid on/off switching cycles.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(20)
        }
    }
    
    private var tempStatusColor: Color {
        if telemetry.temperatureCelsius >= control.settings.maxTemperature {
            return .red
        } else if telemetry.temperatureCelsius >= 32.0 {
            return .orange
        } else {
            return .green
        }
    }
}
