import SwiftUI

public struct MagSafeSettingsView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Main MagSafe LED Configuration
                SettingsGroup(title: "MagSafe LED Control", icon: "lightbulb.fill", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: Binding(
                            get: { control.settings.magSafeControlEnabled },
                            set: {
                                control.settings.magSafeControlEnabled = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Control MagSafe LED")
                                    .font(.headline)
                                Text("Dynamically control the hardware LED on your MagSafe charging connector to reflect battery management state.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if control.settings.magSafeControlEnabled {
                            Divider()
                            
                            VStack(alignment: .leading, spacing: 8) {
                                Text("LED Behavior Mode:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                
                                Picker("", selection: Binding(
                                    get: { control.settings.magSafeLEDMode },
                                    set: {
                                        control.settings.magSafeLEDMode = $0
                                        control.settings.saveSettings()
                                        control.evaluateControlLoop()
                                    }
                                )) {
                                    ForEach(MagSafeLEDMode.allCases, id: \.self) { mode in
                                        Text(mode.rawValue).tag(mode)
                                    }
                                }
                                .pickerStyle(.radioGroup)
                            }
                        }
                    }
                }
                
                // Hardware LED State Legend Card
                SettingsGroup(title: "LED State Indications", icon: "circle.grid.2x2.fill") {
                    VStack(alignment: .leading, spacing: 10) {
                        MagSafeStateRow(color: .green, state: "Solid Green", description: "Charge Limit reached (powering from AC), Top Up complete, or Calibration finished.")
                        Divider()
                        MagSafeStateRow(color: .orange, state: "Solid Orange", description: "Actively charging or paused due to Heat Protection.")
                        Divider()
                        MagSafeStateRow(color: .orange, state: "Blinking Orange", description: "MacBook is actively discharging while connected to charger (MagSafe 3).")
                        Divider()
                        MagSafeStateRow(color: .secondary, state: "Off", description: "Charger disconnected or 'Always Off' mode enabled.")
                    }
                }
                
                // Supported Hardware
                SettingsGroup(title: "Hardware Compatibility", icon: "laptopcomputer") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("• MagSafe 3: MacBook Pro (14\" & 16\" Apple Silicon 2021+), MacBook Air (M2 2022+)")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        Text("• MagSafe 2: MacBook Pro (Retina 2013–2015), MacBook Air (2013–2017)")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(20)
        }
    }
}

struct MagSafeStateRow: View {
    let color: Color
    let state: String
    let description: String
    
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 14, height: 14)
                .shadow(color: color.opacity(0.6), radius: 4, x: 0, y: 0)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(state)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
    }
}
