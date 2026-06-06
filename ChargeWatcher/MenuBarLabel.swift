import SwiftUI

struct MenuBarLabel: View {
    @ObservedObject var powerMonitor: PowerMonitor

    private var labelText: String {
        let info = powerMonitor.info
        guard info.isPluggedIn else { return "🔋" }
        if let w = info.adapterWatts ?? info.currentWatts {
            return String(format: "⚡ %.0fW", w)
        }
        return "⚡"
    }

    var body: some View {
        Text(labelText)
            .font(.system(size: 12, weight: .medium, design: .monospaced))
    }
}
