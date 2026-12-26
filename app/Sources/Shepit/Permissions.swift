import AppKit
import AVFoundation
import ApplicationServices

@MainActor
enum Permissions {
    static var accessibilityGranted: Bool {
        AXIsProcessTrusted()
    }

    static var microphoneGranted: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
    }

    static var microphoneDenied: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .denied
            || AVCaptureDevice.authorizationStatus(for: .audio) == .restricted
    }

    /// macOS has never asked: its prompt still comes, and System Settings doesn't list Shepit yet (known bugs design §7).
    static var microphoneNotAsked: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined
    }

    static let noMicrophone = String(localized: "no microphone access — System Settings → Privacy & Security → Microphone → Shepit")

    /// Whether Shepit may record: macOS's prompt while it has never asked, the known answer after that.
    static func askMicrophone() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    static func requestAccessibility() {
        let prompt = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(prompt)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// The page with System Audio Recording, which has no call that asks or tells (`AppHost.askForCallSound`).
    static func openCallSound() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    static func requestMicrophone() {
        if microphoneDenied {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
                NSWorkspace.shared.open(url)
            }
        } else {
            AVCaptureDevice.requestAccess(for: .audio) { _ in }
        }
    }
}
