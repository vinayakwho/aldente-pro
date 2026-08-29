import SwiftUI

public struct PowerFlowView: View {
    @ObservedObject var control: BatteryControlManager
    @State private var phase: CGFloat = 0.0
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    private var telemetry: BatteryTelemetry {
        control.monitor.telemetry
    }
    
    private var powerFlow: PowerFlowMetrics {
        control.monitor.powerFlow
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Power Flow", systemImage: "bolt.horizontal.fill")
                    .font(.headline)
                    .foregroundColor(.primary)
                Spacer()
                if powerFlow.isUnderpowered {
                    Label("Underpowered Charger", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.yellow.opacity(0.15))
                        .cornerRadius(6)
                }
            }
            
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(nsColor: .controlBackgroundColor))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                    )
                
                HStack(spacing: 0) {
                    // LEFT COLUMN: Sources
                    VStack(spacing: 16) {
                        if telemetry.isPluggedIn {
                            PowerNodeView(
                                title: "Power Adapter",
                                subtitle: String(format: "%.1f W", powerFlow.chargerWatts),
                                icon: "powerplug.fill",
                                color: .green
                            )
                        }
                        
                        if !telemetry.isPluggedIn || powerFlow.batteryFlowWatts < -0.2 {
                            PowerNodeView(
                                title: "Battery Source",
                                subtitle: String(format: "%.1f W", abs(powerFlow.batteryFlowWatts)),
                                icon: "battery.100.bolt",
                                color: .orange
                            )
                        }
                    }
                    .frame(width: 140)
                    
                    // CENTER: Dynamic Animated Energy Streams
                    GeometryReader { geo in
                        SankeyCanvas(
                            powerFlow: powerFlow,
                            isPluggedIn: telemetry.isPluggedIn,
                            phase: phase,
                            size: geo.size
                        )
                    }
                    .frame(height: 120)
                    
                    // RIGHT COLUMN: Destinations
                    VStack(spacing: 16) {
                        PowerNodeView(
                            title: "MacBook System",
                            subtitle: String(format: "%.1f W", powerFlow.systemLoadWatts),
                            icon: "laptopcomputer",
                            color: .blue
                        )
                        
                        if telemetry.isPluggedIn && powerFlow.batteryFlowWatts > 0.2 {
                            PowerNodeView(
                                title: "Battery Charging",
                                subtitle: String(format: "+%.1f W", powerFlow.batteryFlowWatts),
                                icon: "battery.100",
                                color: .teal
                            )
                        }
                    }
                    .frame(width: 140)
                }
                .padding(16)
            }
            .frame(height: 140)
        }
        .onAppear {
            withAnimation(.linear(duration: 2.0).repeatForever(autoreverses: false)) {
                phase = 20.0
            }
        }
    }
}

struct PowerNodeView: View {
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(color)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Color.primary.opacity(0.03))
        .cornerRadius(8)
    }
}

struct SankeyCanvas: View {
    let powerFlow: PowerFlowMetrics
    let isPluggedIn: Bool
    let phase: CGFloat
    let size: CGSize
    
    var body: some View {
        Canvas { context, size in
            let midX = size.width / 2.0
            let startPoint = CGPoint(x: 0, y: size.height * 0.3)
            let endPointSystem = CGPoint(x: size.width, y: size.height * 0.3)
            let endPointBattery = CGPoint(x: size.width, y: size.height * 0.7)
            
            // Flow line from Charger to MacBook System
            if isPluggedIn {
                var path = Path()
                path.move(to: startPoint)
                path.addCurve(
                    to: endPointSystem,
                    control1: CGPoint(x: midX, y: startPoint.y),
                    control2: CGPoint(x: midX, y: endPointSystem.y)
                )
                
                context.stroke(
                    path,
                    with: .color(.blue.opacity(0.6)),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4], dashPhase: phase)
                )
                
                // If actively charging battery
                if powerFlow.batteryFlowWatts > 0.2 {
                    var battPath = Path()
                    battPath.move(to: startPoint)
                    battPath.addCurve(
                        to: endPointBattery,
                        control1: CGPoint(x: midX, y: startPoint.y),
                        control2: CGPoint(x: midX, y: endPointBattery.y)
                    )
                    
                    context.stroke(
                        battPath,
                        with: .color(.teal.opacity(0.7)),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4], dashPhase: phase)
                    )
                }
            } else {
                // Battery discharging to MacBook
                let battStart = CGPoint(x: 0, y: size.height * 0.5)
                let battEnd = CGPoint(x: size.width, y: size.height * 0.5)
                var path = Path()
                path.move(to: battStart)
                path.addLine(to: battEnd)
                context.stroke(
                    path,
                    with: .color(.orange.opacity(0.7)),
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [6, 4], dashPhase: phase)
                )
            }
        }
    }
}
