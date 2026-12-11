# Worktide

A calm day planner for Mac and iPhone. Plan the day on your Mac, keep it on your desk on your iPhone, and focus with an orb that grows as you finish tasks.

![Worktide on a desk](docs/app-store/v1.0/iphone-6.9/iPhone%2001-desk.png)

<p>
  <img src="docs/app-store/v1.0/iphone-6.9/iPhone%2002-list.png" width="32%" alt="The day's tasks on project cards">
  <img src="docs/app-store/v1.0/iphone-6.9/iPhone%2003-focus.png" width="32%" alt="Focus mode with the orb timer">
  <img src="docs/app-store/v1.0/iphone-6.9/iPhone%2005-orb.png" width="32%" alt="Six stages of the orb">
</p>

- **Mac:** tasks by project, a schedule for the day, keyboard for everything.
- **iPhone:** the day's tasks on cards; tap to tick, swipe right for tomorrow, swipe left to delete, hold to move.
- **Focus:** both devices go quiet together; the list can only be ticked off, and the orb shows the focus time.
- **Private:** no account, no ads, no tracking. The plan syncs through the user's own iCloud (CloudKit).

**Status:** in TestFlight, App Store release coming. Support: <https://apps-legal.nace-bertoncelj-cf8.workers.dev/worktide/support/> · Privacy: <https://apps-legal.nace-bertoncelj-cf8.workers.dev/worktide/>

## Run it

Requirements: Xcode 26 or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen), macOS 15 / iOS 18 targets.

> **Note:** the app depends on the Berna design system, a **private** Swift package. Without access to it the project will not build. The code is public to read, not to build.

```sh
# The Berna design system package must sit beside this folder:
#   BernaDigital/Worktide
#   BernaDigital/Berna-Design_System
brew install xcodegen
xcodegen generate
open Worktide.xcodeproj
```

Schemes: `WorktideMac` (with unit tests) and `WorktidePhone` (with UI tests). iCloud sync needs a signed build on a device or simulator signed in to iCloud; the tests run without it.

## Keys

There are none. The app talks only to the user's private iCloud database, so no API keys or secrets are needed. Signing uses the team set in `project.yml`.

## Project notes

- `docs/ONBOARDING.md`: decisions that are settled.
- `docs/SESSIONS.md`: log of each working session, newest first.
- `docs/APP-STORE.md`: App Store Connect texts.

Designed by BernaDigital.
