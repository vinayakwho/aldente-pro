import SwiftUI

public struct DashboardView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    private var telemetry: BatteryTelemetry {
        control.monitor.telemetry
    }
    
    public var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Top Hero Card: Battery Status & Quick Dial
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
                    
                    HStack(spacing: 24) {
                        // Big Battery Gauge
                        ZStack {
                            Circle()
                                .stroke(Color.primary.opacity(0.06), lineWidth: 14)
                            Circle()
                                .trim(from: 0.0, to: CGFloat(control.currentPercentage) / 100.0)
                                .stroke(
                                    statusGradient,
                                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                            
                            VStack(spacing: 2) {
                                Text("\(control.currentPercentage)%")
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                Text(control.settings.useHardwarePercentage ? "Hardware SoC" : "macOS SoC")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(width: 130, height: 130)
                        
                        // Status & Control Columns
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                StatusPill(state: control.currentState)
                                Spacer()
                                if telemetry.isPluggedIn {
                                    Label(telemetry.isCharging ? "Charging" : "Plugged In", systemImage: "powerplug.fill")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                } else {
                                    Label("On Battery", systemImage: "battery.100")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            // Charge Limit Quick Bar
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Target Limit:")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Text("\(control.settings.chargeLimit)%")
                                        .font(.headline)
                                        .foregroundColor(.accentColor)
                                }
                                
                                Slider(
                                    value: Binding(
                                        get: { Double(control.settings.chargeLimit) },
                                        set: { control.setChargeLimit(Int($0)) }
                                    ),
                                    in: 20...100,
                                    step: 1
                                )
                            }
                            
                            // Quick Action Buttons
                            HStack(spacing: 10) {
                                Button(action: {
                                    if control.isTopUpActive {
                                        control.cancelTopUp()
                                    } else {
                                        control.activateTopUp()
                                    }
                                }) {
                                    Label(control.isTopUpActive ? "Cancel Top Up" : "Top Up (100%)", systemImage: "arrow.up.to.line.compact")
                                        .font(.caption)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(control.isTopUpActive ? .purple : .accentColor)
                                
                                Button(action: {
                                    control.toggleDischarge()
                                }) {
                                    Label(control.settings.dischargeActive ? "Stop Discharge" : "Discharge", systemImage: "arrow.down.to.line")
                                        .font(.caption)
                                }
                                .buttonStyle(.bordered)
                                .tint(control.settings.dischargeActive ? .orange : .primary)
                            }
                        }
                    }
                    .padding(20)
                }
                
                // Real-time Power Flow Sankey Visualization
                PowerFlowView(control: control)
                
                // Key Health & Hardware Telemetry Cards Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    StatCard(
                        title: "Battery Health",
                        value: String(format: "%.1f%%", telemetry.healthPercentage),
                        subtitle: "\(telemetry.cycleCount) Cycles",
                        icon: "heart.fill",
                        color: .green
                    )
                    
                    StatCard(
                        title: "Battery Temp",
                        value: telemetry.formattedTemperature,
                        subtitle: telemetry.temperatureCelsius > 35.0 ? "High Temperature" : "Optimal",
                        icon: "thermometer.medium",
                        color: telemetry.temperatureCelsius > 35.0 ? .red : .orange
                    )
                    
                    StatCard(
                        title: "Power In/Out",
                        value: telemetry.formattedPower,
                        subtitle: telemetry.formattedVoltage,
                        icon: "bolt.fill",
                        color: .yellow
                    )
                }
                
                // Pro Features Banner / Status Summary
                VStack(alignment: .leading, spacing: 12) {
                    Text("Active Protection Features")
                        .font(.headline)
                    
                    HStack(spacing: 12) {
                        FeatureStatusBadge(
                            title: "Heat Protection",
                            isActive: control.settings.heatProtectionEnabled,
                            activeText: "Active (\(Int(control.settings.maxTemperature))°C)",
                            icon: "flame.fill"
                        )
                        FeatureStatusBadge(
                            title: "Sailing Mode",
                            isActive: control.settings.sailingModeEnabled,
                            activeText: "Active (\(control.settings.sailingInterval)% delta)",
                            icon: "wind"
                        )
                        FeatureStatusBadge(
                            title: "Auto Discharge",
                            isActive: control.settings.automaticDischarge,
                            activeText: "Enabled",
                            icon: "arrow.down.to.line"
                        )
                        FeatureStatusBadge(
                            title: "MagSafe LED",
                            isActive: control.settings.magSafeControlEnabled,
                            activeText: control.settings.magSafeLEDMode.rawValue,
                            icon: "lightbulb.fill"
                        )
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(nsColor: .controlBackgroundColor))
                .cornerRadius(12)
            }
            .padding(20)
        }
    }
    
    private var statusGradient: AngularGradient {
        switch control.currentState {
        case .charging:
            return AngularGradient(colors: [.green, .teal], center: .center)
        case .paused:
            return AngularGradient(colors: [.blue, .cyan], center: .center)
        case .sailing:
            return AngularGradient(colors: [.cyan, .blue], center: .center)
        case .discharging:
            return AngularGradient(colors: [.orange, .red], center: .center)
        case .topUp:
            return AngularGradient(colors: [.purple, .indigo], center: .center)
        case .heatProtect:
            return AngularGradient(colors: [.red, .orange], center: .center)
        case .calibration:
            return AngularGradient(colors: [.yellow, .green], center: .center)
        case .unplugged:
            return AngularGradient(colors: [.gray, .secondary], center: .center)
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Spacer()
            }
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}

struct FeatureStatusBadge: View {
    let title: String
    let isActive: Bool
    let activeText: String
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .foregroundColor(isActive ? .accentColor : .secondary)
            
            Text(isActive ? activeText : "Disabled")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isActive ? Color.accentColor.opacity(0.1) : Color.primary.opacity(0.03))
        .cornerRadius(8)
    }
}
