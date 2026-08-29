import SwiftUI

public struct MenuBarView: View {
    @ObservedObject var control: BatteryControlManager
    var openDashboardAction: () -> Void
    
    public init(control: BatteryControlManager = .shared, openDashboardAction: @escaping () -> Void = {}) {
        self.control = control
        self.openDashboardAction = openDashboardAction
    }
    
    private var telemetry: BatteryTelemetry {
        control.monitor.telemetry
    }
    
    public var body: some View {
        VStack(spacing: 12) {
            // Header Bar
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.shield.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.accentColor)
                    Text("AlDente Pro")
                        .font(.headline)
                        .fontWeight(.bold)
                }
                
                Spacer()
                
                StatusPill(state: control.currentState)
                
                Button(action: openDashboardAction) {
                    Image(systemName: "macwindow")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.accentColor)
                }
                .buttonStyle(.plain)
                .help("Open Full Dashboard Window")
            }
            
            Divider()
            
            // Battery Level & Health Summary
            HStack(spacing: 16) {
                // Ring Progress
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.15), lineWidth: 7)
                    Circle()
                        .trim(from: 0.0, to: CGFloat(control.currentPercentage) / 100.0)
                        .stroke(
                            statusGradient,
                            style: StrokeStyle(lineWidth: 7, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    
                    VStack(spacing: 0) {
                        Text("\(control.currentPercentage)%")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        Text(control.settings.useHardwarePercentage ? "Hardware" : "macOS")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(width: 68, height: 68)
                
                // Telemetry Quick Stats
                VStack(alignment: .leading, spacing: 4) {
                    MetricRow(
                        icon: "thermometer.medium",
                        label: "Temp",
                        value: telemetry.formattedTemperature,
                        color: telemetry.temperatureCelsius > 35.0 ? .red : .orange
                    )
                    MetricRow(
                        icon: "bolt.fill",
                        label: "Power",
                        value: telemetry.formattedPower,
                        color: .yellow
                    )
                    MetricRow(
                        icon: "heart.fill",
                        label: "Health",
                        value: String(format: "%.0f%% (%d c.)", telemetry.healthPercentage, telemetry.cycleCount),
                        color: .green
                    )
                }
            }
            
            // Charge Limit Slider
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Charge Limit")
                        .font(.caption)
                        .fontWeight(.semibold)
                    Spacer()
                    Text("\(control.settings.chargeLimit)%")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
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
                .accentColor(.accentColor)
                
                if control.settings.sailingModeEnabled {
                    let lower = max(20, control.settings.chargeLimit - control.settings.sailingInterval)
                    Text("Sailing Range: \(lower)% – \(control.settings.chargeLimit)%")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.cyan)
                }
            }
            
            // Quick Action Buttons
            HStack(spacing: 6) {
                Button(action: {
                    if control.isTopUpActive {
                        control.cancelTopUp()
                    } else {
                        control.activateTopUp()
                    }
                }) {
                    QuickActionButton(
                        title: control.isTopUpActive ? "Topping Up" : "Top Up",
                        icon: "arrow.up.to.line.compact",
                        isActive: control.isTopUpActive,
                        activeColor: .purple
                    )
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    control.toggleDischarge()
                }) {
                    QuickActionButton(
                        title: control.settings.dischargeActive ? "Discharging" : "Discharge",
                        icon: "arrow.down.to.line",
                        isActive: control.settings.dischargeActive,
                        activeColor: .orange
                    )
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    if control.currentState == .paused {
                        control.setChargeLimit(100)
                    } else {
                        control.setChargeLimit(control.currentPercentage)
                    }
                }) {
                    QuickActionButton(
                        title: control.currentState == .paused ? "Resume" : "Pause",
                        icon: control.currentState == .paused ? "play.fill" : "pause.fill",
                        isActive: control.currentState == .paused,
                        activeColor: .blue
                    )
                }
                .buttonStyle(.plain)
            }
            
            // Heat Throttle Alert
            if control.isHeatThrottled {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(.red)
                        .font(.caption)
                    Text("Heat Protection Active (\(control.heatThrottleCooldownRemaining / 60)m \(control.heatThrottleCooldownRemaining % 60)s)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.red)
                    Spacer()
                }
                .padding(6)
                .background(Color.red.opacity(0.12))
                .cornerRadius(6)
            }
            
            Divider()
            
            // Main Dashboard Action Button
            Button(action: openDashboardAction) {
                HStack {
                    Image(systemName: "gauge.with.needle.fill")
                    Text("Open AlDente Dashboard...")
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                }
                .padding(.vertical, 4)
                .foregroundColor(.accentColor)
            }
            .buttonStyle(.plain)
            
            // Footer
            HStack {
                Text("v1.28 Native")
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button("Quit AlDente") {
                    NSApplication.shared.terminate(nil)
                }
                .font(.caption)
                .buttonStyle(.plain)
                .foregroundColor(.secondary)
            }
        }
        .padding(14)
        .frame(width: 320)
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
