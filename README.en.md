# poth0le

A MobileGestalt customization app for iPhone and iPad. Switch feature flags without a jailbreak and try settings and features that are normally hidden. Applying changes, backing up, and restoring all happen entirely on the device.

The interface is available in Japanese, English, Simplified Chinese, and Spanish, and can follow the system language. Liquid Glass uses the official iOS 26 system materials, light and dark modes follow the system setting, and icons are SF Symbols.

[日本語](README.md)

## Features

| Category | Details |
| --- | --- |
| Presets | Low-update Always-On Display, Dynamic Island, home bar, Liquid Glass low power, charge limit, Apple Intelligence feature flags, device spoofing, and purpose-built packs |
| Key editor | Search (with Japanese names), edit, add, and remove every CacheExtra key. Favorites, change diffs, and profiles with JSON export/import are supported |
| Backups | Automatic backup before applying, plus manual backup creation, export, and restore. Writes are verified and change history is recorded |
| Respring | Restart SpringBoard from within the app. A prompt appears after applying or restoring, and it is also available from Home and Tools |
| AI guide | Describe what you want in natural language and get guided to the matching preset, key, or screen. Guides you as a dedicated poth0le assistant. A built-in SLM (Qwen2.5-1.5B-Instruct; after a one-time ~1.1 GB download it works offline for free) by default, plus Apple Foundation Models on device and an optional OpenAI-compatible remote endpoint you configure yourself. It never connects to a personal account |
| IPA library | Store IPAs from files or URLs and inspect bundle ID, version, extensions, and signing profile. AltStore/SideStore sources can be loaded. Installation is handed off to a dedicated tool via the share sheet or URL scheme |
| App IDs and signing | Record consumed App IDs and when the next one frees up, see this app's signing expiry with a re-sign reminder, inspect provisioning profiles, and store a pairing file |
| Tools | Read-only file browser, app list and cache cleaning, device info, battery and temperature, frame-rate measurement, refresh-rate info, wallpaper and icon makers, PosterBoard pack storage and inspection, daemon list and disable-selection export, diagnostics and logs |

## Requirements

- iOS / iPadOS 26.0 or later
- MobileGestalt read/write supports the iOS 27.3+ route. Available features depend on the device and OS
- Signing requires at least one usable App Group
- With LiveContainer on iOS 27.3+, at least one additional unused App Group is required; otherwise install the app standalone

## Installation

The latest IPA is published at [poth0le-releases](https://github.com/uirusu1234sub-dev/poth0le-releases/releases).

1. Download the IPA
2. Sign and install it with SideStore, AltStore, Feather, LiveContainer, or similar. No computer is needed
3. On first launch, save your current state from Tools > Backups

The bundle ID is fixed as `com.poth0le.app` across all versions and the app contains no app extensions, so signing only ever needs this single App ID. Signing with the same Apple ID and installing over the previous version does not consume a new App ID, and app data carries over. Changing the bundle ID in the signing tool, or signing with a different Apple ID, is treated as a different App ID.

## Usage

1. Choose items in Presets or Key Editor. Changes are staged first, not written immediately
2. Apply from the bar at the bottom. A backup is created automatically before applying
3. Respring from the prompt after applying. If nothing changes, restart the device
4. To revert, turn the preset off and apply, or restore from Tools > Backups

## Updates

The app checks for new versions at launch (at most every 6 hours) and in Settings-style Software Update under Info, and notifies you with a tab badge and a Home notice. Download the IPA from the update screen and pass it to your signing tool via the share sheet. iOS does not allow an app to install an IPA directly.

## Notes

- Switching a feature flag does not make hardware-dependent features work. Device spoofing can affect Face ID, cameras, and more
- On LCD models without LTPO, the panel refresh rate itself cannot be lowered. The low-update Always-On mode only reduces lock-screen drawing updates; the backlight stays on, so it can use more battery than screen-off
- poth0le itself cannot sign with an Apple ID, pair with the device, install directly, or re-sign. Signing and installation require a dedicated tool such as AltLoad, SideStore, Feather, or LiveContainer
- Daemons cannot be disabled directly, and PosterBoard packs cannot be applied directly. Selections and packs are handed off to tools that use pairing and a dedicated transport
- There is no guest-app container runtime
- Battery maximum capacity and cycle count are unavailable without a jailbreak
- MobileGestalt plists, pairing files, and certificates contain device identifiers and secrets. Do not share them externally
- Use only on devices you own, at your own risk

## Building

Generate the project with [XcodeGen](https://github.com/yonaskolb/XcodeGen) and build:

```sh
brew install xcodegen
xcodegen generate
open poth0le.xcodeproj
```

## Credits

- Built-in SLM runtime: llama.cpp (MIT License), LlamaSwift (MIT License)
- Built-in SLM model: Qwen2.5-1.5B-Instruct (Qwen team, Apache License 2.0). The model file is downloaded from the official source on first use and verified by SHA-256

- MobileGestalt access layer: adapted with reference to [GestaltX](https://github.com/huami1314/GestaltX) (huamidev, GPL-3.0)
- hotd0g: [lostfnm](https://github.com/lostfnm/hotd0g); worse_query: forcequitOS / Taj C
- Key mappings: MGKeys / Nugget
- Respring: NeoSpring (technique by neonmodder123, Swift implementation by skadz108, [rooootdev/neospring](https://github.com/rooootdev/neospring)), adapted from [Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) and GestaltX (GPL-3.0)
- UI patterns: implemented with official APIs, referencing [GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet) (MIT) and sk1gl4a/LiquidGlass-SwiftUI-Showcase (MIT)
- Settings rows: adapted from [rryam/ErabiKit](https://github.com/rryam/ErabiKit) (MIT)
- Icon dimensions: referenced sparrowcode/SettingsIconGenerator (MIT); symbol names verified with Nirma/SFSymbol (MIT) and Rspoon3/SFSymbols (MIT)
- Feature comparison research: GestaltX, Erosion, WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore, AltLoad, Feather, and LiveContainer. See each repository for its license and credits

## License

[GNU GPL v3](LICENSE)

For security research and educational purposes only.
