# Pudd1e

<p align="center"><img src="docs/icon-light.png" width="160" alt="Pudd1e"></p>

A MobileGestalt customization app for iPhone and iPad. Switch feature flags without a jailbreak and try settings and features that are normally hidden. Applying changes, backing up, and restoring all happen entirely on the device.

The first public release is **27**, planned for January 1, 2027.

The interface is available in Japanese, English, Simplified Chinese, and Spanish, and can follow the system language. Light and dark modes follow the system setting, icons are SF Symbols, and the app icon has a transparent background in both light and dark variants.

Almost every feature works offline. The internet is needed only for checking for and downloading software updates, sending feedback, language feedback and feature-test results, and network diagnostics. When you are offline, those screens say so and every other feature works as usual. Wi-Fi file sharing stays within the same Wi-Fi network and needs no internet connection.

[日本語](README.md)

## Features

| Category | Details |
| --- | --- |
| Presets | Always-On Display, Dynamic Island, always-render Dynamic Island, home bar, Liquid Glass low power, charge limit, Apple Intelligence feature flags, DisplayPort output, Audio Mix, FaceTime Spatial Audio, Apple Pencil, iPadOS interface (Medusa), on-device Siri, Audio Intelligence, Personal Translator, Photos Clean Up, Handwriting Synthesis, always-listening Hey Siri, region codes, subtypes, internal settings bundle, Store Demo Mode, device spoofing, and purpose-built packs grouped one level down |
| Key editor | Opened from the bottom of Presets. Search (with Japanese names), edit, add, and remove every CacheExtra key. The value type can be changed between string, number, and boolean, and dictionary, array, data, and date values can be edited in plist form. Individual Settings shows every CacheExtra item plus the top-level MobileGestalt items (read-only). Favorites are supported |
| Individual settings | Opened from Tools > Management. Switch every Gestalt item one by one. Boolean values use toggles; string and number values are edited by typing. Exclusive items such as the region code use a picker |
| Change review | Before applying, see a list of what changes from what to what. Each change can be cancelled individually |
| Backups | A backup is created automatically before any setting is changed. Manual backup creation, export, and restore are also available. Writes are verified and change history is recorded |
| Respring | Restart SpringBoard from within the app. A prompt appears after applying or restoring, and it is also available from Home and Tools |
| Tools | File browser (browse and edit plist, SQLite, text and Hex files, and compress or extract ZIP files; a backup is created automatically before each change and can be restored from the file screen), app list and cache cleaning, wallpaper (inspection and creation), profiles and setup codes unified in one item (share the same settings by saving them with a name, as JSON, as a string, or with Pudd1eShare; inside the large Pudd1eShare frame, fine blue grains, all one size, gather into a slowly turning sphere, with the settings also written into a 128 by 214 grid of fine background pixels behind the sphere, two bits per pixel in colour differences too subtle to pick out, repeated more often the shorter the settings code is and carrying error correction, so the other iPhone's camera can read them even where the turning grains cover them; press Pudd1eShare on the sending side and bring the receiving iPhone, with Pudd1e open, close: it receives the settings over Bluetooth automatically with no action on that side, the sending screen is always in light appearance and the same sphere keeps turning in three dimensions while it waits; pointing the other iPhone's camera at the fine background pixels behind it reads them continuously as video with no shutter press, and once read, the circle's edge turns green and it moves on by itself, and the round sphere is sucked into the centre once the transfer starts, while grains stream in to form the round sphere on the receiving iPhone, with smooth ease-in-out motion, seamless joins between phases, and natural glass and air sound effects, and restoration is staged only after confirmation on the receiving side; reading the fine background pixels or an older blue-particle pattern by pointing the camera plays a full-display effect in which the pictured screen warps smoothly as blue grains stream in to form the sphere, with natural sound effects; a string or JSON is also automatically detected as a profile or a setup code and restored; the items from the settings most recently read stay on Home until another set is read), feedback (including Feature Tests, a checklist that opens every feature so results and memos can be recorded, reviewed, and sent anonymously), diagnostics, and logs |
| Customization | Status bar editing, app badge editing, Wallet card artwork, passcode and dialer themes, icon themes and home screen layout, hidden settings toggles, AirDrop Everyone always on, CarPlay wallpaper, installed wallpaper export, app launch images and sounds, configuration profile items and OTA update blocking, shortcut banner removal and hidden system apps, and Liquid Glass settings (highlights, disabling, and other apps). A backup is created automatically before each change and can be restored from each screen |
| More Tools | App data backup and transfer, evacuating app data before signing expires, splash ad cache blocking, Wi-Fi file sharing (choose files, photos, videos and captures into the shared folder and open or download them from a browser on a computer on the same Wi-Fi; PIN protected, stops automatically after ten minutes and when you leave the screen), storage analysis and duplicate finding, crash logs, system ringtone import, voice memo and Safari bookmark export, network diagnostics, and Shortcuts (choose the Dynamic Island type, presets, individual settings, key editing and profiles, with writing permission and confirmation) |
| Workshops and Audit | per-app partial reset, per-app language and region, in-app web data audit and per-site removal, configuration profile workshop, alternate icon (light and dark only), lock screen footnote and display items, lock screen behavior, home screen and notification extras, messages archive, search and export, photo library originals audit and export, voicemail and call history export, podcast and music statistics and export, and sensor workshop. A backup is created automatically before each change and can be restored from each screen. Widgets, controls and Live Activity are not included because they would consume another App ID |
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

The IPA is published at [Pudd1e-releases](https://github.com/uirusu1234sub-dev/Pudd1e-releases/releases). The first public release, 27, is planned for January 1, 2027.

1. Download the IPA
2. Sign and install it with siboot, SideStore, AltStore, or similar. No computer is needed
3. On first launch, save your current state from the Backups tab

No app extension is included, so one App ID is enough. Changing the bundle ID in the signing tool, or signing with a different Apple ID, is treated as a different App ID.

## Usage

1. Choose items in Presets, in the Key Editor at the bottom of Presets, or in Individual Settings under Tools > Management. Changes are staged first, not written immediately
2. Tap the count at the bottom to review the before-and-after list
3. Apply from the bar at the bottom. A backup is created automatically before the change
4. Respring from the prompt after applying. If nothing changes, restart the device
5. To revert, turn the preset off and apply, or restore from the Backups tab

Individual settings cannot be edited until "Enable Dangerous Items" is turned on in Settings.

## Version numbering

The first public release is 27. After that, versions follow the release date as `27.<month>.<release number within that month>`. For example, the third release in February 2027 is `27.2.3`. Test builds add `Beta 1`, `Beta 2`, and so on after that (for example `27 Beta 2` and `27.2.3 Beta 4`).

## Updates

The app checks for new versions at launch (at most every 6 hours) and in Info > Software Update, and notifies you with a tab badge and a Home notice. Download the IPA from the update screen and pass it to your signing tool via the share sheet. iOS does not allow an app to install an IPA directly.

## Feedback

Feedback can be sent anonymously from within the app: type it and send, without opening a web page. The exact contents can be reviewed before sending, and logs and analysis (access route, connection state, the connection diagnostics shown on the Diagnostics screen, change history and the like) can be sent along. Logs and analysis are attached only after device identifiers, paths, profile names and the like are redacted, and MobileGestalt contents themselves are not sent. Whether to attach them can be switched on the screen. If feature-test results have been recorded, those results and memos are sent along automatically with the feedback (the full text is shown on the review screen before sending); with none recorded, only the feedback itself is sent.

On screens with text input, the down-chevron button above the keyboard hides the keyboard. Scrolling the screen also dismisses it.

Translation mistakes and wording fixes can be sent from Language Feedback, a separate item from ordinary feedback. Write the language, the place or screen, the current wording, the suggested wording and any details, review the full text, and send it anonymously. Logs, analysis and feature-test results are not attached.

Beta builds also contain Automatic Tests. The app itself automatically judges every item: all previously reported problems and standing instructions. The results are sent along whenever feedback is sent. They do not appear in release versions.

The Reading Test in beta builds reads the background pixels or the blue-particle pattern from a chosen photo and shows only the result, without changing settings. It does not appear in release versions.

Effect Playback in beta builds plays the Pudd1eShare sending and receiving effects and the after-camera-read effect over the whole display, with sending going from the sphere turning in three dimensions to the round sphere being sucked in, receiving streaming back into the round sphere, and the pictured screen opening back outward after a camera read, smooth ease-in-out motion and natural sound effects, on purpose on a single iPhone. The connection, sucked-in, streaming-in, completion and failure sounds can also be played on their own. Nothing is actually shared or read, and no settings are changed. It does not appear in release versions.

Feedback also contains Feature Tests. Every feature can be opened and marked (not checked, works, or problem) with a memo; the progress, every result, and every memo can be reviewed before sending them anonymously through the same route. Logs and analysis can be attached the same way. Sending just the results is unavailable until at least one result or memo has been recorded, and recorded results and memos are also sent along automatically whenever feedback is sent.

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
- Respring: NeoSpring (technique by neonmodder123, Swift implementation by skadz108, [rooootdev/neospring](https://github.com/rooootdev/neospring)), adapted from [Nouvborne/Ketamine](https://github.com/Nouvborne/Ketamine) and GestaltX (GPL-3.0)
- UI patterns: implemented with official APIs, referencing [GonzaloFuentes28/LiquidGlassCheatsheet](https://github.com/GonzaloFuentes28/LiquidGlassCheatsheet) (MIT) and sk1gl4a/LiquidGlass-SwiftUI-Showcase (MIT)
- Settings rows: adapted from [rryam/ErabiKit](https://github.com/rryam/ErabiKit) (MIT)
- Icon dimensions: referenced sparrowcode/SettingsIconGenerator (MIT); symbol names verified with Nirma/SFSymbol (MIT) and Rspoon3/SFSymbols (MIT)
- Sound effects: edited from “Deep Whoosh #1” by [Kinoton](https://freesound.org/people/Kinoton/sounds/351256), “glass chimes loop” by [arseniiv](https://freesound.org/people/arseniiv/sounds/260017), “ANI - Champagne flute - Hard 1a” by [ani_music](https://freesound.org/people/ani_music/sounds/198388), and “Thud2” by [BMacZero](https://freesound.org/people/BMacZero/sounds/96137), all CC0
- Feature comparison research: GestaltMoon, GestaltX, Erosion, WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore, AltLoad, Feather, and LiveContainer. See each repository for its license and credits

## License

[GNU GPL v3](LICENSE)

For security research and educational purposes only.
