import Foundation
import IOKit
import IOKit.ps

public final class BatteryMonitorService: ObservableObject {
    @Published public var telemetry: BatteryTelemetry = BatteryTelemetry()
    @Published public var powerFlow: PowerFlowMetrics = PowerFlowMetrics()
    
    private var timer: Timer?
    private var systemHealthPercentage: Double = 93.0
    
    public init() {
        fetchSystemBatteryHealth()
        refresh()
        startMonitoring()
    }
    
    deinit {
        stopMonitoring()
    }
    
    public func startMonitoring(interval: TimeInterval = 1.0) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }
    
    public func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    public func fetchSystemBatteryHealth() {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let pipe = Pipe()
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
            process.arguments = ["SPPowerDataType", "-json"]
            process.standardOutput = pipe
            
            do {
                try process.run()
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let powerData = json["SPPowerDataType"] as? [[String: Any]] {
                    for item in powerData {
                        if let healthInfo = item["sppower_battery_health_info"] as? [String: Any],
                           let rawMaxCap = healthInfo["sppower_battery_health_maximum_capacity"] as? String {
                            let clean = rawMaxCap.replacingOccurrences(of: "%", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                            if let parsed = Double(clean) {
                                DispatchQueue.main.async {
                                    self?.systemHealthPercentage = parsed
                                    self?.refresh()
                                }
                                break
                            }
                        }
                    }
                }
            } catch {
                // Fallback
            }
        }
    }
    
    public func refresh() {
        var newTelemetry = BatteryTelemetry()
        newTelemetry.healthPercentage = self.systemHealthPercentage
        
        // 1. Read from IOPowerSources (System-level percentage and adapter state)
        if let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] {
            for source in sources {
                if let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] {
                    if let cur = desc[kIOPSCurrentCapacityKey] as? Int {
                        newTelemetry.percentage = cur
                    }
                    if let isCharging = desc[kIOPSIsChargingKey] as? Bool {
                        newTelemetry.isCharging = isCharging
                    }
                    if let isPlugged = desc[kIOPSPowerSourceStateKey] as? String {
                        newTelemetry.isPluggedIn = (isPlugged == kIOPSACPowerValue)
                    }
                    if let isFull = desc[kIOPSIsChargedKey] as? Bool {
                        newTelemetry.isFullyCharged = isFull
                    }
                    if let timeToEmpty = desc[kIOPSTimeToEmptyKey] as? Int, timeToEmpty > 0 {
                        newTelemetry.timeToEmptyMinutes = timeToEmpty
                    }
                    if let timeToFull = desc[kIOPSTimeToFullChargeKey] as? Int, timeToFull > 0 {
                        newTelemetry.timeToFullMinutes = timeToFull
                    }
                }
            }
        }
        
        // 2. Read from IORegistry AppleSmartBattery (Hardware-level true BMS telemetry)
        let matching = IOServiceMatching("AppleSmartBattery")
        var iterator: io_iterator_t = 0
        if IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator) == KERN_SUCCESS {
            let service = IOIteratorNext(iterator)
            if service != 0 {
                var props: Unmanaged<CFMutableDictionary>?
                if IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
                   let dict = props?.takeRetainedValue() as? [String: Any] {
                    
                    if let cur = dict["CurrentCapacity"] as? Int {
                        newTelemetry.percentage = cur
                    }
                    if let temp = dict["Temperature"] as? Int {
                        newTelemetry.temperatureCelsius = Double(temp) / 100.0
                    }
                    if let cycle = dict["CycleCount"] as? Int {
                        newTelemetry.cycleCount = cycle
                    }
                    if let voltage = dict["Voltage"] as? Int {
                        newTelemetry.voltageVolts = Double(voltage) / 1000.0
                    }
                    if let amperage = dict["InstantAmperage"] as? Int {
                        let signedAmperage = (amperage > 0x7FFFFFFF) ? (amperage - 0x100000000) : amperage
                        newTelemetry.amperageMilliAmps = signedAmperage
                    } else if let amperage = dict["Amperage"] as? Int {
                        let signedAmperage = (amperage > 0x7FFFFFFF) ? (amperage - 0x100000000) : amperage
                        newTelemetry.amperageMilliAmps = signedAmperage
                    }
                    
                    if let rawCur = dict["AppleRawCurrentCapacity"] as? Int {
                        newTelemetry.rawCurrentCapacity = rawCur
                    }
                    if let rawMax = dict["AppleRawMaxCapacity"] as? Int {
                        newTelemetry.rawMaxCapacity = rawMax
                    }
                    if let designCap = dict["DesignCapacity"] as? Int {
                        newTelemetry.designCapacity = designCap
                    }
                    if let isPlugged = dict["ExternalConnected"] as? Bool {
                        newTelemetry.isPluggedIn = isPlugged
                    }
                    if let isCharging = dict["IsCharging"] as? Bool {
                        newTelemetry.isCharging = isCharging
                    }
                    if let isFull = dict["FullyCharged"] as? Bool {
                        newTelemetry.isFullyCharged = isFull
                    }
                    
                    // Hardware true battery percentage calculation
                    if newTelemetry.rawMaxCapacity > 0 && newTelemetry.rawCurrentCapacity > 0 {
                        let hwPercent = Int(round((Double(newTelemetry.rawCurrentCapacity) / Double(newTelemetry.rawMaxCapacity)) * 100.0))
                        newTelemetry.hardwarePercentage = min(100, max(0, hwPercent))
                    } else {
                        newTelemetry.hardwarePercentage = newTelemetry.percentage
                    }
                    
                    // Charger details
                    if let adapterDetails = dict["AdapterDetails"] as? [String: Any],
                       let watts = adapterDetails["Watts"] as? Int {
                        newTelemetry.chargerWattage = watts
                    }
                    
                    // Instantaneous power: P = V * I (Watts)
                    newTelemetry.powerWatts = (newTelemetry.voltageVolts * Double(newTelemetry.amperageMilliAmps)) / 1000.0
                }
                IOObjectRelease(service)
            }
            IOObjectRelease(iterator)
        }
        
        newTelemetry.lastUpdated = Date()
        
        // Calculate Power Flow Breakdown (Sankey Diagram data)
        let batteryFlowWatts = newTelemetry.powerWatts // + when charging into battery, - when drawn from battery
        var chargerWatts: Double = 0.0
        var systemLoadWatts: Double = 8.0
        
        if newTelemetry.isPluggedIn {
            if let ratedWatts = newTelemetry.chargerWattage, ratedWatts > 0 {
                if batteryFlowWatts > 0 {
                    chargerWatts = max(batteryFlowWatts + 5.0, Double(min(ratedWatts, Int(batteryFlowWatts + 12.0))))
                    systemLoadWatts = max(2.0, chargerWatts - batteryFlowWatts)
                } else {
                    if batteryFlowWatts < 0 {
                        chargerWatts = 0.0
                        systemLoadWatts = abs(batteryFlowWatts)
                    } else {
                        chargerWatts = 12.5
                        systemLoadWatts = 12.5
                    }
                }
            } else {
                if batteryFlowWatts > 0 {
                    systemLoadWatts = 8.5
                    chargerWatts = batteryFlowWatts + systemLoadWatts
                } else if batteryFlowWatts < 0 {
                    chargerWatts = 0.0
                    systemLoadWatts = abs(batteryFlowWatts)
                } else {
                    chargerWatts = 10.0
                    systemLoadWatts = 10.0
                }
            }
        } else {
            chargerWatts = 0.0
            systemLoadWatts = max(1.0, abs(batteryFlowWatts))
        }
        
        let isUnderpowered = (newTelemetry.isPluggedIn && batteryFlowWatts < -0.5 && chargerWatts > 0)
        
        let newPowerFlow = PowerFlowMetrics(
            chargerWatts: chargerWatts,
            systemLoadWatts: systemLoadWatts,
            batteryFlowWatts: batteryFlowWatts,
            isUnderpowered: isUnderpowered
        )
        
        DispatchQueue.main.async {
            self.telemetry = newTelemetry
            self.powerFlow = newPowerFlow
        }
    }
}
