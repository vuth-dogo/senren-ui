# 2026-12-09 — Toggle indicator review fixes F1–F4

Plan: `plans/029_toggle_indicators.md`. Branch: `fix/toggle-indicators`.
Starting HEAD: `f21fde6`. Scope: review-U1 F1–F4 and the lead's accepted decisions.

- F1: NativeSelect/Select default to the platform arrow. Custom appearance,
  padding, and SVG visibility require `supports-[selector(:open)]:`;
  `peer-[:open]:rotate-180` and native_arrow: true remain intact. Updated Ruby
  comment and pinned supported/fallback classes in the rendering test.
- F2: Property coverage explicitly requires accordion, collapsible, combobox,
  native_select, and select indicators. Both Accordion/Collapsible SSR states
  require valid state bindings and different ARIA. Native SVGs must follow
  their own select. Existing audit exclusions remain justified.
- F3: Added `bun test scripts/toggle_indicators.test.js` beside
  controllers:check in bin/ci and .github/workflows/ci.yml.
- F4: Added packaged Unreleased fix and refresh instructions in CHANGELOG:
  `bin/rails senren:add collapsible combobox native_select select --force`.
  Explicitly covers NativeSelect Ruby + ERB and warns about local edits.
  Reviewed AddCommand, InstallGenerator, and ComponentCopier; added copier
  coverage for preserving/replacing all 11 affected component/controller files.

## RED evidence (scratch/in-memory only)

- `test_native_select_and_select_use_platform_arrow_unless_open_selector_is_supported`:
  expected select classes to include appearance-auto; before the fix,
  `7 runs, 87 assertions, 1 failures, 0 errors, 0 skips` (exit 1).
- `test_every_expansion_indicator_is_bound_to_its_trigger_state`: in-memory
  DOM mutations separately removed each required component's indicator,
  state source (ARIA or native peer), and selector relationship (group or SVG
  sibling order). `15 runs, 346 assertions, 15 failures, 0 errors, 0 skips`
  (exit 1): five missing-indicator and ten binding failures.
- Copied Bun tests with deliberately incorrect expectations: `0 pass, 3 fail`.
  Scratch harness used bin/ci's actual step function, new step, and summary,
  substituting only the scratch test path; `FAIL controller tests` and
  `CI failed: 1 of 1 steps` (exit 1). Workflow command matches the local gate.
- `test_indicator_refresh_preserves_local_edits_unless_forced_and_recopies_all_files`:
  in-memory copier overrides always/never forced copies. Each exited 1 with
  one failure: `must skip existing file` / `--force must refresh`, respectively.

## Final commands and results

| Command | Result line |
| --- | --- |
| bin/test | 271 runs, 2660 assertions, 0 failures, 0 errors, 0 skips |
| bundle exec rake test:integration | 108 runs, 562 assertions, 0 failures, 0 errors, 0 skips |
| bundle exec rubocop | 180 files inspected, no offenses detected |
| bundle exec erb_lint --lint-all | Linting 68 files with 13 linters; No errors were found in ERB files |
| bun run controllers:check | Syntax check passed: 26 file(s). Checked 26 files; No fixes applied. |
| bun test scripts/toggle_indicators.test.js | 3 pass, 0 fail, 24 expect() calls |
| bin/i18n-sync --check | templates/locales/senren.en.yml is up to date (111 keys) |
| bun run templates:lint | 69 files, 0 offenses |
| bash -n bin/ci; git diff --check | exit 0 (each command run separately) |

One-shot compile: `bunx --package @tailwindcss/cli@4.1.18 tailwindcss -i tmp/toggle-review/input.css -o tmp/toggle-review/output.css`
exited 0 (`Done in 58ms`). Scratch input imported Tailwind v4.1.18 with
source(none) and explicitly scanned this worktree's templates/components.
Six output assertions passed: fallback appearance-auto and hidden; supported
appearance-none, pr-9, block under @supports selector(:open); peer :open
sibling rotation. No dependency or lockfile changes.

One array-alignment RuboCop offense was corrected before the final checks.
Tooling emitted existing parser-version/dependency recommendation warnings.
No browser, GUI, dev server, system tests, .env files, push, PR, or new branch.
bin/ci was not run wholesale because it invokes prohibited browser gates.
Native picker behavior remains platform-owned; installed copies require the
documented refresh and review of overwritten local customizations.

Requested commit was blocked at staging: Git could not create
`/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/fix-toggle-indicators/index.lock`
(`Operation not permitted`). Changes remain uncommitted; HEAD is still f21fde6.
Prepared message: `fix: address toggle indicator review findings`, referencing
plan/history and ending with the requested Codex (gpt-6.1-sol) attribution.
