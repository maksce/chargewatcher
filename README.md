# ChargeWatcher

A lightweight macOS menu bar app that shows your charger's wattage in real time.

![macOS](https://img.shields.io/badge/macOS-13%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![License](https://img.shields.io/badge/license-MIT-green)

---

## Features

- **Live wattage** — shows adapter power (e.g. `⚡ 96W`) directly in the menu bar
- **Detailed breakdown** — voltage, amperage, current draw, and battery percentage in a click-away panel
- **Auto-refresh** — updates every 2 seconds without any manual interaction
- **Minimal footprint** — no dock icon, no background agents, no telemetry

## Screenshot

> Menu bar: `⚡ 96W`
>
> Dropdown panel:
> ```
> ⚡ Charging
> ────────────────────────
> Adapter Power    96 W
> Current Draw     87.3 W
> Voltage          20.05 V
> Amperage         4.354 A
> Battery          73%
> ────────────────────────
> Refresh          Quit
> ```

## Requirements

- macOS 13 Ventura or later
- Xcode 15+ (to build from source)

## Installation

### Build from source

```bash
git clone https://github.com/maksce/chargewatcher.git
cd chargewatcher
open ChargeWatcher.xcodeproj
```

Press `⌘R` in Xcode to build and run.

### Manual build via terminal

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project ChargeWatcher.xcodeproj \
             -scheme ChargeWatcher \
             -configuration Release \
             build
```

The built app will appear in `~/Library/Developer/Xcode/DerivedData/ChargeWatcher-*/Build/Products/Release/`.

## How it works

ChargeWatcher reads power source data directly from the macOS **IOKit** framework via `IOPSCopyPowerSourcesInfo`. No third-party dependencies.

- **Adapter wattage** is read from `AdapterDetails.Watts` (available on Apple Silicon Macs and most modern Intel Macs)
- **Current draw** is calculated from `Voltage × Amperage` from raw IOKit readings as a fallback
- Data is polled every 2 seconds on a background timer

## Contributing

Contributions are welcome. Please open an issue first to discuss what you'd like to change.

See [CONTRIBUTING.md](.github/CONTRIBUTING.md) for guidelines.

## License

[MIT](LICENSE)
