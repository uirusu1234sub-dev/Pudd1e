# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

A MobileGestalt customization app for iPhone and iPad. Switch feature flags without a jailbreak and try settings and features that are normally hidden. Applying changes, backing up, and restoring all happen entirely on the device.

The interface is available in Japanese, English, Simplified Chinese, and Spanish, and can follow the system language. There are two IPAs: the current build (iOS 26 and later) uses the official Liquid Glass system materials, and the legacy build (iOS 16-25) shows the same screens and item order with that OS generation's system materials. Light and dark modes follow the system setting in both, and icons are SF Symbols.

[日本語](README.md)

## Features

| Category | Details |
| --- | --- |
| Presets | Low-update Always-On Display, Dynamic Island, home bar, Liquid Glass low power, charge limit, Apple Intelligence feature flags, device spoofing, and purpose-built packs |
| Key editor | Search (with Japanese names), edit, add, and remove every CacheExtra key. Favorites, change diffs, and profiles with JSON export/import are supported |
| Backups | Automatic backup before applying, plus manual backup creation, export, and restore. Writes are verified and change history is recorded |
| Respring | Restart SpringBoard from within the app. A prompt appears after applying or restoring, and it is also available from Home and Tools |
| Tools | Read-only file browser, app list and cache cleaning, battery and temperature, frame-rate measurement, refresh-rate info, wallpaper, PosterBoard pack storage and inspection, daemon disable-selection export, settings codes carried by the arrangement of blue particles (save, load, and camera capture), Dynamic Island always-on display (Live Activity), and feedback, diagnostics and logs |

## Requirements

| IPA | Supported OS | Notes |
| --- | --- | --- |
| `Pudd1e-<version>.ipa` (current) | iOS / iPadOS 26.0 or later | Liquid Glass, tab-bar bottom accessory |
| `Pudd1e-<version>-legacy.ipa` (legacy) | iOS / iPadOS 16.0-25.x | Same tabs and item order; the apply bar sits at the bottom of the screen |

- Both IPAs share the bundle ID `com.poth0le.app`. Moving to the current build after an OS upgrade reuses the same App ID and app data when signed with the same Apple ID
- Items that cannot work here stay visible, greyed out with the reason. For example, Liquid Glass low power needs iOS 26 or later, Apple Intelligence items need iOS 18.1 or later, and Dynamic Island always-on needs iOS 16.2 or later. If the selected access route cannot run on this OS, the related items grey out as well (switch back to Auto in Diagnostics or Settings)
- Selectable access routes are Auto / hotd0g / worse_query. bad_query, SparseRestore, BookRestore, MacDirtyCow, and KFD are listed greyed out with their documented OS ranges, but this app cannot use them. If a selected route is unavailable, the app never silently substitutes another route
- MobileGestalt read/write supports the iOS 27.3+ route. Available features depend on the device and OS
- Signing requires at least one usable App Group
- With LiveContainer on iOS 27.3+, at least one additional unused App Group is required; otherwise install the app standalone

## Installation

The IPAs are published at [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases).

1. Download the IPA for your OS (current for iOS 26 and later, the `-legacy` build for iOS 16-25)
2. Sign and install it with siboot, SideStore, AltStore, or similar. No computer is needed
3. On first launch, save your current state from the Backups tab

The Dynamic Island widget extension is included. To install with the extension kept, use one of these:

- **siboot**: run `siboot update` in a-Shell to get the latest version, then pick the IPA on the Install tab. The latest version rewrites the extension's ID to match the app when signing. Older versions can stop with a "does not match required prefix" error
- **SideStore / AltStore**: after picking the IPA, choose "Keep App Extensions (Use Main Profile)" when asked about extensions. "Remove App Extensions" installs the app, but Dynamic Island always-on will not work

Inside LiveContainer the extension does not run, so Dynamic Island always-on is not shown there. The bundle ID is fixed as `com.poth0le.app` across all versions and both IPAs. Signing with the same Apple ID and installing over the previous version does not consume a new App ID, and app data carries over. Changing the bundle ID in the signing tool, or signing with a different Apple ID, is treated as a different App ID.

## Usage

1. Choose items in Presets or Key Editor. Changes are staged first, not written immediately
2. Apply from the bar at the bottom. A backup is created automatically before applying
3. Respring from the prompt after applying. If nothing changes, restart the device
4. To revert, turn the preset off and apply, or restore from the Backups tab

## Updates

The app checks for new versions at launch (at most every 6 hours) and in Settings-style Software Update under Info, and notifies you with a tab badge and a Home notice. Download the IPA from the update screen and pass it to your signing tool via the share sheet. Only the same kind of IPA as the installed one (current / legacy) is ever downloaded. iOS does not allow an app to install an IPA directly.

## Notes

- Switching a feature flag does not make hardware-dependent features work. Device spoofing can affect Face ID, cameras, and more
- On LCD models without LTPO, the panel refresh rate itself cannot be lowered. The low-update Always-On mode only reduces lock-screen drawing updates; the backlight stays on, so it can use more battery than screen-off
- Pudd1e itself cannot sign with an Apple ID, pair with the device, install directly, or re-sign. Signing and installation require a dedicated tool such as AltLoad, SideStore, Feather, or LiveContainer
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
open Pudd1e.xcodeproj
```

## Credits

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
