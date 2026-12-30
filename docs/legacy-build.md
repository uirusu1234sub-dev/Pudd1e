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
build. GitHub Releases assets are matched by exact file name
(`Pudd1e-<version>.ipa` vs `Pudd1e-<version>-legacy.ipa`).
Cached updates record their variant and are dropped if it
does not match the running build.

## Release checklist (next update)

1. Build both targets (workflow does this and verifies Bundle
   IDs and MinimumOSVersion 26.0 / 16.0).
2. Publish both IPAs in Pudd1e-releases, latest version only.
3. Update `update.json` with both variant URLs.
4. Verify on device: legacy launch, tab order, settings
   button placement, greyed items, route switching, update
   download picking the legacy IPA.
