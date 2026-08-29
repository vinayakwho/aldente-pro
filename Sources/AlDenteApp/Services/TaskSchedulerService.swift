import Foundation
import Combine

public final class TaskSchedulerService: ObservableObject {
    public static let shared = TaskSchedulerService()
    
    @Published public var tasks: [ScheduledTask] = []
    @Published public var history: [TaskHistoryEntry] = []
    
    private var schedulerTimer: Timer?
    private static let tasksStorageKey = "com.apphousekitchen.aldentepro.scheduledTasks"
    private static let historyStorageKey = "com.apphousekitchen.aldentepro.taskHistory"
    
    public init() {
        loadData()
        if tasks.isEmpty {
            // Default sample tasks
            tasks = [
                ScheduledTask(
                    name: "Biweekly Calibration",
                    action: .startCalibration,
                    repeatInterval: .biweekly,
                    scheduledTime: Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date(),
                    isEnabled: false,
                    startAtNextOpportunity: true
                ),
                ScheduledTask(
                    name: "Morning Workday Top Up",
                    action: .topUp,
                    repeatInterval: .weekdays,
                    scheduledTime: Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date(),
                    isEnabled: false,
                    startAtNextOpportunity: true
                )
            ]
            saveData()
        }
        startScheduler()
    }
    
    deinit {
        schedulerTimer?.invalidate()
    }
    
    public func startScheduler() {
        schedulerTimer?.invalidate()
        schedulerTimer = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.checkSchedules()
        }
    }
    
    public func addTask(_ task: ScheduledTask) {
        tasks.append(task)
        saveData()
    }
    
    public func updateTask(_ task: ScheduledTask) {
        if let idx = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[idx] = task
            saveData()
        }
    }
    
    public func deleteTask(id: UUID) {
        tasks.removeAll { $0.id == id }
        saveData()
    }
    
    public func clearHistory() {
        history.removeAll()
        saveData()
    }
    
    public func checkSchedules() {
        let now = Date()
        let calendar = Calendar.current
        
        for i in 0..<tasks.count {
            var task = tasks[i]
            guard task.isEnabled else { continue }
            
            if shouldRunTask(task, at: now, calendar: calendar) {
                executeTask(&task, at: now)
                tasks[i] = task
                saveData()
            }
        }
    }
    
    private func shouldRunTask(_ task: ScheduledTask, at now: Date, calendar: Calendar) -> Bool {
        let taskComponents = calendar.dateComponents([.hour, .minute], from: task.scheduledTime)
        let nowComponents = calendar.dateComponents([.hour, .minute, .weekday, .day], from: now)
        
        guard let taskHour = taskComponents.hour,
              let taskMin = taskComponents.minute,
              let nowHour = nowComponents.hour,
              let nowMin = nowComponents.minute else {
            return false
        }
        
        // Match time window within current minute
        let isTimeMatch = (taskHour == nowHour && abs(taskMin - nowMin) <= 1)
        
        if let lastRun = task.lastRunTime {
            // Already ran recently (within 5 minutes)
            if now.timeIntervalSince(lastRun) < 300 {
                return false
            }
        }
        
        // Handle "Start at next opportunity" if missed
        if task.startAtNextOpportunity && task.lastRunTime == nil {
            // If never run and enabled, don't trigger immediately unless time matches
        }
        
        switch task.repeatInterval {
        case .never:
            return isTimeMatch
        case .daily:
            return isTimeMatch
        case .weekdays:
            let weekday = nowComponents.weekday ?? 1
            let isWeekday = (weekday >= 2 && weekday <= 6) // Mon - Fri
            return isTimeMatch && isWeekday
        case .weekly:
            let scheduledWeekday = calendar.component(.weekday, from: task.scheduledTime)
            let currentWeekday = nowComponents.weekday ?? 1
            return isTimeMatch && (scheduledWeekday == currentWeekday)
        case .biweekly:
            if let lastRun = task.lastRunTime {
                let daysSinceLast = calendar.dateComponents([.day], from: lastRun, to: now).day ?? 0
                return isTimeMatch && daysSinceLast >= 13
            }
            return isTimeMatch
        case .monthly:
            let scheduledDay = calendar.component(.day, from: task.scheduledTime)
            let currentDay = nowComponents.day ?? 1
            return isTimeMatch && (scheduledDay == currentDay)
        }
    }
    
    public func executeTaskManually(id: UUID) {
        if let idx = tasks.firstIndex(where: { $0.id == id }) {
            var task = tasks[idx]
            executeTask(&task, at: Date())
            tasks[idx] = task
            saveData()
        }
    }
    
    private func executeTask(_ task: inout ScheduledTask, at timestamp: Date) {
        let control = BatteryControlManager.shared
        var notes = "Triggered on schedule."
        
        switch task.action {
        case .topUp:
            control.activateTopUp()
            notes = "Top Up to 100% initiated."
        case .startCalibration:
            control.startCalibration()
            notes = "Battery Calibration Mode started."
        case .setChargeLimit:
            if let target = task.targetPercentage {
                control.setChargeLimit(target)
                notes = "Set charge limit to \(target)%."
            }
        case .dischargeTo:
            if let target = task.targetPercentage {
                control.setChargeLimit(target)
                control.settings.dischargeActive = true
                notes = "Initiated discharge to \(target)%."
            }
        case .pauseCharging:
            control.setChargeLimit(control.currentPercentage)
            notes = "Paused charging at current percentage (\(control.currentPercentage)%)."
        }
        
        task.lastRunTime = timestamp
        if task.repeatInterval == .never {
            task.isEnabled = false
        }
        
        let historyEntry = TaskHistoryEntry(
            taskId: task.id,
            taskName: task.name,
            actionDescription: task.action.rawValue,
            executedAt: timestamp,
            success: true,
            notes: notes
        )
        history.insert(historyEntry, at: 0)
        if history.count > 50 {
            history.removeLast()
        }
    }
    
    private func loadData() {
        if let taskData = UserDefaults.standard.data(forKey: Self.tasksStorageKey),
           let decoded = try? JSONDecoder().decode([ScheduledTask].self, from: taskData) {
            self.tasks = decoded
        }
        if let histData = UserDefaults.standard.data(forKey: Self.historyStorageKey),
           let decoded = try? JSONDecoder().decode([TaskHistoryEntry].self, from: histData) {
            self.history = decoded
        }
    }
    
    private func saveData() {
        if let encoded = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(encoded, forKey: Self.tasksStorageKey)
        }
        if let encoded = try? JSONEncoder().encode(history) {
            UserDefaults.standard.set(encoded, forKey: Self.historyStorageKey)
        }
    }
}
