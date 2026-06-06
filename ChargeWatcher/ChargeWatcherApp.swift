import SwiftUI

@main
struct ChargeWatcherApp: App {
    @StateObject private var powerMonitor = PowerMonitor()

    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(powerMonitor)
        } label: {
            MenuBarLabel(powerMonitor: powerMonitor)
        }
        .menuBarExtraStyle(.window)
    }
}
