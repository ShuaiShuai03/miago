import Foundation
import UIKit
import UserNotifications

enum OnboardingDebug {
    static var stubPhoto: UIImage? {
        #if DEBUG
        DebugLaunch.value("-MiagoOnboardingPhoto").flatMap { UIImage(named: $0) ?? UIImage(contentsOfFile: $0) }
        #else
        nil
        #endif
    }

    static var step: String? {
        #if DEBUG
        DebugLaunch.value("-MiagoOnboardingStep")
        #else
        nil
        #endif
    }

    static var cameraAccess: CameraAccess? {
        #if DEBUG
        switch DebugLaunch.value("-MiagoOnboardingCamera") {
        case "ready": .ready
        case "ask": .needsRequest
        case "denied": .denied
        default: nil
        }
        #else
        nil
        #endif
    }

    static var notificationStatus: UNAuthorizationStatus? {
        #if DEBUG
        switch DebugLaunch.value("-MiagoOnboardingNotifications") {
        case "denied": .denied
        case "ask": .notDetermined
        default: nil
        }
        #else
        nil
        #endif
    }

    static var holdsAnalysis: Bool {
        step == "analysing"
    }
}
