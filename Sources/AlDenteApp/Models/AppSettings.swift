import Foundation

public enum MagSafeLEDMode: String, Codable, CaseIterable {
    case automatic = "Automatic"
    case blinkDischarge = "Blink Orange During Discharge"
    case alwaysOff = "Always Off"
    case forceGreen = "Force Green"
    case forceOrange = "Force Orange"
}

public final class AppSettings: ObservableObject, Codable {
    @Published public var chargeLimit: Int = 80
    @Published public var useHardwarePercentage: Bool = false // Defaults to standard macOS UI %
    
    // Pro features
    @Published public var dischargeActive: Bool = false
    @Published public var automaticDischarge: Bool = false
    
    @Published public var heatProtectionEnabled: Bool = true
    @Published public var maxTemperature: Double = 35.0
    @Published public var heatHysteresisMinutes: Int = 5
    
    @Published public var sailingModeEnabled: Bool = false
    @Published public var sailingInterval: Int = 5 // e.g. 5% below chargeLimit
    
    @Published public var stopChargingWhenSleeping: Bool = true
    @Published public var stopChargingWhenAppClosed: Bool = true
    @Published public var disableSleepUntilLimit: Bool = false
    
    @Published public var magSafeControlEnabled: Bool = true
    @Published public var magSafeLEDMode: MagSafeLEDMode = .automatic
    
    @Published public var launchAtLogin: Bool = true
    @Published public var showInMenuBar: Bool = true
    @Published public var showInDock: Bool = true
    @Published public var showPowerFlowInPopover: Bool = true
    
    private enum CodingKeys: String, CodingKey {
        case chargeLimit
        case useHardwarePercentage
        case dischargeActive
        case automaticDischarge
        case heatProtectionEnabled
        case maxTemperature
        case heatHysteresisMinutes
        case sailingModeEnabled
        case sailingInterval
        case stopChargingWhenSleeping
        case stopChargingWhenAppClosed
        case disableSleepUntilLimit
        case magSafeControlEnabled
        case magSafeLEDMode
        case launchAtLogin
        case showInMenuBar
        case showInDock
        case showPowerFlowInPopover
    }
    
    public init() {
        loadSettings()
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(chargeLimit, forKey: .chargeLimit)
        try container.encode(useHardwarePercentage, forKey: .useHardwarePercentage)
        try container.encode(dischargeActive, forKey: .dischargeActive)
        try container.encode(automaticDischarge, forKey: .automaticDischarge)
        try container.encode(heatProtectionEnabled, forKey: .heatProtectionEnabled)
        try container.encode(maxTemperature, forKey: .maxTemperature)
        try container.encode(heatHysteresisMinutes, forKey: .heatHysteresisMinutes)
        try container.encode(sailingModeEnabled, forKey: .sailingModeEnabled)
        try container.encode(sailingInterval, forKey: .sailingInterval)
        try container.encode(stopChargingWhenSleeping, forKey: .stopChargingWhenSleeping)
        try container.encode(stopChargingWhenAppClosed, forKey: .stopChargingWhenAppClosed)
        try container.encode(disableSleepUntilLimit, forKey: .disableSleepUntilLimit)
        try container.encode(magSafeControlEnabled, forKey: .magSafeControlEnabled)
        try container.encode(magSafeLEDMode, forKey: .magSafeLEDMode)
        try container.encode(launchAtLogin, forKey: .launchAtLogin)
        try container.encode(showInMenuBar, forKey: .showInMenuBar)
        try container.encode(showInDock, forKey: .showInDock)
        try container.encode(showPowerFlowInPopover, forKey: .showPowerFlowInPopover)
    }
    
    public required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.chargeLimit = try container.decodeIfPresent(Int.self, forKey: .chargeLimit) ?? 80
        self.useHardwarePercentage = try container.decodeIfPresent(Bool.self, forKey: .useHardwarePercentage) ?? false
        self.dischargeActive = try container.decodeIfPresent(Bool.self, forKey: .dischargeActive) ?? false
        self.automaticDischarge = try container.decodeIfPresent(Bool.self, forKey: .automaticDischarge) ?? false
        self.heatProtectionEnabled = try container.decodeIfPresent(Bool.self, forKey: .heatProtectionEnabled) ?? true
        self.maxTemperature = try container.decodeIfPresent(Double.self, forKey: .maxTemperature) ?? 35.0
        self.heatHysteresisMinutes = try container.decodeIfPresent(Int.self, forKey: .heatHysteresisMinutes) ?? 5
        self.sailingModeEnabled = try container.decodeIfPresent(Bool.self, forKey: .sailingModeEnabled) ?? false
        self.sailingInterval = try container.decodeIfPresent(Int.self, forKey: .sailingInterval) ?? 5
        self.stopChargingWhenSleeping = try container.decodeIfPresent(Bool.self, forKey: .stopChargingWhenSleeping) ?? true
        self.stopChargingWhenAppClosed = try container.decodeIfPresent(Bool.self, forKey: .stopChargingWhenAppClosed) ?? true
        self.disableSleepUntilLimit = try container.decodeIfPresent(Bool.self, forKey: .disableSleepUntilLimit) ?? false
        self.magSafeControlEnabled = try container.decodeIfPresent(Bool.self, forKey: .magSafeControlEnabled) ?? true
        self.magSafeLEDMode = try container.decodeIfPresent(MagSafeLEDMode.self, forKey: .magSafeLEDMode) ?? .automatic
        self.launchAtLogin = try container.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? true
        self.showInMenuBar = try container.decodeIfPresent(Bool.self, forKey: .showInMenuBar) ?? true
        self.showInDock = try container.decodeIfPresent(Bool.self, forKey: .showInDock) ?? true
        self.showPowerFlowInPopover = try container.decodeIfPresent(Bool.self, forKey: .showPowerFlowInPopover) ?? true
    }
    
    private static let userDefaultsKey = "com.apphousekitchen.aldentepro.settings"
    
    public func saveSettings() {
        if let encoded = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(encoded, forKey: Self.userDefaultsKey)
        }
    }
    
    public func loadSettings() {
        guard let data = UserDefaults.standard.data(forKey: Self.userDefaultsKey),
              let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return
        }
        self.chargeLimit = decoded.chargeLimit
        self.useHardwarePercentage = decoded.useHardwarePercentage
        self.dischargeActive = decoded.dischargeActive
        self.automaticDischarge = decoded.automaticDischarge
        self.heatProtectionEnabled = decoded.heatProtectionEnabled
        self.maxTemperature = decoded.maxTemperature
        self.heatHysteresisMinutes = decoded.heatHysteresisMinutes
        self.sailingModeEnabled = decoded.sailingModeEnabled
        self.sailingInterval = decoded.sailingInterval
        self.stopChargingWhenSleeping = decoded.stopChargingWhenSleeping
        self.stopChargingWhenAppClosed = decoded.stopChargingWhenAppClosed
        self.disableSleepUntilLimit = decoded.disableSleepUntilLimit
        self.magSafeControlEnabled = decoded.magSafeControlEnabled
        self.magSafeLEDMode = decoded.magSafeLEDMode
        self.launchAtLogin = decoded.launchAtLogin
        self.showInMenuBar = decoded.showInMenuBar
        self.showInDock = decoded.showInDock
        self.showPowerFlowInPopover = decoded.showPowerFlowInPopover
    }
}
