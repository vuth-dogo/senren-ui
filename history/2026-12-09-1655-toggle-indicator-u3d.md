# U3d — restore deterministic popup identity (D-U3-ID2)

Branch: `fix/toggle-indicators-followup`; base: `a6cac13`.
Authority: user correction D-U3-ID2; recorded Plan 023 decisions 1–3 win over
U3c's D-U3-ID exception.

## Changes

- DropdownMenu and Popover derive panel IDs via `senren_dom_id` from a
  namespaced 12-character SHA-256 digest of the raw trigger string. Explicit
  symbol/string root `id:` alone takes precedence. No runtime HTML parsing or
  random per-instance fallback remains. Long triggers and root IDs stay bounded.
- Identical inputs produce byte-identical output and intentionally collide.
  Repeated instances (including per-row Actions menus and icon-only triggers)
  must supply distinct `id:` values. Component comments, CHANGELOG migration
  notes, README and Plan 032 explain this and refer to Plan 023.
- Plan 023, the original registry determinism test, and the base-helper comment
  are byte-identical to main. Both registry and i18n equivalence tests exercise
  popup defaults without an explicit-ID special case.
- Controller and ERB files are unchanged from U3c: preserve opaque slots,
  live-DOM indicator deduplication ignoring inert content, link-button Space
  and Enter activation, and expansion ARIA on the actual interactive trigger.

## RED → GREEN

Focused command:

```bash
bundle exec ruby -Itest -e 'ARGV.each { |file| require_relative file }' test/integration/component_variants_test.rb test/integration/deterministic_render_test.rb test/integration/popup_indicators_test.rb test/integration/accessibility_test.rb
```

Before changing production code, restored the original determinism guard and
added popup/collision regressions. RED: **44 runs, 207 assertions, 6 failures,
0 errors, 0 skips**. Expected failures: registry output instability, prohibited
random IDs, both popup identical-input regressions, long-trigger determinism,
and the accessibility assertion failing to detect an identical-input collision.
An initial Rake invocation supplied multiple files in `TEST`; Rake treated them
as a single filename and ran no tests. The command above corrected the runner
invocation and produced the observed RED.

After implementation, focused GREEN: **44 runs, 219 assertions, 0 failures,
0 errors, 0 skips**. Tests cover different trigger content, raw HTML versus
plain text, repeated text and icon-only input determinism, distinct explicit
IDs resolving each `aria-controls` to its own panel, symbol/string root IDs,
explicit identity independent of trigger markup, and bounded long-trigger IDs.
The accessibility page check and collision regression share the same duplicate-ID
assertion; the regression proves it rejects identical-input popup pairs.

## Final verification

All eight requested checks exited 0:

| Command | Result |
| --- | --- |
| `bin/test` | 280 runs, 2691 assertions, 0 failures/errors/skips |
| `bundle exec rake test:integration` | 139 runs, 888 assertions, 0 failures/errors/skips |
| `RUBOCOP_CACHE_ROOT=/private/tmp/senren-u3d-rubocop-cache bundle exec rubocop` | 183 files inspected, no offenses |
| `bundle exec erb_lint --lint-all` | 68 files, no errors |
| `bun run controllers:check` | Syntax and Biome passed, 26 files |
| `bun test scripts/toggle_indicators.test.js` | 40 pass, 0 fail, 330 expectations |
| `bin/i18n-sync --check` | Up to date, 111 keys |
| `bun run templates:lint` | 69 files clean, 0 offenses |

`git diff --check` passes. The requested three-file `git diff main` is empty;
byte comparison also confirms all three match main. A scan of all component
files finds no `SecureRandom`, `rand`, or `object_id`. Controller/ERB diffs from
U3c are empty.

Existing nonfatal warnings remain: open-ended gemspec dependencies, Ruby parser
version mismatch, and Bundler using a temporary home because the user home is
not writable. RuboCop uses a writable temporary cache.

A final read-only code review found no Critical, Important or Minor findings.

## Constraints and handoff

No browser, GUI, dev server, Chrome profile, system tests, `.env*` reads, push,
PR or branch creation. Controller tests retain their existing DOM/Stimulus
base doubles; real browser wiring and visual behavior remain unverified under
the user's browser ban. Identical-input collisions are intentional and require
distinct caller IDs, as documented above.

Requested commit footer:

```text
Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>
```

Commit outcome: `git add` exited 128 because the sandbox denied creation of
`/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock`
(`Operation not permitted`). No commit was attempted after staging failed.
All verified changes remain uncommitted on `fix/toggle-indicators-followup`
at `a6cac13`, per the user's fallback. Suggested subject:
`fix(components): restore deterministic popup IDs (U3d)`.
