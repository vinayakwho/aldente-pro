import Foundation
import Combine

public final class BatteryControlManager: ObservableObject {
    public static let shared = BatteryControlManager()
    
    @Published public var monitor: BatteryMonitorService
    @Published public var settings: AppSettings
    @Published public var currentState: ChargingState = .paused
    @Published public var calibrationSession: CalibrationSession = CalibrationSession()
    @Published public var isTopUpActive: Bool = false
    @Published public var topUpPreviousLimit: Int = 80
    
    // Heat protection hysteresis tracking
    @Published public var isHeatThrottled: Bool = false
    @Published public var heatThrottleCooldownRemaining: Int = 0 // in seconds
    private var heatThrottleTimer: Date? = nil
    
    // Sailing Mode internal state
    @Published public var isSailingPaused: Bool = false
    
    private var previousWasPluggedIn: Bool = false
    private var cancellables = Set<AnyCancellable>()
    private var controlLoopTimer: Timer?
    
    public init(monitor: BatteryMonitorService = BatteryMonitorService(), settings: AppSettings = AppSettings()) {
        self.monitor = monitor
        self.settings = settings
        self.previousWasPluggedIn = monitor.telemetry.isPluggedIn
        
        // Listen to telemetry updates
        monitor.$telemetry
            .sink { [weak self] _ in
                self?.evaluateControlLoop()
            }
            .store(in: &cancellables)
        
        startControlLoop()
    }
    
    deinit {
        controlLoopTimer?.invalidate()
    }
    
    public func startControlLoop() {
        controlLoopTimer?.invalidate()
        controlLoopTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.evaluateControlLoop()
        }
    }
    
    public var currentPercentage: Int {
        if settings.useHardwarePercentage && monitor.telemetry.hardwarePercentage > 0 {
            return monitor.telemetry.hardwarePercentage
        }
        return monitor.telemetry.percentage
    }
    
    // MARK: - Actions
    
    public func setChargeLimit(_ limit: Int) {
        let clamped = max(20, min(100, limit))
        settings.chargeLimit = clamped
        settings.saveSettings()
        
        if isTopUpActive {
            isTopUpActive = false
        }
        
        // If automatic discharge is enabled and limit is below current level, trigger discharge
        if settings.automaticDischarge && currentPercentage > clamped && monitor.telemetry.isPluggedIn {
            settings.dischargeActive = true
        }
        
        evaluateControlLoop()
    }
    
    public func toggleDischarge() {
        settings.dischargeActive.toggle()
        settings.saveSettings()
        evaluateControlLoop()
    }
    
    public func activateTopUp() {
        if !isTopUpActive {
            topUpPreviousLimit = settings.chargeLimit
            isTopUpActive = true
        }
        evaluateControlLoop()
    }
    
    public func cancelTopUp() {
        if isTopUpActive {
            isTopUpActive = false
            settings.chargeLimit = topUpPreviousLimit
        }
        evaluateControlLoop()
    }
    
    public func startCalibration() {
        guard !calibrationSession.isActive else { return }
        var session = CalibrationSession()
        session.isActive = true
        session.currentStage = .initialCharge
        session.stageStartTime = Date()
        session.totalStartTime = Date()
        session.originalLimitBeforeCalibration = settings.chargeLimit
        session.log("Calibration started. Stage 1: Charging to 100%")
        self.calibrationSession = session
        evaluateControlLoop()
    }
    
    public func stopCalibration() {
        guard calibrationSession.isActive else { return }
        var session = calibrationSession
        session.isActive = false
        session.currentStage = .idle
        session.log("Calibration canceled by user.")
        self.calibrationSession = session
        settings.dischargeActive = false
        evaluateControlLoop()
    }
    
    // MARK: - Main Control Loop Engine
    
    public func evaluateControlLoop() {
        let isPluggedIn = monitor.telemetry.isPluggedIn
        let batteryPercent = currentPercentage
        let temp = monitor.telemetry.temperatureCelsius
        
        // Check for unplug event (Reset Top Up mode)
        if previousWasPluggedIn && !isPluggedIn {
            if isTopUpActive {
                isTopUpActive = false
                settings.chargeLimit = topUpPreviousLimit
                settings.saveSettings()
            }
            if settings.dischargeActive {
                settings.dischargeActive = false
                settings.saveSettings()
            }
        }
        previousWasPluggedIn = isPluggedIn
        
        // If unplugged, state is simply unplugged
        guard isPluggedIn else {
            currentState = .unplugged
            PowerAssertionManager.shared.releaseAssertion()
            SMCController.shared.setForceDischarge(false)
            SMCController.shared.setChargingInhibited(false)
            return
        }
        
        // 1. Calibration Mode Handling
        if calibrationSession.isActive {
            handleCalibrationCycle(batteryPercent: batteryPercent)
            return
        }
        
        // 2. Top Up Mode Handling
        if isTopUpActive {
            currentState = .topUp
            if batteryPercent >= 100 {
                SMCController.shared.setChargingInhibited(true)
            } else {
                SMCController.shared.setChargingInhibited(false)
                SMCController.shared.setForceDischarge(false)
            }
            manageSleepAssertion(needsCharging: batteryPercent < 100)
            updateMagSafeLED()
            return
        }
        
        // 3. Discharge & Automatic Discharge Handling
        if settings.dischargeActive || (settings.automaticDischarge && batteryPercent > settings.chargeLimit) {
            if batteryPercent <= settings.chargeLimit {
                // Target reached!
                settings.dischargeActive = false
                settings.saveSettings()
                SMCController.shared.setForceDischarge(false)
                SMCController.shared.setChargingInhibited(true)
                currentState = .paused
            } else {
                currentState = .discharging
                SMCController.shared.setForceDischarge(true)
                SMCController.shared.setChargingInhibited(true)
                PowerAssertionManager.shared.preventSleep(reason: "AlDente Pro Discharging")
                updateMagSafeLED()
                return
            }
        } else {
            SMCController.shared.setForceDischarge(false)
        }
        
        // 4. Heat Protection Engine
        if settings.heatProtectionEnabled {
            if temp >= settings.maxTemperature {
                isHeatThrottled = true
                heatThrottleTimer = Date()
                heatThrottleCooldownRemaining = settings.heatHysteresisMinutes * 60
                currentState = .heatProtect
                SMCController.shared.setChargingInhibited(true)
                updateMagSafeLED()
                return
            } else if isHeatThrottled {
                if let timer = heatThrottleTimer {
                    let elapsed = Int(Date().timeIntervalSince(timer))
                    let requiredCooldown = settings.heatHysteresisMinutes * 60
                    if elapsed < requiredCooldown {
                        heatThrottleCooldownRemaining = requiredCooldown - elapsed
                        currentState = .heatProtect
                        SMCController.shared.setChargingInhibited(true)
                        updateMagSafeLED()
                        return
                    } else {
                        // Cooldown complete and temp is safe!
                        isHeatThrottled = false
                        heatThrottleTimer = nil
                        heatThrottleCooldownRemaining = 0
                    }
                }
            }
        } else {
            isHeatThrottled = false
            heatThrottleCooldownRemaining = 0
        }
        
        // 5. Sailing Mode Engine
        let targetLimit = settings.chargeLimit
        if settings.sailingModeEnabled {
            let lowerBound = max(10, targetLimit - settings.sailingInterval)
            if batteryPercent >= targetLimit {
                isSailingPaused = true
                currentState = .sailing
                SMCController.shared.setChargingInhibited(true)
            } else if batteryPercent <= lowerBound {
                isSailingPaused = false
                currentState = .charging
                SMCController.shared.setChargingInhibited(false)
            } else {
                // In between lowerBound and targetLimit
                if isSailingPaused {
                    currentState = .sailing
                    SMCController.shared.setChargingInhibited(true)
                } else {
                    currentState = .charging
                    SMCController.shared.setChargingInhibited(false)
                }
            }
            manageSleepAssertion(needsCharging: currentState == .charging)
            updateMagSafeLED()
            return
        } else {
            isSailingPaused = false
        }
        
        // 6. Standard Charge Limiter
        if batteryPercent >= targetLimit {
            currentState = .paused
            SMCController.shared.setChargingInhibited(true)
            manageSleepAssertion(needsCharging: false)
        } else {
            currentState = .charging
            SMCController.shared.setChargingInhibited(false)
            manageSleepAssertion(needsCharging: true)
        }
        
        updateMagSafeLED()
    }
    
    // MARK: - Calibration Cycle Engine
    
    private func handleCalibrationCycle(batteryPercent: Int) {
        currentState = .calibration
        var session = calibrationSession
        
        switch session.currentStage {
        case .idle:
            break
            
        case .initialCharge:
            SMCController.shared.setChargingInhibited(false)
            SMCController.shared.setForceDischarge(false)
            PowerAssertionManager.shared.preventSleep(reason: "AlDente Calibration Charging")
            if batteryPercent >= 100 {
                session.currentStage = .holdFirst100
                session.stageStartTime = Date()
                session.log("Reached 100%. Starting 1-hour rest hold.")
            }
            
        case .holdFirst100:
            SMCController.shared.setChargingInhibited(true)
            if let startTime = session.stageStartTime, Date().timeIntervalSince(startTime) >= session.holdDurationSeconds {
                session.currentStage = .dischargeTo10
                session.stageStartTime = Date()
                session.log("Rest complete. Discharging to 10%.")
            }
            
        case .dischargeTo10:
            SMCController.shared.setForceDischarge(true)
            SMCController.shared.setChargingInhibited(true)
            PowerAssertionManager.shared.preventSleep(reason: "AlDente Calibration Discharging")
            if batteryPercent <= 10 {
                session.currentStage = .finalCharge
                session.stageStartTime = Date()
                session.log("Reached 10%. Recharging to 100%.")
            }
            
        case .finalCharge:
            SMCController.shared.setForceDischarge(false)
            SMCController.shared.setChargingInhibited(false)
            PowerAssertionManager.shared.preventSleep(reason: "AlDente Calibration Recharging")
            if batteryPercent >= 100 {
                session.currentStage = .holdSecond100
                session.stageStartTime = Date()
                session.log("Reached 100%. Starting final 1-hour rest hold.")
            }
            
        case .holdSecond100:
            SMCController.shared.setChargingInhibited(true)
            if let startTime = session.stageStartTime, Date().timeIntervalSince(startTime) >= session.holdDurationSeconds {
                session.currentStage = .returnToLimit
                session.stageStartTime = Date()
                session.log("Final hold complete. Restoring limit to \(session.originalLimitBeforeCalibration)%.")
            }
            
        case .returnToLimit:
            settings.chargeLimit = session.originalLimitBeforeCalibration
            settings.saveSettings()
            if batteryPercent > settings.chargeLimit {
                SMCController.shared.setForceDischarge(true)
                SMCController.shared.setChargingInhibited(true)
            } else {
                SMCController.shared.setForceDischarge(false)
                SMCController.shared.setChargingInhibited(true)
                session.currentStage = .completed
                session.isActive = false
                session.log("Calibration complete! Target limit restored.")
                PowerAssertionManager.shared.releaseAssertion()
            }
            
        case .completed:
            session.isActive = false
            PowerAssertionManager.shared.releaseAssertion()
        }
        
        session.progress = session.currentStage.progressWeight
        self.calibrationSession = session
        updateMagSafeLED()
    }
    
    private func manageSleepAssertion(needsCharging: Bool) {
        if settings.disableSleepUntilLimit && needsCharging {
            PowerAssertionManager.shared.preventSleep(reason: "AlDente Pro Charging to Limit")
        } else if !settings.dischargeActive && !calibrationSession.isActive {
            PowerAssertionManager.shared.releaseAssertion()
        }
    }
    
    private func updateMagSafeLED() {
        guard settings.magSafeControlEnabled else { return }
        
        switch settings.magSafeLEDMode {
        case .forceGreen:
            SMCController.shared.setMagSafeLED(mode: .forceGreen)
        case .forceOrange:
            SMCController.shared.setMagSafeLED(mode: .forceOrange)
        case .alwaysOff:
            SMCController.shared.setMagSafeLED(mode: .alwaysOff)
        case .blinkDischarge:
            if currentState == .discharging {
                SMCController.shared.setMagSafeLED(mode: .blinkDischarge)
            } else if currentState == .paused || currentState == .sailing {
                SMCController.shared.setMagSafeLED(mode: .forceGreen)
            } else {
                SMCController.shared.setMagSafeLED(mode: .forceOrange)
            }
        case .automatic:
            if currentState == .paused || currentState == .sailing {
                SMCController.shared.setMagSafeLED(mode: .forceGreen)
            } else if currentState == .discharging || currentState == .charging || currentState == .heatProtect {
                SMCController.shared.setMagSafeLED(mode: .forceOrange)
            } else {
                SMCController.shared.setMagSafeLED(mode: .automatic)
            }
        }
    }
}
