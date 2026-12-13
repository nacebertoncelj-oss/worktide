This is a Berna app. Always apply the berna-design-system skill.

# Worktide — agent rules

Worktide is a day planner for Mac and iPhone (SwiftUI, iOS 18 / macOS 15, CloudKit sync with
CKSyncEngine). The Xcode project is generated: `xcodegen generate`, then the `WorktideMac`
scheme runs the unit tests. The Berna design system package sits beside this folder
(`../Berna-Design_System`). Repo: github.com/nacebertoncelj-oss/worktide.

1. Start of every session: read `docs/ONBOARDING.md`, then the latest entry in `docs/SESSIONS.md`. Do not re-decide what ONBOARDING records as decided; ask Nace instead.
2. End of every session that changed anything: add an entry at the top of `docs/SESSIONS.md`; update ONBOARDING if a decision changed.
3. Chat with Nace in Slovenian.
4. The privacy policy lives in `../apps-legal/worktide/` (public repo); edit it only there.
5. After each finished task: commit with one plain sentence and push (project-workflow skill).
6. Tests: after any change in `Sources/`, `Tests/` or `project.yml` run `scripts/test-if-changed.sh` before saying the task is done. A Stop hook (`.claude/settings.json`) runs it too and does not let the session end on failing tests. New or changed logic in `Sources/Shared` gets a test in `Tests/`; phone keyboard and scrolling behaviour is checked with `WorktidePhoneUITests` in the simulator.
