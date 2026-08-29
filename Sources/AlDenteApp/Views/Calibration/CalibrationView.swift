import SwiftUI

public struct CalibrationView: View {
    @ObservedObject var control: BatteryControlManager
    
    public init(control: BatteryControlManager = .shared) {
        self.control = control
    }
    
    private var session: CalibrationSession {
        control.calibrationSession
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Calibration Wizard Card
                SettingsGroup(title: "Battery Calibration Mode", icon: "arrow.triangle.2.circlepath", badge: "Pro Feature") {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Realign your battery management system's true capacity estimates with an automated 6-step cycle.")
                            .font(.callout)
                            .foregroundColor(.secondary)
                        
                        // Status Card
                        VStack(spacing: 14) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(session.isActive ? "Calibration in Progress" : "Calibration Idle")
                                        .font(.headline)
                                    Text(session.currentStage.description)
                                        .font(.subheadline)
                                        .foregroundColor(session.isActive ? .accentColor : .secondary)
                                }
                                
                                Spacer()
                                
                                if session.isActive {
                                    Button("Cancel Calibration", role: .destructive) {
                                        control.stopCalibration()
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    Button("Start Calibration") {
                                        control.startCalibration()
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                            }
                            
                            // Visual Step-by-Step Cycle Progress
                            VStack(alignment: .leading, spacing: 8) {
                                ProgressView(value: session.progress, total: 1.0)
                                    .accentColor(.accentColor)
                                
                                HStack {
                                    Text("0%")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    Text("\(Int(session.progress * 100))% Complete")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.accentColor)
                                    Spacer()
                                    Text("100%")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(14)
                        .background(Color.primary.opacity(0.03))
                        .cornerRadius(10)
                        
                        // 6 Stages Overview Grid
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Automatic 6-Stage Process:")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            CalibrationStepRow(step: 1, title: "Charge to 100%", isActive: session.currentStage == .initialCharge, isDone: session.currentStage.rawValue > 1)
                            CalibrationStepRow(step: 2, title: "Rest at 100% (1 Hour)", isActive: session.currentStage == .holdFirst100, isDone: session.currentStage.rawValue > 2)
                            CalibrationStepRow(step: 3, title: "Discharge to 10% (Internal AC Inhibit)", isActive: session.currentStage == .dischargeTo10, isDone: session.currentStage.rawValue > 3)
                            CalibrationStepRow(step: 4, title: "Recharge to 100%", isActive: session.currentStage == .finalCharge, isDone: session.currentStage.rawValue > 4)
                            CalibrationStepRow(step: 5, title: "Final Rest at 100% (1 Hour)", isActive: session.currentStage == .holdSecond100, isDone: session.currentStage.rawValue > 5)
                            CalibrationStepRow(step: 6, title: "Restore Preset Limit (\(session.originalLimitBeforeCalibration)%)", isActive: session.currentStage == .returnToLimit, isDone: session.currentStage.rawValue > 6)
                        }
                        
                        if !session.logs.isEmpty {
                            Divider()
                            
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Calibration Event Log:")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)
                                
                                ScrollView {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ForEach(session.logs.reversed(), id: \.self) { log in
                                            Text(log)
                                                .font(.system(size: 11, design: .monospaced))
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .frame(height: 80)
                                .padding(8)
                                .background(Color(nsColor: .textBackgroundColor).opacity(0.5))
                                .cornerRadius(6)
                            }
                        }
                    }
                }
                
                // Educational Guidelines
                SettingsGroup(title: "Recommended Frequency", icon: "calendar.badge.clock") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Mostly Plugged In (Desk Setup)")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Recalibrate once every 3 weeks.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Frequent On-The-Go Usage")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Recalibrate once every 6 weeks.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

struct CalibrationStepRow: View {
    let step: Int
    let title: String
    let isActive: Bool
    let isDone: Bool
    
    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(isDone ? Color.green : (isActive ? Color.accentColor : Color.secondary.opacity(0.2)))
                    .frame(width: 22, height: 22)
                
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                } else {
                    Text("\(step)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(isActive ? .white : .secondary)
                }
            }
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(isActive ? .primary : (isDone ? .secondary : .secondary.opacity(0.8)))
                .fontWeight(isActive ? .semibold : .regular)
            
            Spacer()
            
            if isActive {
                ProgressView()
                    .scaleEffect(0.6)
            }
        }
        .padding(.vertical, 2)
    }
}
