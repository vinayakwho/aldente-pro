import Foundation

/// Defines the operational charging states of the application
public enum ChargingState: String, Codable, CaseIterable {
    case charging = "Charging"
    case paused = "Paused"
    case sailing = "Sailing"
    case discharging = "Discharging"
    case topUp = "Top Up"
    case heatProtect = "Heat Protection"
    case calibration = "Calibration"
    case unplugged = "Unplugged"
    
    public var iconName: String {
        switch self {
        case .charging: return "bolt.fill"
        case .paused: return "pause.fill"
        case .sailing: return "wind"
        case .discharging: return "arrow.down.to.line"
        case .topUp: return "arrow.up.to.line.compact"
        case .heatProtect: return "flame.fill"
        case .calibration: return "arrow.triangle.2.circlepath"
        case .unplugged: return "battery.100"
        }
    }
    
    public var displayColor: String {
        switch self {
        case .charging: return "green"
        case .paused: return "blue"
        case .sailing: return "cyan"
        case .discharging: return "orange"
        case .topUp: return "purple"
        case .heatProtect: return "red"
        case .calibration: return "yellow"
        case .unplugged: return "gray"
        }
    }
}

/// Telemetry metrics gathered directly from IOKit AppleSmartBattery and SMC
public struct BatteryTelemetry: Codable {
    public var percentage: Int = 0
    public var hardwarePercentage: Int = 0
    public var rawCurrentCapacity: Int = 0
    public var rawMaxCapacity: Int = 0
    public var designCapacity: Int = 0
    public var cycleCount: Int = 0
    public var temperatureCelsius: Double = 0.0
    public var voltageVolts: Double = 0.0
    public var amperageMilliAmps: Int = 0
    public var powerWatts: Double = 0.0
    public var isPluggedIn: Bool = false
    public var isCharging: Bool = false
    public var isFullyCharged: Bool = false
    public var healthPercentage: Double = 100.0
    public var timeToEmptyMinutes: Int? = nil
    public var timeToFullMinutes: Int? = nil
    public var chargerWattage: Int? = nil
    public var lastUpdated: Date = Date()
    
    public init() {}
    
    public var formattedTemperature: String {
        String(format: "%.1f°C", temperatureCelsius)
    }
    
    public var formattedVoltage: String {
        String(format: "%.2f V", voltageVolts)
    }
    
    public var formattedPower: String {
        String(format: "%.1f W", abs(powerWatts))
    }
}

/// Real-time Power Flow Breakdown for the Sankey Diagram
public struct PowerFlowMetrics: Codable {
    public var chargerWatts: Double = 0.0
    public var systemLoadWatts: Double = 0.0
    public var batteryFlowWatts: Double = 0.0 // positive = charging, negative = discharging
    public var isUnderpowered: Bool = false
    
    public init(chargerWatts: Double = 0.0, systemLoadWatts: Double = 0.0, batteryFlowWatts: Double = 0.0, isUnderpowered: Bool = false) {
        self.chargerWatts = chargerWatts
        self.systemLoadWatts = systemLoadWatts
        self.batteryFlowWatts = batteryFlowWatts
        self.isUnderpowered = isUnderpowered
    }
}
