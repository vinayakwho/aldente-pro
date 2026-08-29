import SwiftUI

public struct ScheduleView: View {
    @ObservedObject var scheduler: TaskSchedulerService = .shared
    @State private var showingAddTaskSheet: Bool = false
    @State private var selectedTaskForEdit: ScheduledTask? = nil
    
    public init() {}
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header & Add Task Button
                SettingsGroup(title: "Scheduled Automations", icon: "calendar.badge.clock", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Automate battery care actions such as recurring calibrations, morning top-ups, and charge limit profiles.")
                                .font(.callout)
                                .foregroundColor(.secondary)
                            Spacer()
                            Button(action: { showingAddTaskSheet = true }) {
                                Label("Add Task", systemImage: "plus")
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        
                        Divider()
                        
                        if scheduler.tasks.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "calendar.badge.exclamationmark")
                                    .font(.system(size: 32))
                                    .foregroundColor(.secondary)
                                Text("No Scheduled Tasks")
                                    .font(.headline)
                                Text("Click 'Add Task' above to schedule an automated action.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        } else {
                            VStack(spacing: 10) {
                                ForEach(scheduler.tasks) { task in
                                    TaskItemRow(task: task) {
                                        scheduler.executeTaskManually(id: task.id)
                                    } onToggle: { enabled in
                                        var updated = task
                                        updated.isEnabled = enabled
                                        scheduler.updateTask(updated)
                                    } onDelete: {
                                        scheduler.deleteTask(id: task.id)
                                    }
                                }
                            }
                        }
                    }
                }
                
                // Task History Audit Log
                SettingsGroup(title: "Task Execution History", icon: "clock.arrow.circlepath") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Chronological record of automated tasks executed on this MacBook.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            if !scheduler.history.isEmpty {
                                Button("Clear History") {
                                    scheduler.clearHistory()
                                }
                                .font(.caption)
                                .buttonStyle(.plain)
                                .foregroundColor(.secondary)
                            }
                        }
                        
                        if scheduler.history.isEmpty {
                            Text("No execution records logged yet.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            VStack(spacing: 8) {
                                ForEach(scheduler.history) { entry in
                                    HStack(spacing: 12) {
                                        Image(systemName: entry.success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                            .foregroundColor(entry.success ? .green : .red)
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(entry.taskName)
                                                .font(.subheadline)
                                                .fontWeight(.semibold)
                                            Text(entry.notes)
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                        
                                        Spacer()
                                        
                                        Text(DateFormatter.localizedString(from: entry.executedAt, dateStyle: .short, timeStyle: .short))
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding(8)
                                    .background(Color.primary.opacity(0.02))
                                    .cornerRadius(6)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
        .sheet(isPresented: $showingAddTaskSheet) {
            AddTaskSheet { newTask in
                scheduler.addTask(newTask)
                showingAddTaskSheet = false
            } onCancel: {
                showingAddTaskSheet = false
            }
        }
    }
}

struct TaskItemRow: View {
    let task: ScheduledTask
    let onRunNow: () -> Void
    let onToggle: (Bool) -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: task.action.iconName)
                    .foregroundColor(.accentColor)
                    .font(.system(size: 15))
            }
            
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(task.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("(\(task.repeatInterval.rawValue))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("\(task.action.rawValue) at \(timeString(for: task.scheduledTime))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button("Run Now") {
                onRunNow()
            }
            .buttonStyle(.bordered)
            .font(.caption)
            
            Toggle("", isOn: Binding(
                get: { task.isEnabled },
                set: { onToggle($0) }
            ))
            .toggleStyle(.switch)
            
            Button(role: .destructive, action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.primary.opacity(0.03))
        .cornerRadius(8)
    }
    
    private func timeString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct AddTaskSheet: View {
    @State private var name: String = "New Battery Task"
    @State private var action: ScheduleActionType = .topUp
    @State private var targetPercentage: Int = 80
    @State private var repeatInterval: ScheduleRepeatInterval = .weekly
    @State private var scheduledTime: Date = Date()
    @State private var startAtNextOpportunity: Bool = true
    
    let onSave: (ScheduledTask) -> Void
    let onCancel: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Add Scheduled Task")
                .font(.headline)
            
            Form {
                TextField("Task Name:", text: $name)
                
                Picker("Action:", selection: $action) {
                    ForEach(ScheduleActionType.allCases, id: \.self) { act in
                        Text(act.rawValue).tag(act)
                    }
                }
                
                if action == .setChargeLimit || action == .dischargeTo {
                    HStack {
                        Slider(value: Binding(
                            get: { Double(targetPercentage) },
                            set: { targetPercentage = Int($0) }
                        ), in: 20...100, step: 1)
                        Text("\(targetPercentage)%")
                            .font(.subheadline)
                            .fontWeight(.bold)
                    }
                }
                
                Picker("Repeat:", selection: $repeatInterval) {
                    ForEach(ScheduleRepeatInterval.allCases, id: \.self) { rep in
                        Text(rep.rawValue).tag(rep)
                    }
                }
                
                DatePicker("Start Time:", selection: $scheduledTime, displayedComponents: [.hourAndMinute])
                
                Toggle("Start Task at next Opportunity (if sleeping)", isOn: $startAtNextOpportunity)
            }
            .padding(.vertical, 8)
            
            HStack {
                Button("Cancel", action: onCancel)
                Spacer()
                Button("Save Task") {
                    let task = ScheduledTask(
                        name: name,
                        action: action,
                        targetPercentage: (action == .setChargeLimit || action == .dischargeTo) ? targetPercentage : nil,
                        repeatInterval: repeatInterval,
                        scheduledTime: scheduledTime,
                        isEnabled: true,
                        startAtNextOpportunity: startAtNextOpportunity
                    )
                    onSave(task)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 440)
    }
}
