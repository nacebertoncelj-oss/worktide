#!/bin/sh
# Runs the Mac unit tests when Sources/, Tests/ or project.yml changed since they last passed.
# The Stop hook in .claude/settings.json calls it, so a session cannot end on failing tests.
PATH="/opt/homebrew/bin:$PATH"
cd "$(dirname "$0")/.." || exit 0

passed=.claude/tests-passed
failed=.claude/tests-failed

if [ -f "$passed" ] && [ -z "$(find Sources Tests project.yml -newer "$passed" -print -quit)" ]; then
  exit 0
fi

mkdir -p .claude
xcodegen generate >/dev/null 2>&1
if out=$(xcodebuild -scheme WorktideMac -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO test 2>&1); then
  touch "$passed"
  rm -f "$failed"
  exit 0
fi

# After three failed runs in a row let the session end, so it cannot loop forever.
echo x >> "$failed"
if [ "$(wc -l < "$failed")" -ge 3 ]; then
  rm -f "$failed"
  echo "Worktide tests still fail after three tries. Tell Nace; do not report the task as done." >&2
  exit 0
fi

echo "Worktide tests failed. Fix them before finishing:" >&2
echo "$out" | grep -E ": error:|✘" | tail -30 >&2
exit 2
