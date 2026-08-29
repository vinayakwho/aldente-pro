import Foundation

public enum CalibrationStage: Int, Codable, CaseIterable {
    case idle = 0
    case initialCharge = 1     // Charge from current level to 100%
    case holdFirst100 = 2      // Rest at 100% for 1 hour
    case dischargeTo10 = 3     // Lower SoC to 10% (even plugged in)
    case finalCharge = 4       // Recharge from 10% to 100%
    case holdSecond100 = 5     // Rest at 100% for 1 hour
    case returnToLimit = 6     // Return to preset charge limit (e.g. 80%)
    case completed = 7
    
    public var description: String {
        switch self {
        case .idle: return "Ready to Calibrate"
        case .initialCharge: return "Stage 1/6: Charging to 100%"
        case .holdFirst100: return "Stage 2/6: Resting at 100% (1 Hour)"
        case .dischargeTo10: return "Stage 3/6: Discharging to 10%"
        case .finalCharge: return "Stage 4/6: Recharging to 100%"
        case .holdSecond100: return "Stage 5/6: Resting at 100% (1 Hour)"
        case .returnToLimit: return "Stage 6/6: Restoring Target Charge Limit"
        case .completed: return "Calibration Complete! Battery Recalibrated"
        }
    }
    
    public var progressWeight: Double {
        switch self {
        case .idle: return 0.0
        case .initialCharge: return 0.15
        case .holdFirst100: return 0.30
        case .dischargeTo10: return 0.60
        case .finalCharge: return 0.85
        case .holdSecond100: return 0.95
        case .returnToLimit: return 0.99
        case .completed: return 1.0
        }
    }
}

public struct CalibrationSession: Codable {
    public var isActive: Bool = false
    public var currentStage: CalibrationStage = .idle
    public var stageStartTime: Date? = nil
    public var totalStartTime: Date? = nil
    public var holdDurationSeconds: TimeInterval = 3600 // 1 hour hold at 100%
    public var originalLimitBeforeCalibration: Int = 80
    public var progress: Double = 0.0
    public var logs: [String] = []
    
    public init() {}
    
    public mutating func log(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        logs.append("[\(timestamp)] \(message)")
        if logs.count > 100 {
            logs.removeFirst()
        }
    }
}
