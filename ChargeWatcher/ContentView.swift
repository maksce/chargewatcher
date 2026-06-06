import SwiftUI

struct ContentView: View {
    @EnvironmentObject var powerMonitor: PowerMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Divider()
            details
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 260)
    }

    private var header: some View {
        HStack {
            Image(systemName: powerMonitor.info.isCharging ? "bolt.fill" : "battery.100")
                .foregroundStyle(powerMonitor.info.isCharging ? .yellow : .secondary)
                .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
                Text(statusTitle)
                    .font(.headline)
                if let desc = powerMonitor.info.adapterDescription {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var statusTitle: String {
        if !powerMonitor.info.isPluggedIn { return "On Battery" }
        if powerMonitor.info.isCharging { return "Charging" }
        return "Plugged In (Full)"
    }

    private var details: some View {
        VStack(spacing: 8) {
            if let w = powerMonitor.info.adapterWatts {
                row(label: "Adapter Power", value: String(format: "%.0f W", w), accent: true)
            }
            if let w = powerMonitor.info.currentWatts {
                row(label: "Current Draw", value: String(format: "%.1f W", w))
            }
            if let v = powerMonitor.info.voltage {
                row(label: "Voltage", value: String(format: "%.2f V", v))
            }
            if let a = powerMonitor.info.amperage {
                row(label: "Amperage", value: String(format: "%.3f A", a))
            }
            if let pct = powerMonitor.info.batteryPercent {
                row(label: "Battery", value: "\(pct)%")
            }
        }
    }

    private func row(label: String, value: String, accent: Bool = false) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(.body, design: .monospaced))
                .fontWeight(accent ? .semibold : .regular)
                .foregroundStyle(accent ? .primary : .secondary)
        }
        .font(.callout)
    }

    private var footer: some View {
        HStack {
            Button("Refresh") { powerMonitor.refresh() }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .font(.callout)
            Spacer()
            Button("Quit") { NSApp.terminate(nil) }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .font(.callout)
        }
    }
}
