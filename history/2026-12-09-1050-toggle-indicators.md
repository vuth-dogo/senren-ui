# 2026-12-09 — Distinct expansion indicators

## Goal and scope

TASK U1, plan `plans/029_toggle_indicators.md`, branch `fix/toggle-indicators`,
base `373c4c900708308437e808642a144ce8454cc5df`. All work stayed in the specified
worktree. Audited all 64 components, including nested and native controls.

## Changes and decisions

- Collapsible's static plus became Accordion's decorative chevron, rotated by
  the trigger's aria-expanded with Tailwind group variants and a transition.
  Its existing server open: true/false and controller behavior already agree.
- Combobox rotation now derives directly from trigger ARIA. Kept legacy icon
  target/data-state hooks for compatibility with installed templates.
- NativeSelect custom arrow now uses `peer-[:open]:rotate-180` on the native
  select instead of focus. Select inherits the fix. No invented ARIA or JS
  guesses for native picker state. Kept native_arrow: true browser-owned.
- Preserved Sidebar's action-only hamburger and caller-owned menu/overlay
  triggers. Full audit, reasons, and state mechanisms are in plan 029.
- Added registry-wide rendering property coverage, explicit open/closed
  Collapsible and Accordion coverage, initial Sidebar ARIA checks, and native
  Select/Combobox regressions. Added browser-free executable controller tests.
- No prebuilt Tailwind utilities or source/safelist config ships in this gem;
  verified literal classes by compiling against these component sources.

## RED evidence before template changes

`bundle exec ruby -Itest test/integration/toggle_indicators_test.rb` exited 1:
`7 runs, 61 assertions, 5 failures, 0 errors, 0 skips`.

- Collapsible closed and initially-open tests: `Expected ["flex", …] to include "group".`
- Combobox ARIA test: `Expected […, "data-[state=open]:rotate-180"] to include "group-aria-expanded:rotate-180".`
- NativeSelect/Select picker-state test: `Senren::NativeSelectComponent. Expected […] to include "peer".`
- Registry property: `collapsible: indicator does not follow trigger state: <span aria-hidden="true" …>+</span>`;
  also flagged Combobox and NativeSelect, including Select's delegated output.

The property class was later split into its own test file for RuboCop.

## Final validation

| Command | Result |
| --- | --- |
| bin/test | PASS — 270 runs, 2638 assertions, 0 failures/errors/skips |
| bundle exec rake test:integration | PASS — 106 runs, 459 assertions, 0 failures/errors/skips |
| bundle exec rubocop | PASS — 180 files inspected, no offenses detected |
| bundle exec erb_lint --lint-all | PASS — 68 files, 13 linters, no errors |
| bun run controllers:check | PASS — syntax 26 files; Biome 26 files, no fixes |
| bin/i18n-sync --check | PASS — 111 English keys up to date |
| bun test scripts/toggle_indicators.test.js | PASS — 3 tests, 24 assertions |
| bun run templates:lint | PASS — 69 clean files, 0 offenses |
| bun install --frozen-lockfile | PASS — dependencies available, lockfile unchanged |
| git diff --check | PASS — exit 0 |

`bunx --package @tailwindcss/cli@4.1.18 tailwindcss -i <temporary>/input.css -o <temporary>/output.css`
passed in 56ms. Temporary input used an explicit source for these component
templates. Output assertions confirmed 180deg rotation tied to
`.group[aria-expanded="true"]` and `.peer:open` sibling selectors.
No dev server or watcher was started.

RuboCop initially reported the two test classes sharing a file, then a trailing
blank line after splitting; corrected both and reran successfully. Tooling also
emitted existing Ruby parser-version and gem dependency recommendation warnings.

## Concerns and next steps

- Native :open support is required for native custom-arrow animation; older
  browsers keep a static arrow. Native UI is otherwise platform-owned.
- No browser, GUI, Chrome profile, system tests, preview, push, PR, or new branch.
- Existing installed copies (including 0.3.0) require a normal component update;
  this commit fixes the distributable templates, not external applications.
- Attempted staging and a conventional commit with the supplied attribution.
  Staging failed before a commit could run:
  `fatal: Unable to create '/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/fix-toggle-indicators/index.lock': Operation not permitted`.
  Per task instruction, leave changes uncommitted. HEAD remains
  `373c4c900708308437e808642a144ce8454cc5df`.
- Next step outside this sandbox: review and commit with message
  `fix: derive expansion indicators from open state`, referencing plan 029 and
  this history file, ending with
  `Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>`.
