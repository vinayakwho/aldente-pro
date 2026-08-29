import SwiftUI
import AppKit

@main
public struct AlDenteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var control = BatteryControlManager.shared
    
    public init() {}
    
    public var body: some Scene {
        // Menu Bar Extra Item
        MenuBarExtra {
            MenuBarView(control: control) {
                WindowManager.shared.showDashboard()
            }
        } label: {
            LiveStatusIcon(control: control)
        }
        .menuBarExtraStyle(.window)
        
        // Window scene commands
        Settings {
            GeneralSettingsView(control: control)
                .frame(width: 500, height: 400)
        }
    }
}
