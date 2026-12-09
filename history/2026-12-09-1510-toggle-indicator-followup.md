# 2026-12-09 — Complete dropdown and collapse indicators (U3)

Plan: `plans/032_toggle_indicator_followup.md` (created because no 032 existed).
Previous audit: `plans/029_toggle_indicators.md`.
Branch: `fix/toggle-indicators-followup`. Starting HEAD: `73418d3` (main).
Goal: resolve review R-B1–R-B3 under the lead's D-U3 decisions after PR #48.

## Changes per finding

| Finding | Change | Regression coverage |
| --- | --- | --- |
| R-B1 | DropdownMenu/Popover default decorative chevron bound to `aria-expanded`; `indicator: false` opt-out. Keep opaque caller slots; move the rendered SVG into the real interactive control at initialization, adding `group` without changing caller layout classes. | `popup_indicators_test.rb`: both defaults, text/caller-button slots, opt-out, stable panel relationships. Bun: node placement, actual-trigger state, repeated toggles, caller classes. |
| R-B2 | Sidebar collapsed hamburger and expanded X swap via `group-aria-expanded:hidden` / `group-aria-expanded:block`; no controller change or new JS icon state. | Both compact/default SSR variants require two different glyphs and state bindings; Bun repeats width/ARIA transitions from both initial widths. |
| R-B3 | Popover puts expansion ARIA on the actual nested control, removes it from the noninteractive wrapper, and synchronizes it on toggle, close, Escape and outside click. Preserve caller `aria-controls` IDREFs while appending the actual panel ID once. | Bun nested-button state/visibility and every close path; initially-open lifecycle ordering; custom role=button and legacy keyboard actions. |

Property suite now requires DropdownMenu, Popover and Sidebar; Sidebar is no
longer exempt. It checks both Sidebar SSR states and distinct glyph paths.
Twelve in-memory mutations remove each newly required component's icons, ARIA,
group, or state variants; every mutation is rejected. Plan 032 explicitly
justifies each remaining overlay/non-expansion exclusion.

CHANGELOG Unreleased has Fixed entries and the extended refresh command:

```sh
bin/rails senren:add collapsible combobox native_select select dropdown_menu popover sidebar --force
```

The existing warning about overwriting installed local edits remains in place.

## Test-first RED evidence

Baseline focused tests passed before new assertions: rendering 7 runs / 123
assertions; Bun 3 pass / 24 expectations.

| Finding | Observed RED line before production edits | Result |
| --- | --- | --- |
| R-B1 | `Senren::DropdownMenuComponent: missing default expansion indicator (R-B1). Expected nil to not be nil.` Same line for `Senren::PopoverComponent`. | `popup_indicators_test.rb`: 5 runs, 7 assertions, 5 failures, 0 errors, 0 skips. Includes caller-button indicator, option HTML leakage and missing panel ID failures. |
| R-B2 | `Sidebar toggle needs an ARIA state group (R-B2). Expected [...] to include "group".` | Rendering suite: 7 runs, 124 assertions, 1 failure, 0 errors, 0 skips. |
| R-B3 | `popover puts the indicator and state on the caller button`: `Expected: "false"; Received: undefined` for the actual button's `aria-expanded`. | Bun: 7 pass, 6 fail, 82 expectations. Further failures covered Popover close paths/opt-out and text-trigger access. |
| Required property list | `dropdown_menu: missing expansion indicator` and `sidebar: indicator does not follow trigger state`. | 2 runs, 66 assertions, 2 failures, 0 errors, 0 skips. |

Two initial test harness mistakes (missing Rails tag helper context and `btoa`
on Unicode controller comments) were corrected before recording these RED
runs. Production code was unchanged at that point.

First implementation GREEN: focused rendering/property suite 14 runs / 293
assertions, no failures/errors; Bun 13 pass / 152 expectations.

## Independent final review and fix pass

A fresh read-only reviewer found four important issues in the first
implementation. Each was reproduced before its fix, in the single final pass:

- Existing `aria-controls="caller-panel"` omitted the popup ID. RED expected
  `caller-panel dropdown_menu-panel`, received `caller-panel` (also Popover).
  Now preserve IDREFs and append the actual panel ID once across toggles.
- An initially true value emitted `opened` twice because `connect()` replayed
  the initial value callback. RED expected `["opened"]`, received two entries.
  Bind document handlers in `initialize()` and let Stimulus's initial value
  callback apply state once; verify one listener per event and Escape behavior.
- Adding inline-flex/alignment/gap utilities conflicted with caller classes.
  RED expected conflicting classes absent, received true. Now add only `group`
  to the caller control and put inline alignment/spacing on the library SVG.
- Nested role=button span/anchor controls lacked a tab stop; href-less anchors
  also skipped keyboard activation. RED expected tabindex `0`, received
  undefined. Recognize `button` and `a[href]` as native controls; give other
  supported controls keyboard semantics without replacing explicit tabindex.

Regraded the review's minor legacy-keydown case as important: a newly assigned
tab stop without keyboard activation is a functional accessibility defect.
RED expected one keydown action, received zero. Merge the action idempotently
on the existing wrapper, preserving caller actions and installed older markup.

Combined review RED: `11 pass, 12 fail, 170 expect() calls` (23 tests).
Final GREEN: `23 pass, 0 fail, 210 expect() calls`.

Deferred minor: panel IDs include parameterized trigger HTML even with an
explicit root ID. Long inline SVGs can make long IDs, and styling changes
change their generated ID. Existing identical-input determinism is preserved;
a bounded fallback/explicit-ID-only policy is left for a later change.

Review rulings: pre-JavaScript caller-button presentation follows the accepted
opaque-slot wrapper strategy; pixel appearance is unverified under the browser
ban; truly identical instances need distinct explicit root IDs under the
existing project convention. No other review issues remain deferred.

## Final commands and results

All listed checks were rerun after the final production edits, exit 0.

| Command | Result line |
| --- | --- |
| `bin/test` | 280 runs, 2691 assertions, 0 failures, 0 errors, 0 skips |
| `bundle exec rake test:integration` | 114 runs, 797 assertions, 0 failures, 0 errors, 0 skips |
| `RUBOCOP_CACHE_ROOT=/private/tmp/senren-u3-rubocop-cache bundle exec rubocop` | 183 files inspected, no offenses detected |
| `RUBOCOP_CACHE_ROOT=/private/tmp/senren-u3-rubocop-cache bundle exec erb_lint --lint-all` | Linting 68 files with 13 linters; No errors were found in ERB files |
| `bun run controllers:check` | Syntax check passed: 26 file(s). Checked 26 files; No fixes applied. |
| `bun test scripts/toggle_indicators.test.js` | 23 pass, 0 fail, 210 expect() calls |
| `bin/i18n-sync --check` | templates/locales/senren.en.yml is up to date (111 keys) |
| `bun run templates:lint` | 69 files clean, 0 offenses |
| `git diff --check` | exit 0 |

Plain `bundle exec rubocop` initially exited 2 because its default home cache
was not writable. The first alternate cache path through `/tmp` emitted
symlink warnings; using its canonical `/private/tmp` path resolved those.
Test line-length/alignment/complexity offenses were fixed; final run is clean.
Existing Bundler home, parser version and RubyGems dependency recommendation
warnings appeared; none failed the final checks.

## API, limitations and handoff

- Additive API: `indicator: true` (default) / `indicator: false` on DropdownMenu
  and Popover. Existing slot and component arguments remain supported.
- Opaque slots remain rendered in the original wrapper. Initialization moves
  the SVG and ARIA to a real caller button/link/role=button; before JavaScript,
  the closed indicator and ARIA are on the wrapper. This avoids unsafe HTML
  rewriting and nested native buttons. Plain text uses the wrapper control.
- No browser, GUI, dev server, Chrome profile, system test, `.env*` read, push,
  PR, new branch, dependency changes, or graphify invocation. `bin/ci` was not
  run wholesale because it invokes prohibited system gates.
- Visual behavior is covered by SSR/CSS contracts and browser-free controller
  execution; actual browser painting and Stimulus integration remain CI work.
- Local commit was blocked at staging: `git add` exited 128 because Git could
  not create `/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock`
  (`Operation not permitted`). Changes remain uncommitted and HEAD is unchanged.
  Prepared message: `fix: complete dropdown and collapse state indicators`,
  referencing plan 032 and this history, ending with the requested
  `Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>` footer. No permission
  escalation or alternate Git directory was attempted. Installed applications
  need the refresh command above and review of their local customizations.
