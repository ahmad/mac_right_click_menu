import AppKit
import FinderSync
import SwiftUI

@main
struct OpenWithAIApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Open with AI", systemImage: "terminal") {
            Button(FIFinderSyncController.isExtensionEnabled ? "Finder Extension Enabled" : "Enable Finder Extension…") {
                FIFinderSyncController.showExtensionManagementInterface()
            }

            Divider()

            Text("Right-click a file, folder, or Finder background.")

            Divider()

            Button("Quit Open with AI") {
                NSApplication.shared.terminate(nil)
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
