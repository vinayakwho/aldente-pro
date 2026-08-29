import SwiftUI

public enum NavigationTab: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case charge = "Charge Settings"
    case heat = "Heat Protection"
    case magSafe = "MagSafe LED"
    case calibration = "Calibration"
    case stats = "Battery Stats"
    case schedule = "Schedule"
    case shortcuts = "Shortcuts & CLI"
    case general = "General"
    
    public var id: String { rawValue }
    
    public var iconName: String {
        switch self {
        case .dashboard: return "gauge.with.needle.fill"
        case .charge: return "slider.horizontal.3"
        case .heat: return "flame.fill"
        case .magSafe: return "lightbulb.fill"
        case .calibration: return "arrow.triangle.2.circlepath"
        case .stats: return "chart.bar.xaxis"
        case .schedule: return "calendar.badge.clock"
        case .shortcuts: return "terminal.fill"
        case .general: return "gearshape.fill"
        }
    }
}

public struct MainAppView: View {
    @ObservedObject var control: BatteryControlManager = .shared
    @State private var selectedTab: NavigationTab = .dashboard
    
    public init() {}
    
    public var body: some View {
        NavigationSplitView {
            List(NavigationTab.allCases, selection: $selectedTab) { tab in
                NavigationLink(value: tab) {
                    Label(tab.rawValue, systemImage: tab.iconName)
                        .font(.system(size: 13, weight: .medium))
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
            
            // Sidebar Footer Telemetry
            VStack(alignment: .leading, spacing: 6) {
                Divider()
                HStack {
                    ZStack {
                        Circle()
                            .fill(control.currentState == .charging ? Color.green.opacity(0.2) : Color.blue.opacity(0.2))
                            .frame(width: 24, height: 24)
                        Image(systemName: control.currentState.iconName)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(control.currentState == .charging ? .green : .blue)
                    }
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(control.currentPercentage)% • \(control.currentState.rawValue)")
                            .font(.system(size: 11, weight: .semibold))
                        Text(control.monitor.telemetry.formattedTemperature)
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 8)
            }
        } detail: {
            Group {
                switch selectedTab {
                case .dashboard:
                    DashboardView(control: control)
                case .charge:
                    ChargeSettingsView(control: control)
                case .heat:
                    HeatProtectionView(control: control)
                case .magSafe:
                    MagSafeSettingsView(control: control)
                case .calibration:
                    CalibrationView(control: control)
                case .stats:
                    BatteryStatsView(control: control)
                case .schedule:
                    ScheduleView()
                case .shortcuts:
                    ShortcutsView(control: control)
                case .general:
                    GeneralSettingsView(control: control)
                }
            }
            .navigationTitle(selectedTab.rawValue)
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    HStack(spacing: 8) {
                        StatusPill(state: control.currentState)
                        
                        Text("\(control.currentPercentage)%")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                    }
                }
            }
        }
        .frame(minWidth: 850, minHeight: 580)
    }
}
