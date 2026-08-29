import Foundation
import IOKit.pwr_mgt

public final class PowerAssertionManager {
    public static let shared = PowerAssertionManager()
    
    private var sleepAssertionID: IOPMAssertionID = 0
    private var isAssertionActive: Bool = false
    
    public init() {}
    
    deinit {
        releaseAssertion()
    }
    
    @discardableResult
    public func preventSleep(reason: String = "AlDente Pro Battery Operation") -> Bool {
        guard !isAssertionActive else { return true }
        
        let cfReason = reason as CFString
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleSystemSleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            cfReason,
            &sleepAssertionID
        )
        
        if result == kIOReturnSuccess {
            isAssertionActive = true
            return true
        }
        return false
    }
    
    public func releaseAssertion() {
        if isAssertionActive && sleepAssertionID != 0 {
            IOPMAssertionRelease(sleepAssertionID)
            sleepAssertionID = 0
            isAssertionActive = false
        }
    }
    
    public var hasActiveAssertion: Bool {
        return isAssertionActive
    }
}
