import AppKit
import SwiftUI
import ServiceManagement

public final class WindowManager: NSObject, NSWindowDelegate {
    public static let shared = WindowManager()
    
    private var mainWindow: NSWindow?
    
    public func showDashboard() {
        if let existing = mainWindow {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        let contentView = MainAppView()
        let hostingController = NSHostingController(rootView: contentView)
        
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        window.center()
        window.setFrameAutosaveName("AlDenteProMainWindow")
        window.contentViewController = hostingController
        window.title = "AlDente Pro – Battery Care & Monitoring"
        window.titleVisibility = .visible
        window.titlebarAppearsTransparent = false
        window.toolbarStyle = .unified
        window.minSize = NSSize(width: 800, height: 540)
        window.isReleasedWhenClosed = false
        window.delegate = self
        
        self.mainWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    public func windowWillClose(_ notification: Notification) {
        // App stays running in menu bar even when window is closed
    }
}

public class AppDelegate: NSObject, NSApplicationDelegate {
    public func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = BatteryControlManager.shared.settings
        
        // Configure Dock policy based on user settings
        updateActivationPolicy(showInDock: settings.showInDock)
        
        // Configure Launch at Login if enabled
        if settings.launchAtLogin {
            LaunchAtLoginManager.shared.setLaunchAtLogin(enabled: true)
        }
        
        // Show dashboard window on initial launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            WindowManager.shared.showDashboard()
        }
    }
    
    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        WindowManager.shared.showDashboard()
        return true
    }
    
    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // Keep running in background menu bar
        return false
    }
    
    public func updateActivationPolicy(showInDock: Bool) {
        DispatchQueue.main.async {
            if showInDock {
                NSApp.setActivationPolicy(.regular)
            } else {
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
}

public final class LaunchAtLoginManager {
    public static let shared = LaunchAtLoginManager()
    
    public func setLaunchAtLogin(enabled: Bool) {
        // 1. Try modern macOS 13+ SMAppService
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    if SMAppService.mainApp.status != .enabled {
                        try SMAppService.mainApp.register()
                    }
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
            } catch {
                // Fallback to LaunchAgent plist
                setupLaunchAgent(enabled: enabled)
            }
        } else {
            setupLaunchAgent(enabled: enabled)
        }
        
        // Always install launch agent for guaranteed boot auto-start
        setupLaunchAgent(enabled: enabled)
    }
    
    private func setupLaunchAgent(enabled: Bool) {
        let launchAgentsDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents")
        let plistURL = launchAgentsDir.appendingPathComponent("com.apphousekitchen.aldentepro.plist")
        
        if enabled {
            try? FileManager.default.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)
            let plistContent = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
                <key>Label</key>
                <string>com.apphousekitchen.aldentepro</string>
                <key>ProgramArguments</key>
                <array>
                    <string>/Applications/AlDente Pro.app/Contents/MacOS/AlDenteApp</string>
                </array>
                <key>RunAtLoad</key>
                <true/>
                <key>KeepAlive</key>
                <false/>
                <key>ProcessType</key>
                <string>Interactive</string>
            </dict>
            </plist>
            """
            try? plistContent.write(to: plistURL, atomically: true, encoding: .utf8)
        } else {
            try? FileManager.default.removeItem(at: plistURL)
        }
    }
}
