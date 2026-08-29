import SwiftUI

public struct BatteryStatsView: View {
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
                // Top Health Ring Banner
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color(nsColor: .controlBackgroundColor))
                    
                    HStack(spacing: 24) {
                        ZStack {
                            Circle()
                                .stroke(Color.primary.opacity(0.08), lineWidth: 12)
                            Circle()
                                .trim(from: 0.0, to: CGFloat(telemetry.healthPercentage) / 100.0)
                                .stroke(
                                    Color.green,
                                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                            
                            VStack(spacing: 2) {
                                Text(String(format: "%.0f%%", telemetry.healthPercentage))
                                    .font(.system(size: 26, weight: .bold, design: .rounded))
                                Text("Health")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(width: 100, height: 100)
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Battery Condition: Normal")
                                .font(.headline)
                                .foregroundColor(.green)
                            
                            Text("Your battery is performing at \(String(format: "%.1f%%", telemetry.healthPercentage)) of its original factory design capacity.")
                                .font(.callout)
                                .foregroundColor(.secondary)
                            
                            HStack(spacing: 12) {
                                Label("\(telemetry.cycleCount) Cycles Used", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Label("1000 Design Rating", systemImage: "checkmark.seal")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                    }
                    .padding(20)
                }
                
                // Deep Hardware Capacity Metrics
                SettingsGroup(title: "Capacity & Energy", icon: "bolt.batteryblock.fill") {
                    VStack(spacing: 10) {
                        DetailInfoRow(title: "Raw Max Capacity", value: "\(telemetry.rawMaxCapacity) mAh")
                        Divider()
                        DetailInfoRow(title: "Design Capacity", value: "\(telemetry.designCapacity) mAh")
                        Divider()
                        DetailInfoRow(title: "Raw Current Charge", value: "\(telemetry.rawCurrentCapacity) mAh")
                        Divider()
                        DetailInfoRow(title: "Hardware Percentage (BMS)", value: "\(telemetry.hardwarePercentage)%")
                        Divider()
                        DetailInfoRow(title: "macOS UI Percentage", value: "\(telemetry.percentage)%")
                    }
                }
                
                // Electrical & Thermal Sensor Telemetry
                SettingsGroup(title: "Electrical & Thermal Sensors", icon: "waveform.path.ecg") {
                    VStack(spacing: 10) {
                        DetailInfoRow(title: "Battery Voltage", value: telemetry.formattedVoltage)
                        Divider()
                        DetailInfoRow(title: "Instant Amperage", value: "\(telemetry.amperageMilliAmps) mA")
                        Divider()
                        DetailInfoRow(title: "Instant Power Draw", value: telemetry.formattedPower)
                        Divider()
                        DetailInfoRow(title: "Cell Temperature", value: String(format: "%.2f °C / %.1f °F", telemetry.temperatureCelsius, telemetry.temperatureCelsius * 9/5 + 32))
                        Divider()
                        DetailInfoRow(title: "Charging Status", value: telemetry.isCharging ? "Charging" : (telemetry.isPluggedIn ? "AC Connected (Idle/Paused)" : "Discharging on Battery"))
                    }
                }
                
                // Power Adapter Info
                SettingsGroup(title: "Power Adapter Telemetry", icon: "powerplug.fill") {
                    VStack(spacing: 10) {
                        DetailInfoRow(title: "Connected", value: telemetry.isPluggedIn ? "Yes" : "No")
                        if telemetry.isPluggedIn {
                            Divider()
                            DetailInfoRow(title: "Adapter Rated Power", value: telemetry.chargerWattage != nil ? "\(telemetry.chargerWattage!) W" : "Detected via USB-PD")
                            Divider()
                            DetailInfoRow(title: "Fully Charged", value: telemetry.isFullyCharged ? "Yes" : "No")
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

struct DetailInfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
                .fontDesign(.monospaced)
                .foregroundColor(.primary)
        }
    }
}
