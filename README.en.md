# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

A MobileGestalt customization app for iPhone and iPad. Switch feature flags without a jailbreak and try settings and features that are normally hidden. Applying changes, backing up, and restoring all happen entirely on the device.

The first public release, **27**, was published on January 1, 2027. **27.1 Beta 1** is available as a pre-release. **27.1 Beta 4** has not been released yet.

The interface is available in Japanese, English, Simplified Chinese, and Spanish, and can follow the system language. Light and dark modes follow the system setting, icons are SF Symbols, and in the next version (not yet released) SF Symbols in settings rows, labels, empty states, buttons and elsewhere share hierarchical gradient rendering, while the tab bar, toolbars, sheets and floating controls use the system Liquid Glass material, and the app icon uses background-free layered Liquid Glass artwork adjusted to keep its shape and tones in light, dark and the Home Screen tinted appearance.

The next version (not yet released) reads information on the device faster: access grants are kept and reused and common locations are acquired ahead of time, so opening each screen no longer restarts acquisition. Current values are still read fresh from the real files every time. File scans now use one prefetched pass, and duplicate hashing and backup lists load in parallel, so storage analysis, exports and file browsing wait less.

Almost every feature works offline. The internet is needed only for checking for and downloading software updates, sending feedback, language feedback and feature-test results, and network diagnostics. When you are offline, those screens say so and every other feature works as usual. Wi-Fi file sharing stays within the same Wi-Fi network and needs no internet connection.

[日本語](README.md)

## Articles

- [Pudd1e Notes (blog)](https://pudd1e-notes.blogspot.com/)
- [note (Japanese)](https://note.com/pudd1e_notes/n/n1cbcc1d1c7bc)

## Features

| Category | Details |
| --- | --- |
| Presets | Always-On Display, Dynamic Island, always-render Dynamic Island, home bar, Liquid Glass low power, charge limit, Apple Intelligence feature flags, DisplayPort output, Audio Mix, FaceTime Spatial Audio, Apple Pencil, iPadOS interface (Medusa), on-device Siri, Audio Intelligence, Personal Translator, Photos Clean Up, Handwriting Synthesis, always-listening Hey Siri, region codes, subtypes, internal settings bundle, Store Demo Mode, device spoofing, and purpose-built packs grouped one level down |
| Key editor | Opened from the bottom of Presets. Search (with Japanese names), edit, add, and remove every CacheExtra key. The value type can be changed between string, number, and boolean, and dictionary, array, data, and date values can be edited in plist form. Favorites are supported |
| Change review | Before applying, see a list of what changes from what to what. Each change can be cancelled individually |
| Backups | A backup is created automatically before any setting is changed. Manual backup creation, export, and restore are also available. Writes are verified and change history is recorded |
| Respring | Restart SpringBoard from within the app. A prompt appears after applying or restoring, and it is also available from Home and Tools |
| Tools | File browser (browse and edit plist, SQLite, text and Hex files, and compress or extract ZIP files; a backup is created automatically before each change and can be restored from the file screen), app list and cache cleaning (27.1 Beta 4, not yet released; every app with its icon and display name, sorted by name, developer or install date, opening the app when chosen — some apps cannot be opened), wallpaper (inspection and creation), profiles and settings codes unified in one item (share the same settings by saving them with a name, as JSON, as a string, or with Pudd1eShare; press the large Pudd1eShare frame on the sending side and bring the receiving iPhone, with Pudd1e open, close: it receives the settings over Bluetooth automatically with no action on that side; the sending and receiving screens show their state with SF Symbols and progress, with natural sound effects for connecting, sharing, completion and failure; restoration is staged only after confirmation on the receiving side; a string or JSON is also automatically detected as a profile or a settings code and restored; the items from the settings most recently received stay on Home until another set is received), importing modification recipes (27.1 Beta 1, pre-release; in Tools > Management; supports Cowabunga Lite “.cowperation” files and PureKFD “.purekfd” packages or “tweak.json”, shows every file and key change from its current value to the new one before applying, never applies anything outside the reachable area (Library, Containers, Media) or unsupported operations, and keeps every target file before applying so it can be restored), feedback, and more |
| Customization | Status bar editing, app badge editing, Wallet card artwork, passcode and dialer themes, icon themes and home screen layout, hidden settings toggles, AirDrop Everyone always on, CarPlay wallpaper, installed wallpaper export, app launch images and sounds, configuration profile items and OTA update blocking, shortcut banner removal and hidden system apps (27.1 Beta 4, not yet released; the banner button sits inside the notification banner section instead of floating over the list, and the app list shows every app with its icon and display name, sorted by name, developer or install date, opening the app when chosen — some apps cannot be opened), Liquid Glass settings (highlights, disabling, and other apps), and animation speed (27.1 Beta 1, pre-release; presets and a slider from 0.10 to 2.00, restoring the exact previous state; a respring or restart is needed, and whether current iOS versions honour it is unconfirmed). A backup is created automatically before each change and can be restored from each screen |
| More Tools | App data backup and transfer, evacuating app data before signing expires, splash ad cache blocking, Screen Time disabling (27.1 Beta 1, pre-release; moves the two settings files aside so they cannot load after a restart, keeps the originals inside the app, and can restore them; a restart is needed), display resolution changing (27.1 Beta 1, pre-release; presets for every iPhone and iPad plus manual values, restoring the exact previous state; a respring or restart is needed), iPad display settings (27.1 Beta 1, pre-release; iPad only; fixed tab bar, Stage Manager over AirPlay, Dock and recent-window visibility, and window options; turning an item off returns it to the system default; a respring or restart may be needed), alerts and sharing behaviour (27.1 Beta 1, pre-release; in Tools under Management; switches for hiding the No SIM Card alert, showing notification banners while screen sharing, and disabling App Switcher snapshots; turning an item off removes it and returns to the standard behaviour; a respring or restart may be needed), Apple Watch pairing compatibility (27.1 Beta 1, pre-release; in Tools under Management; raise the maximum compatibility version to try pairing a newer watchOS, or lower the minimum to try pairing an older Apple Watch; pairing may fail or an existing pairing may break, and far-apart generations may not work at all; the exact previous state can be restored; reopening the Watch app or a restart is needed), font profile creation (27.1 Beta 1, pre-release; in Tools under Create; choose TrueType and OpenType fonts to create a configuration profile that adds fonts apps can use when installed in Settings; it does not replace the system font), Wi-Fi file sharing (choose files, photos, videos and captures into the shared folder and open or download them from a browser on a computer on the same Wi-Fi; PIN protected, stops automatically after ten minutes and when you leave the screen), storage analysis and duplicate finding, crash logs, system ringtone import, voice memo and Safari bookmark export, network diagnostics, an encrypted file vault (27.1 Beta 1, pre-release; in More Tools; encrypts files with a password inside the app and decrypts them with the password when taking them out; a forgotten password means the contents cannot be recovered), and Shortcuts (choose the Dynamic Island type, presets, individual settings, key editing and profiles, with writing permission and confirmation) |
| Workshops and Audit | per-app partial reset, per-app language and region, in-app web data audit and per-site removal, configuration profile workshop, lock screen footnote and display items, lock screen behavior, home screen and notification extras, messages archive, search and export, photo library originals audit and export, voicemail and call history export, podcast and music statistics and export, and sensor workshop. A backup is created automatically before each change and can be restored from each screen. Widgets, controls and Live Activity are not included because they would consume another App ID |
| Settings | From the settings button at the top right, change the language, appearance, the Pudd1e icon (no background; three ripple icons and three surface colours, with tinted-appearance tones), dangerous-item enablement, and more |
| Info | Shows the version, license, supported OS, and creator (Planet Mantis) |

The always-render Dynamic Island setting keeps Dynamic Island itself drawn even when nothing is shown. A respring is needed for it to take effect.

## Requirements

- iOS / iPadOS **26.0 or later**
- There is one IPA: `Pudd1e-<version>.ipa`
- The bundle ID is `com.poth0le.app`, fixed across all versions. Signing with the same Apple ID and installing over the previous version reuses the same App ID and keeps app data
- Selectable access routes are Auto / hotd0g / worse_query. If unsure, leave it on Auto
- MobileGestalt read/write supports the iOS 27.3+ route. Available features depend on the device and OS
- Signing requires at least one usable App Group
- With LiveContainer on iOS 27.3+, at least one additional unused App Group is required; otherwise install the app standalone

## Installation

The IPA is published at [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases). The latest release is [Pudd1e 27](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases/download/v27/Pudd1e-27.ipa).

1. Download the IPA
2. Sign and install it with siboot, SideStore, AltStore, or similar. No computer is needed
3. On first launch, save your current state from the Backups tab

No app extension is included, so one App ID is enough. Changing the bundle ID in the signing tool, or signing with a different Apple ID, is treated as a different App ID.

## Usage

1. Choose items in Presets or in the Key Editor at the bottom of Presets. Changes are staged first, not written immediately
2. Tap the count at the bottom to review the before-and-after list
3. Apply from the bar at the bottom. A backup is created automatically before the change
4. Respring from the prompt after applying. If nothing changes, restart the device
5. To revert, turn the preset off and apply, or restore from the Backups tab

## Version numbering

The first public release is 27. After that, versions follow the release date as `27.<month>.<release number within that month>`. For example, the third release in February 2027 is `27.2.3`. Test builds add `Beta 1`, `Beta 2`, and so on after that (for example `27 Beta 2` and `27.2.3 Beta 4`).

## Updates

The app checks for new versions at launch (at most every 6 hours) and in Info > Software Update. Beta builds also look at GitHub pre-releases as update candidates, while release builds never offer a beta as an update. It notifies you with a tab badge and a Home notice. Download the IPA from the update screen and pass it to your signing tool via the share sheet. iOS does not allow an app to install an IPA directly.

## Feedback

Feedback can be sent anonymously from within the app: type it and send, without opening a web page. The exact contents can be reviewed before sending, and logs and analysis (access route, connection state, connection diagnostics, change history and the like) can be sent along. Logs and analysis are attached only after device identifiers, paths, profile names and the like are redacted, and MobileGestalt contents themselves are not sent. Whether to attach them can be switched on the screen. If feature-test results have been recorded, those results and memos are sent along automatically with the feedback (the full text is shown on the review screen before sending); with none recorded, only the feedback itself is sent. Long reports are sent as several numbered emails, with the main text first and test results, logs and other details following.

On screens with text input, the down-chevron button above the keyboard hides the keyboard. Scrolling the screen also dismisses it.

Translation mistakes and wording fixes can be sent from Language Feedback, a separate item from ordinary feedback. Write the language, the place or screen, the current wording, the suggested wording and any details, review the full text, and send it anonymously. Logs, analysis and feature-test results are not attached.

Automatic Tests are also included. The app itself automatically checks that each of its items works correctly. The results are sent along whenever feedback is sent. Automatic Tests, Feature Tests, diagnostics, logs, device information, Quick Start, Effect Playback and the Reading Test live only inside Tools > Developer and do not appear on the ordinary screens. Beta builds also carry a Beta Checklist inside Developer (27.1 Beta 4, not yet released): that beta's changes and the points to check on a device, numbered, with results and memos that can be saved and shared. It never appears in a release build.


Developer also contains Feature Tests. Every feature can be opened and marked (not checked, works, or problem) with a memo; the progress, every result, and every memo can be reviewed before sending them anonymously through the same route. Logs and analysis can be attached the same way. Sending just the results is unavailable until at least one result or memo has been recorded, and recorded results and memos are also sent along automatically whenever feedback is sent.

## Notes

- Switching a feature flag does not make hardware-dependent features work. Device spoofing can affect Face ID, cameras, and more
- On LCD models without LTPO, the panel update rate itself cannot be lowered. With Always-On Display the backlight stays on, so it can use more battery than screen-off
- Pudd1e itself cannot sign with an Apple ID, pair with the device, install directly, or re-sign. Signing and installation require a dedicated tool such as AltLoad, SideStore, Feather, or LiveContainer
- There is no guest-app container runtime
- Maximum battery capacity and cycle count cannot be obtained without a jailbreak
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

- Creator: Planet Mantis
- MobileGestalt access layer: adapted with reference to [GestaltX](https://github.com/huami1314/GestaltX) (huamidev, GPL-3.0)
- hotd0g: [lostfnm](https://github.com/lostfnm/hotd0g); worse_query: forcequitOS / Taj C
- Key mappings: MGKeys / Nugget
- Always-render Dynamic Island setting key: referenced from the Samae and Nugget (GPL-3.0) catalogues
- Animation speed key and range: referenced from Cowabunga Lite (GPL-3.0)
- Alerts and sharing behaviour keys: referenced from the Facet catalogue (GPL-3.0)
- Apple Watch pairing compatibility keys and method: referenced from Facet (GPL-3.0)
- Screen Time disabling method: referenced from Samae (GPL-3.0)
- Respring: NeoSpring (technique by neonmodder123, Swift implementation by skadz108, [rooootdev/neospring](https://github.com/rooootdev/neospring)), adapted from [Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) and GestaltX (GPL-3.0)
- UI patterns: implemented with official APIs, referencing [GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet) (MIT) and sk1gl4a/LiquidGlass-SwiftUI-Showcase (MIT)
- Settings rows: adapted from [rryam/ErabiKit](https://github.com/rryam/ErabiKit) (MIT)
- Icon dimensions: referenced sparrowcode/SettingsIconGenerator (MIT); symbol names verified with Nirma/SFSymbol (MIT) and Rspoon3/SFSymbols (MIT)
- Sound effects: edited from “Deep Whoosh #1” by [Kinoton](https://freesound.org/people/Kinoton/sounds/351256), “glass chimes loop” by [arseniiv](https://freesound.org/people/arseniiv/sounds/260017), “ANI - Champagne flute - Hard 1a” by [ani_music](https://freesound.org/people/ani_music/sounds/198388), and “Thud2” by [BMacZero](https://freesound.org/people/BMacZero/sounds/96137), all CC0
- Feature comparison research: GestaltMoon, GestaltX, Erosion, WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore, AltLoad, Feather, and LiveContainer. See each repository for its license and credits

## License

[GNU GPL v3](LICENSE)

For security research and educational purposes only.
