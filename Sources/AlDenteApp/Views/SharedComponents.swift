import SwiftUI

public struct StatusPill: View {
    public let state: ChargingState
    
    public init(state: ChargingState) {
        self.state = state
    }
    
    public var body: some View {
        HStack(spacing: 4) {
            Image(systemName: state.iconName)
                .font(.system(size: 10, weight: .bold))
            Text(state.rawValue)
                .font(.system(size: 11, weight: .semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(pillBackgroundColor)
        .foregroundColor(pillForegroundColor)
        .cornerRadius(12)
    }
    
    private var pillBackgroundColor: Color {
        switch state {
        case .charging: return .green.opacity(0.15)
        case .paused: return .blue.opacity(0.15)
        case .sailing: return .cyan.opacity(0.15)
        case .discharging: return .orange.opacity(0.15)
        case .topUp: return .purple.opacity(0.15)
        case .heatProtect: return .red.opacity(0.15)
        case .calibration: return .yellow.opacity(0.15)
        case .unplugged: return .gray.opacity(0.15)
        }
    }
    
    private var pillForegroundColor: Color {
        switch state {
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

public struct MetricRow: View {
    public let icon: String
    public let label: String
    public let value: String
    public let color: Color
    
    public init(icon: String, label: String, value: String, color: Color) {
        self.icon = icon
        self.label = label
        self.value = value
        self.color = color
    }
    
    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(color)
                .frame(width: 14)
            Text(label + ":")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(.primary)
        }
    }
}

public struct QuickActionButton: View {
    public let title: String
    public let icon: String
    public let isActive: Bool
    public let activeColor: Color
    
    public init(title: String, icon: String, isActive: Bool, activeColor: Color) {
        self.title = title
        self.icon = icon
        self.isActive = isActive
        self.activeColor = activeColor
    }
    
    public var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
            Text(title)
                .font(.system(size: 10, weight: .medium))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(isActive ? activeColor.opacity(0.2) : Color.primary.opacity(0.05))
        .foregroundColor(isActive ? activeColor : .primary)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isActive ? activeColor : Color.clear, lineWidth: 1.5)
        )
        .cornerRadius(8)
    }
}
