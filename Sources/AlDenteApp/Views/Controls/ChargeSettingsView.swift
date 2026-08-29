import SwiftUI

public struct ChargeSettingsView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Charge Limiter
                SettingsGroup(title: "Charge Limiter", icon: "slider.horizontal.3", badge: "Core Feature") {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Limit charging percentage to prevent high voltage wear on battery chemistry. 50%–80% is the scientifically recommended sweet spot for maximum battery longevity.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        HStack(spacing: 16) {
                            Slider(
                                value: Binding(
                                    get: { Double(control.settings.chargeLimit) },
                                    set: { control.setChargeLimit(Int($0)) }
                                ),
                                in: 20...100,
                                step: 1
                            )
                            
                            HStack {
                                TextField("", value: Binding(
                                    get: { control.settings.chargeLimit },
                                    set: { control.setChargeLimit($0) }
                                ), formatter: NumberFormatter())
                                .frame(width: 44)
                                .multilineTextAlignment(.center)
                                .textFieldStyle(.roundedBorder)
                                
                                Text("%")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                            }
                        }
                    }
                }
                
                // Section 2: Automatic Discharge & Discharge (Free & Pro)
                SettingsGroup(title: "Discharge & Automatic Discharge", icon: "arrow.down.to.line", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: Binding(
                            get: { control.settings.automaticDischarge },
                            set: {
                                control.settings.automaticDischarge = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Automatic Discharge")
                                    .font(.headline)
                                Text("Automatically discharge your MacBook while plugged in whenever the set Charge Limit is lower than the current battery level.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Manual Discharge")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Simulates unplugging your MacBook to draw power directly from battery.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button(action: {
                                control.toggleDischarge()
                            }) {
                                Text(control.settings.dischargeActive ? "Stop Discharging" : "Start Discharge")
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(control.settings.dischargeActive ? .orange : .accentColor)
                        }
                    }
                }
                
                // Section 3: Sailing Mode (Pro Feature)
                SettingsGroup(title: "Sailing Mode", icon: "wind", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { control.settings.sailingModeEnabled },
                            set: {
                                control.settings.sailingModeEnabled = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Enable Sailing Mode")
                                    .font(.headline)
                                Text("Prevents constant micro-charging cycles. Once limit is reached, charging is paused until the battery falls by the sailing interval.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if control.settings.sailingModeEnabled {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Sailing Interval:")
                                        .font(.subheadline)
                                    Spacer()
                                    let lower = max(20, control.settings.chargeLimit - control.settings.sailingInterval)
                                    Text("\(control.settings.sailingInterval)% (Range: \(lower)% – \(control.settings.chargeLimit)%)")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundColor(.cyan)
                                }
                                
                                Slider(
                                    value: Binding(
                                        get: { Double(control.settings.sailingInterval) },
                                        set: {
                                            control.settings.sailingInterval = Int($0)
                                            control.settings.saveSettings()
                                            control.evaluateControlLoop()
                                        }
                                    ),
                                    in: 1...15,
                                    step: 1
                                )
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                
                // Section 4: Sleep & Power Protection
                SettingsGroup(title: "Sleep & Lifecycle Protection", icon: "moon.stars.fill", badge: "System") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { control.settings.disableSleepUntilLimit },
                            set: {
                                control.settings.disableSleepUntilLimit = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Disable Sleep until Charge Limit")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Keeps your MacBook awake with display off when the lid is closed until the target charge limit is reached.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        Toggle(isOn: Binding(
                            get: { control.settings.stopChargingWhenSleeping },
                            set: {
                                control.settings.stopChargingWhenSleeping = $0
                                control.settings.saveSettings()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Stop Charging when Sleeping")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Pauses charging right before your MacBook goes to sleep to prevent it from creeping to 100%.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        Toggle(isOn: Binding(
                            get: { control.settings.stopChargingWhenAppClosed },
                            set: {
                                control.settings.stopChargingWhenAppClosed = $0
                                control.settings.saveSettings()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Stop Charging when App Closed (Fast User Switching)")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Persists the SMC charge limit state across user switching and app restarts on Apple Silicon.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

struct SettingsGroup<Content: View>: View {
    let title: String
    let icon: String
    let badge: String?
    let content: Content
    
    init(title: String, icon: String, badge: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.badge = badge
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.headline)
                Spacer()
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.accentColor.opacity(0.12))
                        .foregroundColor(.accentColor)
                        .cornerRadius(6)
                }
            }
            
            content
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(12)
    }
}
