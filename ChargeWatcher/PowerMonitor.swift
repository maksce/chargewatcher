import Foundation
import IOKit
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

        // Voltage is reported in mV, amperage in mA. Some macOS versions omit these
        // from IOPS and only expose them via AppleSmartBattery in IORegistry.
        let battery = readBatteryRegistry()
        let voltageMV = numericValue(desc["Voltage"]) ?? battery["Voltage"]
        let amperageMA = numericValue(desc["Amperage"])
            ?? numericValue(desc["Current"])
            ?? battery["Amperage"]
            ?? battery["InstantAmperage"]

        let voltage = voltageMV.map { $0 / 1000.0 }
        let amperage = amperageMA.map { abs($0) / 1000.0 }

        var currentWatts: Double? = nil
        if let v = voltage, let a = amperage, isPluggedIn {
            currentWatts = v * a
        }

        // Adapter details — prefer the dedicated IOPS API which is more reliably populated
        // than the AdapterDetails sub-dictionary on the power-source entry.
        var adapterWatts: Double? = nil
        var adapterDescription: String? = nil
        let adapterDetails = (IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any])
            ?? (desc["AdapterDetails"] as? [String: Any])
        if let adapterDetails {
            adapterWatts = numericValue(adapterDetails[kIOPSPowerAdapterWattsKey])
            adapterDescription = (adapterDetails["Name"] as? String) ?? (adapterDetails["Description"] as? String)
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

    private static func numericValue(_ value: Any?) -> Double? {
        if let n = value as? NSNumber { return n.doubleValue }
        if let i = value as? Int { return Double(i) }
        if let d = value as? Double { return d }
        return nil
    }

    private static func readBatteryRegistry() -> [String: Double] {
        let match = IOServiceMatching("AppleSmartBattery")
        let service = IOServiceGetMatchingService(kIOMainPortDefault, match)
        guard service != 0 else { return [:] }
        defer { IOObjectRelease(service) }

        var props: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dict = props?.takeRetainedValue() as? [String: Any]
        else { return [:] }

        var out: [String: Double] = [:]
        for key in ["Voltage", "Amperage", "InstantAmperage"] {
            if let v = numericValue(dict[key]) { out[key] = v }
        }
        return out
    }
}
