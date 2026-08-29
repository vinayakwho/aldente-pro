import SwiftUI

public struct LiveStatusIcon: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    public var body: some View {
        HStack(spacing: 3) {
            ZStack {
                // Battery outline icon
                Image(systemName: batterySystemImage)
                    .font(.system(size: 14, weight: .medium))
                
                // Badge overlay
                if let badgeIcon = badgeSystemImage {
                    Image(systemName: badgeIcon)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(badgeColor)
                        .offset(x: 0, y: 0)
                }
            }
            
            Text("\(control.currentPercentage)%")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
        }
    }
    
    private var batterySystemImage: String {
        let percent = control.currentPercentage
        if percent >= 95 { return "battery.100" }
        if percent >= 75 { return "battery.75" }
        if percent >= 50 { return "battery.50" }
        if percent >= 25 { return "battery.25" }
        return "battery.0"
    }
    
    private var badgeSystemImage: String? {
        switch control.currentState {
        case .charging:
            return "bolt.fill"
        case .paused:
            return "pause.fill"
        case .sailing:
            return "wind"
        case .discharging:
            return "arrow.down"
        case .topUp:
            return "arrow.up"
        case .heatProtect:
            return "flame.fill"
        case .calibration:
            return "arrow.triangle.2.circlepath"
        case .unplugged:
            return nil
        }
    }
    
    private var badgeColor: Color {
        switch control.currentState {
        case .charging: return .green
        case .paused: return .blue
        case .sailing: return .cyan
        case .discharging: return .orange
        case .topUp: return .purple
        case .heatProtect: return .red
        case .calibration: return .yellow
        case .unplugged: return .secondary
        }
    }
}
