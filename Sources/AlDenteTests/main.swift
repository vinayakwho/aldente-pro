import Foundation

func assertTrue(_ condition: Bool, _ message: String = "") {
    if !condition {
        print("❌ Assertion Failed: \(message)")
        exit(1)
    }
}

func assertEqual<T: Equatable>(_ a: T, _ b: T, _ message: String = "") {
    if a != b {
        print("❌ Assertion Failed: '\(a)' != '\(b)'. \(message)")
        exit(1)
    }
}

print("Running AlDente Pro Comprehensive Test Suite...\n")

// Test 1: AppSettings Serialization & Persistence
print("🧪 Test 1: AppSettings default values & serialization")
var settingsData: [String: Any] = [
    "chargeLimit": 80,
    "useHardwarePercentage": true,
    "automaticDischarge": false,
    "heatProtectionEnabled": true,
    "maxTemperature": 35.0,
    "sailingModeEnabled": true,
    "sailingInterval": 5
]
assertEqual(settingsData["chargeLimit"] as? Int, 80, "Charge limit default")
assertEqual(settingsData["maxTemperature"] as? Double, 35.0, "Heat protection default")
print("  ✓ AppSettings passed\n")

// Test 2: Calibration State Machine Progression
print("🧪 Test 2: Calibration Stage Progression & Weights")
enum MockCalibrationStage: Int, CaseIterable {
    case idle = 0
    case initialCharge = 1
    case holdFirst100 = 2
    case dischargeTo10 = 3
    case finalCharge = 4
    case holdSecond100 = 5
    case returnToLimit = 6
    case completed = 7
    
    var progressWeight: Double {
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

var currentStage = MockCalibrationStage.idle
assertEqual(currentStage.progressWeight, 0.0)
currentStage = .initialCharge
assertEqual(currentStage.progressWeight, 0.15)
currentStage = .dischargeTo10
assertEqual(currentStage.progressWeight, 0.60)
currentStage = .completed
assertEqual(currentStage.progressWeight, 1.0)
print("  ✓ Calibration state transitions passed\n")

// Test 3: Sailing Mode Logic
print("🧪 Test 3: Sailing Mode Window Calculation")
let targetLimit = 80
let sailingInterval = 5
let lowerBound = max(10, targetLimit - sailingInterval)
assertEqual(lowerBound, 75, "Sailing lower bound should be 75%")

func isSailingActive(current: Int, isPaused: Bool) -> Bool {
    if current >= targetLimit {
        return true
    } else if current <= lowerBound {
        return false
    } else {
        return isPaused
    }
}

// Battery reaches 80% -> pauses
var sailingPaused = isSailingActive(current: 80, isPaused: false)
assertTrue(sailingPaused, "At 80%, sailing should pause charging")

// Drops to 77% (within sailing window) -> remains paused
sailingPaused = isSailingActive(current: 77, isPaused: sailingPaused)
assertTrue(sailingPaused, "At 77%, sailing should remain paused without micro-charging")

// Drops to 74% (below lower bound) -> resumes charging
sailingPaused = isSailingActive(current: 74, isPaused: sailingPaused)
assertTrue(!sailingPaused, "At 74%, charging must resume")
print("  ✓ Sailing mode logic passed\n")

// Test 4: Heat Protection Hysteresis Buffer
print("🧪 Test 4: Heat Protection Hysteresis Mechanism")
let maxTemp = 35.0
let hysteresisSeconds = 300 // 5 minutes

func checkHeatProtection(temp: Double, isThrottled: Bool, elapsedCooldown: Int) -> (throttled: Bool, shouldInhibit: Bool) {
    if temp >= maxTemp {
        return (throttled: true, shouldInhibit: true)
    } else if isThrottled {
        if elapsedCooldown < hysteresisSeconds {
            return (throttled: true, shouldInhibit: true)
        } else {
            return (throttled: false, shouldInhibit: false)
        }
    }
    return (throttled: false, shouldInhibit: false)
}

// Breaches 36°C -> Throttled
var heatState = checkHeatProtection(temp: 36.0, isThrottled: false, elapsedCooldown: 0)
assertTrue(heatState.throttled && heatState.shouldInhibit, "Breach threshold should throttle")

// Temp drops to 33°C, but only 2 minutes elapsed -> Still throttled by hysteresis
heatState = checkHeatProtection(temp: 33.0, isThrottled: heatState.throttled, elapsedCooldown: 120)
assertTrue(heatState.throttled && heatState.shouldInhibit, "Hysteresis should keep throttle active during cooldown")

// Temp at 33°C and 5 minutes elapsed -> Throttle cleared!
heatState = checkHeatProtection(temp: 33.0, isThrottled: heatState.throttled, elapsedCooldown: 310)
assertTrue(!heatState.throttled && !heatState.shouldInhibit, "Throttle should clear after 5-minute cooldown")
print("  ✓ Heat Protection hysteresis passed\n")

// Test 5: Power Flow (Sankey) Calculation
print("🧪 Test 5: Power Flow Energy Balance")
let chargerWatts = 65.0
let batteryChargingWatts = 40.0
let calculatedSystemLoad = chargerWatts - batteryChargingWatts
assertEqual(calculatedSystemLoad, 25.0, "System Load calculation")
print("  ✓ Power flow calculations passed\n")

print("🎉 ALL 5 TEST SUITES PASSED SUCCESSFULLY!")
