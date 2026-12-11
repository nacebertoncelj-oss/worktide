# Worktide v2 — design spec

Three features for the first update after 1.0: app locking in focus (iPhone), a harder exit
from focus (iPhone and Mac), and choosing which apps lock (iPhone). Everything else stays as
ONBOARDING records it. Berna tokens and components only; no new package components needed.

Settled before this spec (not re-decided here): lock follows the synced focus state (it also
locks when the Mac starts focus); system `FamilyActivityPicker`; Worktide's own shield screen ("You’re in focus" / "Open Worktide to end it." / "Back to work", which posts a notification that opens Worktide, as in Still Focused; Nace, 2026-12-10, replaces the system shield); an alert "Focus locks your apps" before the first focus on a phone (Nace, 2026-12-10); the
banner text "Other apps stay locked while you’re in focus."; the Still Focused challenge.

---

## 1. iPhone: choosing the apps to lock

### Decision: no Settings screen; the lock button is the setting

The iPhone gets **no Settings screen**. The one way to change the apps is a **lock button at
the bottom left**, beside "Start focus". Reason: it would be the only setting on the phone, and
a Settings screen holding one row is a detour; the button sits where the choice matters.
There is no duplicate, because there is no second place.

### The lock button

| | |
|---|---|
| Where | Bottom left, mirroring the "+" at the bottom right; "Start focus" stays centred. Same bottom padding as "+" (`BernaSpacing.lg` sides, `BernaSpacing.sm` bottom). |
| Look | Same as the "+": `BernaSize.controlMedium` circle, `bernaFloating(in: Circle(), interactive: true)`. Icon `BernaFont.headline`, colour `BernaColor.textSecondary` (quieter than "+", which is `textPrimary`). |
| Icon | `gearshape`, always (Nace, 2026-12-10: a settings icon instead of `lock` / `lock.open`). |
| VoiceOver | Label "Locked apps"; value "3 chosen" / "None chosen" / "Screen Time is off". |
| When shown | Out of focus only, and not while typing (same rule as "+"). It leaves and returns with the other controls in the focus sequence (`FocusSequence.controls`). Reason: apps cannot be unlocked mid-focus by editing the list (as in Still Focused). |
| Tap | Access approved → system picker opens. Not yet asked → system Screen Time prompt, then the picker if approved. Refused → alert (see 1.3). |

Replace the current `BernaIconButton("lock.app.dashed")` inside `FocusBar`'s HStack with this
button as its own bottom-left overlay, so "Start focus" is centred again.

### 1.1 The picker

`.familyActivityPicker(headerText:footerText:isPresented:selection:)`, the system sheet:

- Header: **"Choose apps to lock in focus"**
- Footer: **"They stay locked until you end focus."**

The picker itself is the screen; the choice saves when it closes (current `FocusShield`
behaviour, kept in `UserDefaults` on this phone, not synced: tokens are device-specific).

### 1.2 Empty state (nothing chosen)

No extra screen. The button shows `lock.open`; focus starts and nothing locks; no banner.
Reason: the open lock already says it, and focus must never be blocked by setup.

### 1.3 Screen Time access refused

- **From the lock button:** system alert (phone menus and alerts are system, ONBOARDING).
  - Title: **"Screen Time is off"**
  - Message: **"To lock apps in focus, allow Worktide in Settings → Screen Time."**
  - Buttons: **"Try Again"** (asks again) · **"Not Now"** (cancel role).
  - Dev check: on a device, confirm a second `requestAuthorization` shows the prompt again
    after a refusal. If it does not, drop "Try Again" and keep only "OK".
- **From the first Start focus:** no alert. Focus starts without locks; the button shows
  `lock.open`. Reason: the primary action never ends in an error.
- **Access removed later in iOS Settings:** nothing locks, no banner, button shows `lock.open`.

### 1.4 First "Start focus"

Asked **once per phone** (new flag `hasAskedForApps` in `UserDefaults`, set when the first ask
finishes, whatever the answer). Also applies to v1 users on their first Start after updating.

1. Tap "Start focus".
2. Screen Time not yet asked → system prompt.
3. Approved and nothing chosen → the picker opens (texts in 1.1).
4. When the picker closes (Done or Cancel, chosen or empty) → focus starts.
5. Refused at step 2 → focus starts at once, no locks.

Every later Start focus starts at once, even with nothing chosen. Reason: the current code
reopens the picker on every start while the list is empty, which nags; the lock button is the
way back.

### 1.5 Banner at focus start

| | |
|---|---|
| Text | **"Other apps stay locked while you’re in focus."** |
| When | Focus begins (here or from the Mac, with the app in front) **and** apps will actually lock (approved + something chosen). Every time. Not shown if focus was already on when the app opens. |
| Where | Bottom, directly above "End focus", in the existing bottom overlay `VStack` (`spacing: BernaSpacing.sm`). |
| Look | UndoBar's capsule without an action: `BernaFont.subheadline`, `textSecondary`, centred, may wrap to two lines; padding `BernaSpacing.xl` / `BernaSpacing.xs`, min height `controlMedium`, `bernaFloating(in: Capsule())`. |
| Timing | Appears after the focus sequence settles (delay `BernaMotion.calm` duration, 0.6 s), stays `PhoneMetrics.undoTime` (4 s), three times longer with VoiceOver (same rule as Undo). |
| Dismiss | Tap on it, or time. Leaves at once if focus ends or an Undo bar appears (one message at a time). |
| Motion | In and out `BernaTransition.pop` with `BernaMotion.standard`; Reduce Motion `BernaTransition.fade`, no delay. |
| VoiceOver | Posted as an announcement when it appears. |

---

## 2. Ending focus: the challenge (iPhone and Mac)

### 2.1 Rules (same as Still Focused, "Izziv")

Six circles numbered 1–6, placed at random (no overlap, clear of the edges, at least
`BernaSpacing.lg` apart edge to edge). Connect them in order in one continuous stroke. A wrong
circle or lifting the finger (releasing the mouse button) starts over. No time limit. New
random positions each time the challenge opens; the same positions while it stays open.

Code: take `ChallengeBoard.swift` (pure logic, with its tests) and `ChallengeView.swift` from
`../Still_Focused/Sources/App/Challenge/` into `Sources/Shared/Challenge/`, as with the orb
(two separate apps, ONBOARDING). Platform differences below are parameters, not two views.

The challenge appears on **every** "End focus", including when no apps are locked and on the
Mac (Nace, 2026-12-09: harder exit on both).

### 2.2 iPhone

| | |
|---|---|
| Trigger | "End focus" (stays `.berna(.ghost)`) opens the challenge instead of ending focus. |
| Presentation | `.fullScreenCover`, as in Still Focused. Background `WorktideBackdrop()` (phone is dark-only). No swipe-down (cover). |
| Look | Look "A", chosen by Nace on 2026-12-10 from three. Top bar with the close button (`xmark`, "Keep focusing"); the words and the progress centred above the circles. |
| Heading | **"End focus?"**: `BernaFont.display`, `textPrimary`. |
| Subtitle | **"Connect 1 to 6 in one stroke."**: `BernaFont.subheadline`, `textSecondary`, centred. |
| Board | The lowest thing on the screen, in the thumb's reach (the main action): half the screen's height, horizontal padding `BernaSpacing.xxl`. Circles `BernaSize.controlLarge` (56) across. No circle lies between consecutive numbers, so each stroke can be straight. |
| Circle | Glass (`bernaFloating`), number `BernaFont.headline` `textPrimary`; the next number has a 2 pt accent ring. Connected: accent fill, number `onAccent`. |
| Stroke | Accent, width `BernaSpacing.xs`, round caps and joins; a segment follows the finger from the last connected circle. |
| Progress | Six capsules (`BernaSpacing.xxl` × `BernaSpacing.sm`) under the subtitle; accent with a soft glow as each number is connected, the newest slightly larger. |
| Feedback | Haptic `.error` on a mistake or a lift after starting, and the board shakes (not with Reduce Motion); `.success` on completion. Reset animates with `BernaMotion.fast`. |
| Cancel | "Keep focusing" closes the cover; focus continues; nothing else changes. |
| Success | Short pause (`BernaMotion.standardDuration`) so the full line is seen, then the screen fades away over the list with a slight grow (`BernaMotion.calm`, Nace 2026-12-10: smoother; at once with Reduce Motion), then the cover closes without sliding and `store.endFocus()` runs inside the usual calm focus sequence; apps unlock (lock follows state). No undo. |
| Focus ended elsewhere | If the Mac ends focus while the cover is open, it closes by itself. |

No accent colour on the challenge: the accent stays the orb's in focus.

### 2.3 Mac

| | |
|---|---|
| Trigger | "End focus" in `FocusBand` (stays `.berna(.secondary, size: .small)`) opens the challenge. |
| Presentation | A popup over the window, the same pattern as `NewProjectPopup`: `BernaColor.scrim` over the window, card with `BernaGlassSurface()` on `backgroundGrouped`, radius `BernaRadius.xxl`, padding `BernaSpacing.lg`, width `WorktideMetrics.popupWidth` (336). Reason: one popup style in the Mac app, not a system sheet beside it. |
| Heading | **"End focus?"** — `BernaFont.title` (the popup is too small for `display`), header trait. Look A like the iPhone (Nace, 2026-12-11). |
| Subtitle | **"Connect 1 to 6 in one stroke."** — as on the iPhone; then `ChallengeProgress`. |
| Board | Square, `popupWidth − 2 × BernaSpacing.lg` on each side (new `WorktideMetrics.challengeBoard`), on `BernaColor.fill` with radius `BernaRadius.lg`. Circles `BernaSize.controlMedium` (44) across, numbers `BernaFont.subheadlineStrong` (15). Glass circles, accent ring on the next one, accent fill when connected, accent stroke, shake on a mistake: as on the iPhone. Pointer: `bernaClickPointer()` over the board. |
| Buttons | One, bottom right: **"Keep focusing"** `.berna(.ghost, size: .compact)`, `.keyboardShortcut(.cancelAction)`. No primary button: finishing the drag is the action. |
| Cancel | Esc, "Keep focusing", or a click on the scrim. Focus continues. |
| Success | The card fades and grows slightly (`BernaMotion.calm`; at once with Reduce Motion), then the popup closes and focus ends. |
| Feedback | No haptics; reset animates with `BernaMotion.fast`. |
| Focus ended elsewhere | The popup closes by itself when the phone ends focus. |

**Locked apps on the Mac:** no setting or icon. Each time focus begins, a note in the focus band,
"Your iPhone apps stay locked while you’re in focus.", for 7 s, then it goes (Nace, 2026-12-11:
starting focus on the Mac also locks the phone's apps, so the Mac says so).

---

## 3. Reduce Motion and VoiceOver (both platforms)

### Reduce Motion
- Circles change state without animation; reset is instant.
- The stroke still follows the finger (direct manipulation, not decoration).
- Success: no pause; cover/popup closes with a fade.
- Banner: fade, no delay (1.5).

### VoiceOver (and Switch Control, Voice Control)

A drag cannot be done with VoiceOver, so the circles become **buttons pressed in order**. Same
rule: the right order, any wrong press starts over. It still breaks the automatic gesture,
because the numbers are in random places and have to be found.

- Each circle is an accessibility element: label **"1"** … **"6"**, trait button, value
  **"Connected"** once connected. Activating it calls the same `touch(index)` as the stroke.
  Reading order follows position on screen (default), not number.
- Close button first in order: "Keep focusing".
- When VoiceOver is running, the subtitle reads: **"Find and tap the numbers 1 to 6 in
  order. A wrong number starts over."** (iPhone and Mac).
- Announcements: after a correct press **"2 of 6"**; after a mistake **"Wrong number. Start
  again from 1."**; on success **"Focus ended."**
- Mac: the circles are accessibility buttons too; Esc still cancels.

---

## 4. States summary (iPhone)

| Access | Chosen | Lock button | First Start | Banner | End focus |
|---|---|---|---|---|---|
| Not asked | – | `lock.open` | prompt → picker → focus | no | challenge |
| Approved | none | `lock.open` | (asked once) focus | no | challenge |
| Approved | some | `lock` | focus | yes, 4 s | challenge, then unlock |
| Refused | – | `lock.open` | focus | no | challenge |

## 5. Copy list

| Where | String |
|---|---|
| Lock button (VoiceOver) | "Locked apps" · "3 chosen" / "None chosen" / "Screen Time is off" |
| Picker header | "Choose apps to lock in focus" |
| Picker footer | "They stay locked until you end focus." |
| Refused alert | "Screen Time is off" / "To lock apps in focus, allow Worktide in Settings → Screen Time." / "Try Again" · "Not Now" |
| Banner | "Other apps stay locked while you’re in focus." |
| Mac note | "Your iPhone apps stay locked while you’re in focus." |
| Challenge heading | "End focus?" |
| Subtitle | "Connect 1 to 6 in one stroke." |
| Subtitle, VoiceOver | "Find and tap the numbers 1 to 6 in order. A wrong number starts over." |
| Cancel | "Keep focusing" |
| Announcements | "2 of 6" · "Wrong number. Start again from 1." · "Focus ended." |

## 6. Out of scope

Live Activity, allow-lists, schedules, time limits, a challenge difficulty setting, any Mac
setting for locks, a general iPhone Settings screen.

## Open questions for Nace

None that block building. One device check for the developer: whether Screen Time can be
asked a second time after a refusal (1.3).
