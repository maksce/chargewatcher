import Foundation
import IOKit.ps

struct PowerInfo {
    let isCharging: Bool
    let isPluggedIn: Bool
    let adapterWatts: Double?      // reported adapter wattage
    let currentWatts: Double?      // calculated from voltage × current
    let voltage: Double?           // mV → V
    let amperage: Double?          // mA → A
    let batteryPercent: Int?
    let adapterDescription: String?
}

final class PowerMonitor: ObservableObject {
    @Published var info = PowerInfo(
        isCharging: false, isPluggedIn: false,
        adapterWatts: nil, currentWatts: nil,
        voltage: nil, amperage: nil,
        batteryPercent: nil, adapterDescription: nil
    )

    private var timer: Timer?

    init() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    deinit { timer?.invalidate() }

    func refresh() {
        let newInfo = Self.readPowerInfo()
        DispatchQueue.main.async { self.info = newInfo }
    }

    static func readPowerInfo() -> PowerInfo {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef],
              let source = list.first,
              let desc = IOPSGetPowerSourceDescription(blob, source)?.takeUnretainedValue() as? [String: Any]
        else {
            return PowerInfo(isCharging: false, isPluggedIn: false,
                             adapterWatts: nil, currentWatts: nil,
                             voltage: nil, amperage: nil,
                             batteryPercent: nil, adapterDescription: nil)
        }

        let isCharging = desc[kIOPSIsChargingKey] as? Bool ?? false
        let powerSource = desc[kIOPSPowerSourceStateKey] as? String ?? ""
        let isPluggedIn = powerSource == kIOPSACPowerValue

        let batteryPercent = desc[kIOPSCurrentCapacityKey] as? Int

        // Voltage is reported in mV, amperage in mA
        let voltageMV = desc["Voltage"] as? Double ?? (desc["Voltage"] as? Int).map { Double($0) }
        let amperageMА = desc["Amperage"] as? Double ?? (desc["Amperage"] as? Int).map { Double($0) }

        let voltage = voltageMV.map { $0 / 1000.0 }
        let amperage = amperageMА.map { abs($0) / 1000.0 }

        var currentWatts: Double? = nil
        if let v = voltage, let a = amperage, isPluggedIn {
            currentWatts = v * a
        }

        // Adapter details — available on Apple Silicon / newer hardware
        var adapterWatts: Double? = nil
        var adapterDescription: String? = nil
        if let adapterDetails = desc["AdapterDetails"] as? [String: Any] {
            if let w = adapterDetails["Watts"] as? Int { adapterWatts = Double(w) }
            if let name = adapterDetails["Description"] as? String { adapterDescription = name }
        }

        return PowerInfo(
            isCharging: isCharging,
            isPluggedIn: isPluggedIn,
            adapterWatts: adapterWatts,
            currentWatts: currentWatts,
            voltage: voltage,
            amperage: amperage,
            batteryPercent: batteryPercent,
            adapterDescription: adapterDescription
        )
    }
}
