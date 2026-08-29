import Foundation

public enum ScheduleActionType: String, Codable, CaseIterable {
    case topUp = "Top Up"
    case startCalibration = "Start Calibration Mode"
    case setChargeLimit = "Set Charge Limit"
    case dischargeTo = "Discharge to"
    case pauseCharging = "Pause Charging"
    
    public var iconName: String {
        switch self {
        case .topUp: return "arrow.up.to.line.compact"
        case .startCalibration: return "arrow.triangle.2.circlepath"
        case .setChargeLimit: return "slider.horizontal.3"
        case .dischargeTo: return "arrow.down.to.line"
        case .pauseCharging: return "pause.circle"
        }
    }
}

public enum ScheduleRepeatInterval: String, Codable, CaseIterable {
    case daily = "Daily"
    case weekdays = "Weekdays"
    case weekly = "Weekly"
    case biweekly = "Biweekly"
    case monthly = "Monthly"
    case never = "Never"
}

public struct ScheduledTask: Identifiable, Codable {
    public var id: UUID = UUID()
    public var name: String
    public var action: ScheduleActionType
    public var targetPercentage: Int? // Used for setChargeLimit / dischargeTo
    public var repeatInterval: ScheduleRepeatInterval
    public var scheduledTime: Date
    public var isEnabled: Bool = true
    public var startAtNextOpportunity: Bool = true
    public var lastRunTime: Date? = nil
    
    public init(
        id: UUID = UUID(),
        name: String,
        action: ScheduleActionType,
        targetPercentage: Int? = nil,
        repeatInterval: ScheduleRepeatInterval = .weekly,
        scheduledTime: Date = Date(),
        isEnabled: Bool = true,
        startAtNextOpportunity: Bool = true,
        lastRunTime: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.action = action
        self.targetPercentage = targetPercentage
        self.repeatInterval = repeatInterval
        self.scheduledTime = scheduledTime
        self.isEnabled = isEnabled
        self.startAtNextOpportunity = startAtNextOpportunity
        self.lastRunTime = lastRunTime
    }
}

public struct TaskHistoryEntry: Identifiable, Codable {
    public var id: UUID = UUID()
    public var taskId: UUID
    public var taskName: String
    public var actionDescription: String
    public var executedAt: Date
    public var success: Bool
    public var notes: String
    
    public init(
        id: UUID = UUID(),
        taskId: UUID,
        taskName: String,
        actionDescription: String,
        executedAt: Date = Date(),
        success: Bool = true,
        notes: String = ""
    ) {
        self.id = id
        self.taskId = taskId
        self.taskName = taskName
        self.actionDescription = actionDescription
        self.executedAt = executedAt
        self.success = success
        self.notes = notes
    }
}
