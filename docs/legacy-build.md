# Pudd1e two-IPA build

One code base, two IPAs per version. The operation flow is
identical in both: same five tabs in the same order
(Home / Presets / Tools / Backups / Info), same item order,
same settings location (round button at the top-right of tab
roots), same stage-then-apply flow. Only the system material
and availability differ.

| | Current | Legacy |
| --- | --- | --- |
| File | `Pudd1e-<version>.ipa` | `Pudd1e-<version>-legacy.ipa` |
| OS | iOS / iPadOS 26.0+ | iOS / iPadOS 16.0-25.x |
| Target | `Pudd1e` + `Pudd1eWidgets` | `Pudd1eLegacy` + `Pudd1eWidgetsLegacy` |
| Flag | — | `LEGACY_OS` |
| Bundle IDs | `com.poth0le.app`, `com.poth0le.app.widgets` | same |
| Tab bar | Liquid Glass capsule, minimize on scroll, bottom accessory apply bar | System tab bar of the OS, apply bar in the bottom safe area |
| Row icons | Liquid Glass plates | Flat system-colour plates, same size/radius |
| Empty states | `ContentUnavailableView` | Same layout, hand-built (API is iOS 17+) |
| Haptics | `sensoryFeedback` | Selection haptic (API is iOS 17+) |

The legacy floor is iOS 16.0 because the UI is built on
NavigationStack, LabeledContent, PhotosPicker, ShareLink and
presentation detents (all iOS 16). Live Activities need
iOS 16.2, so Dynamic Island always-on is greyed out on
iOS 16.0 instead of raising the floor. SF Symbols newer than
the running OS fall back to a close older glyph
(`compatSymbol` in Capability.swift) instead of blank plates.

## Greyed-out menus

Menus never disappear between builds. Anything that cannot
work here stays in place, greyed out, with a short reason
(`Capability` in Capability.swift):

- OS floors: Liquid Glass low power (iOS 26+), Apple
  Intelligence items (iOS 18.1+), Camera Control (iOS 18+),
  Action Button (iOS 17+), Dynamic Island always-on (iOS 16.2+).
- Selected access route: if the selected route cannot run on
  this OS (worse_query on iOS 27.3+, or a catalogue-only route
  stored by another build), access-dependent menus (key
  editor, file browser, apps & cache, device spoofing, preset
  toggles, home reload/backup/restore, backup create/restore,
  individual settings) grey out with the reason. Diagnostics
  and Settings stay enabled so the route can be switched back
  to Auto.

## Access routes

Selectable: Auto / hotd0g / worse_query (worse_query greyed
out on iOS 27.3+). bad_query, SparseRestore, BookRestore,
MacDirtyCow and KFD are listed in Settings and Diagnostics
greyed out with their documented OS ranges; this app does not
implement them. Acquiring with a catalogue-only route
selected stops safely (`GXMGTokenErrorRouteUnavailable`)
instead of silently substituting another route.

## Updates

`update.json` carries a `variants` map (`current` / `legacy`)
next to the legacy top-level `ipaURL` (current build, for old
app versions). Each build only downloads its own variant;
manifests without `variants` are accepted only by the current
build. A manifest with no usable IPA for the running build
(other variant only, swapped file name, minimum OS above the
device) reads as "no update here", never as an error and
never as the other IPA. GitHub Releases assets are matched
by exact file name (`Pudd1e-<version>.ipa` vs
`Pudd1e-<version>-legacy.ipa`). Cached updates record their
variant; a mismatch is dropped and rechecked immediately
instead of waiting out the launch throttle. Opening the
Software Update screen always checks; only launch checks are
throttled to once per six hours. A found update shows the
Info tab badge, the Home notice and one local notification
per version and build. Downloads refuse non-200 responses,
so an unpublished file is never saved as an IPA.

## Release checklist (next update: version 27, 2027-01-01)

Template: `update.example.json` in the source repository is
already the version 27 manifest to publish (version, build,
notes, both variant URLs, releasedAt). Publish in this
order so no installed app can detect a version whose IPA is
not downloadable yet:

1. Push the source, then build both targets (workflow does
   this and verifies Bundle IDs and MinimumOSVersion 26.0 /
   16.0). Rebuild rather than reusing earlier confirmation
   IPAs if the code changed after they were built. Confirm
   both IPAs are the same version and build. The test IPA
   handed out before release is version 27 build 15, so the
   published build must be 16 or higher (update.example.json
   already says 16) for Software Update to detect it; bump
   CURRENT_PROJECT_VERSION in project.yml accordingly and
   keep MARKETING_VERSION exactly "27" in both.
2. Publish both IPAs in Pudd1e-releases, latest version only:
   `Pudd1e-27.ipa` and `Pudd1e-27-legacy.ipa`, plus
   the matching GitHub Release with both assets. Delete the
   previous version's IPAs, Release and tag.
3. Open both raw IPA URLs from `update.example.json` and
   confirm they answer 200 with the expected file sizes.
4. Only then copy `update.example.json` to `update.json` in
   Pudd1e-releases. Keep the top-level `ipaURL` pointing at
   the current IPA (installed 2.12.0 and older read only
   that), keep both `variants` entries, and set
   `releasedAt` to the actual publish date if it moved.
5. Fetch the published `update.json` without authentication
   and confirm version/build and both URLs.
6. Verify on device: from 2.12.0, Software Update detects
   version 27 and downloads the current IPA; legacy launch, tab
   order, settings button placement, greyed items, route
   switching, update download picking the legacy IPA.
