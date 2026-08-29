import SwiftUI
import AppKit

public struct GeneralSettingsView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Background & Startup
                SettingsGroup(title: "Startup & Background Operation", icon: "arrow.clockwise.circle.fill", badge: "Recommended") {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: Binding(
                            get: { control.settings.launchAtLogin },
                            set: {
                                control.settings.launchAtLogin = $0
                                control.settings.saveSettings()
                                LaunchAtLoginManager.shared.setLaunchAtLogin(enabled: $0)
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Launch at Login and MacBook Startup")
                                    .font(.headline)
                                Text("Automatically starts AlDente Pro in the background whenever your Mac boots or you log in, so battery protection is always active.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        Toggle(isOn: Binding(
                            get: { control.settings.showInDock },
                            set: {
                                control.settings.showInDock = $0
                                control.settings.saveSettings()
                                (NSApp.delegate as? AppDelegate)?.updateActivationPolicy(showInDock: $0)
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Show App Icon in Dock")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("When disabled, AlDente Pro hides from the Dock and runs silently in the top menu bar only.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Section 2: Hardware Battery Percentage
                SettingsGroup(title: "Battery Percentage Mode", icon: "gauge.with.needle", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { control.settings.useHardwarePercentage },
                            set: {
                                control.settings.useHardwarePercentage = $0
                                control.settings.saveSettings()
                                control.evaluateControlLoop()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Use True Hardware Battery Percentage")
                                    .font(.headline)
                                Text("Reads direct BMS hardware register values instead of the smoothed macOS UI percentage (typically differs by 2–7%). All limits and features will operate on raw hardware values.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Section 3: App Interface & Visibility
                SettingsGroup(title: "Interface & Appearance", icon: "macwindow") {
                    VStack(alignment: .leading, spacing: 12) {
                        Toggle(isOn: Binding(
                            get: { control.settings.showInMenuBar },
                            set: {
                                control.settings.showInMenuBar = $0
                                control.settings.saveSettings()
                            }
                        )) {
                            Text("Show AlDente in Menu Bar")
                        }
                        
                        Divider()
                        
                        Toggle(isOn: Binding(
                            get: { control.settings.showPowerFlowInPopover },
                            set: {
                                control.settings.showPowerFlowInPopover = $0
                                control.settings.saveSettings()
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Show Power Flow Diagram in Menu Bar Popover")
                                    .font(.subheadline)
                                Text("Renders the animated energy Sankey flow directly inside the quick menu popover.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                
                // Section 4: About & Version
                SettingsGroup(title: "About AlDente Pro", icon: "info.circle") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "bolt.shield.fill")
                                .font(.system(size: 32))
                                .foregroundColor(.accentColor)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("AlDente Pro for Mac")
                                    .font(.headline)
                                Text("Version 1.28 (Apple Silicon & Intel Native)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        Divider()
                        
                        Text("Designed to extend MacBook lithium-ion battery lifespan and optimize thermal and charge cycles.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(20)
        }
    }
}
