import SwiftUI

public struct ShortcutsView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Group
                SettingsGroup(title: "Apple Shortcuts & CLI Integration", icon: "arrow.triangle.swap", badge: "Automation") {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("AlDente Pro exposes a comprehensive set of automated actions and triggers for macOS Shortcuts, Terminal scripts, and custom cron workflows via the companion CLI tool `aldentectl`.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                    }
                }
                
                // CLI & Shortcuts Actions Reference Table
                SettingsGroup(title: "Available Commands & Shortcuts", icon: "terminal.fill") {
                    VStack(alignment: .leading, spacing: 12) {
                        CommandRow(
                            name: "Get Battery Percentage",
                            cliExample: "aldentectl get-percentage",
                            description: "Returns true BMS hardware percentage or smoothed macOS percentage based on your settings."
                        )
                        Divider()
                        CommandRow(
                            name: "Get State",
                            cliExample: "aldentectl get-state",
                            description: "Returns one of: Charging, Paused, Sailing, Discharging, TopUp, HeatProtect, Calibration, Unplugged."
                        )
                        Divider()
                        CommandRow(
                            name: "Get Temperature",
                            cliExample: "aldentectl get-temperature",
                            description: "Returns live MacBook battery cell temperature in °C."
                        )
                        Divider()
                        CommandRow(
                            name: "Set Charge Limit",
                            cliExample: "aldentectl set-limit 80",
                            description: "Sets target battery percentage. If above, stops charging; if below, resumes charging."
                        )
                        Divider()
                        CommandRow(
                            name: "Start Discharge",
                            cliExample: "aldentectl discharge 75",
                            description: "Forces discharge while plugged in down to target limit."
                        )
                        Divider()
                        CommandRow(
                            name: "Top Up (100%)",
                            cliExample: "aldentectl top-up",
                            description: "Charges to 100% once, resetting automatically when unplugged."
                        )
                        Divider()
                        CommandRow(
                            name: "Start Calibration Mode",
                            cliExample: "aldentectl calibrate start",
                            description: "Begins the automated 6-step calibration cycle."
                        )
                        Divider()
                        CommandRow(
                            name: "Set MagSafe LED",
                            cliExample: "aldentectl set-magsafe green",
                            description: "Controls MagSafe hardware LED: green, orange, blink, or off."
                        )
                    }
                }
            }
            .padding(20)
        }
    }
}

struct CommandRow: View {
    let name: String
    let cliExample: String
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.subheadline)
                .fontWeight(.semibold)
            
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack {
                Text(cliExample)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.04))
                    .cornerRadius(6)
                
                Spacer()
                
                Button(action: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(cliExample, forType: .string)
                }) {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .help("Copy command to clipboard")
            }
        }
    }
}
