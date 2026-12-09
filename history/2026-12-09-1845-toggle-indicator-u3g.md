# U3g — Independent popup controllers and recorded budget raises

Date: 2026-12-09. Branch: `fix/toggle-indicators-followup`.
Starting HEAD: `8b41e87` (U3f WIP). Previous good source: `d1b7e41`.
Decision D-U3-BUDGET: **"Raise budgets, no sharing"**.
Review input: `/private/tmp/claude-501/s/197928407069/scratchpad/codex/selfreview/debate-U3f.md`.

## Changes and evidence

- Restore both popup controllers and Ruby/ERB source byte-for-byte from
  `d1b7e41`, including the useful source-copy explanations. Remove
  `templates/controllers/popup_controller.js`. All U3–U3e behavior is retained,
  including deferred first/last-item keyboard focus after menu visibility.
- Restore the registry, copier, component file lists, dummy importmap, and
  tests added solely for sharing. `git diff d1b7e41 -- lib/senren/rails
  registry/components.yml` is empty. The `validate_components` inlining is
  reverted; RuboCop passes without it. The complete `templates` diff against
  `d1b7e41` is also empty.
- Keep the unique temporary-file Bun loader and `afterAll` cleanup; remove
  the obsolete shared-import rewrite. An exact suffix comparison from
  `function trigger(` verifies that all original U3–U3e test bodies and
  assertions match `d1b7e41`.
- Keep `scripts/stimulus_lite.test.js` and the dummy's `initialize()` call.
  Both restored independent controllers bind document listeners in
  `initialize()`; DropdownMenu also initializes pending keyboard intent there.
  Initial value callbacks may start listeners or consume that intent, so
  initialization must precede those callbacks even without a superclass.
  The separate test proves initialization before initial value callbacks and
  connect, once per instance, on both Bun versions.
- Update Plan 032, CHANGELOG Internal, and the existing budget-comment history
  format. No changes to the performance checker itself.

## Budget decision and initial failing measurement

PR #51 completes the user's rule that every dropdown or collapse has different
open/closed indicators. Plan 032 and user decision D-U3-BUDGET (2026-12-09)
authorize keeping independent source ownership and raising the exceeded
aggregate budgets. Before changing limits, `bin/performance` exited 1 for
controller and component totals; its other three checks passed.

| Limit | Previous | Measured | New | Reserve |
| --- | ---: | ---: | ---: | ---: |
| Controller source | 56500B | 62007B | 62500B | 493B |
| Controller compressed source | 14000B | 14173B | 14250B | 77B |
| Component Ruby/ERB source | 150000B | 153236B | 154000B | 764B |

Round up to the next 500B, 250B, and 1000B respectively. Only exceeded limits
change. Controller per-file 20000B, component per-file 8000B, lazy loading,
and system budgets remain unchanged. The historical "gzip" label uses
`Zlib::Deflate`, not a gzip container or host-page transfer measurement.

The exact reason comments in `config/performance_budgets.yml` are:

```yaml
  # Raised from 56500 to 62500 and gzip from 14000 to 14250 in plans/032.
  # PR #51 completes the user's rule that every dropdown or collapse has
  # different open/closed indicators. User decision D-U3-BUDGET (2026-12-09):
  # "Raise budgets, no sharing" keeps the popup controllers self-contained.
  # Measured 62007B / gzip 14173B; round up to the next 500B / 250B for a small
  # reserve. These aggregate gem-source caps do not change host lazy loading
  # or the per-file cap below.

  # Raised from 150000 to 154000 in plans/032. PR #51 completes the user's
  # rule that every dropdown or collapse has different open/closed indicators.
  # User decision D-U3-BUDGET (2026-12-09): "Raise budgets, no sharing" keeps
  # the popup source explanations with the independent components. Measured
  # 153236B; round up to the next 1000B for a small reserve. The per-file cap
  # below is unchanged and still passes.
```

## Final command results

Logs are in ignored `tmp/u3g/`. Every command below exits 0.

| Command | Result |
| --- | --- |
| `bin/test` | 280 runs, 2691 assertions, no failures/errors/skips |
| `bundle exec rake test:integration` | 139 runs, 888 assertions, no failures/errors/skips |
| `RUBOCOP_CACHE_ROOT=tmp/u3g-rubocop-cache bundle exec rubocop` | 183 files, no offenses |
| `bundle exec erb_lint --lint-all` | 68 files, no errors |
| `bun run templates:lint` | 69 files clean |
| `bun run controllers:check` | Syntax and Biome pass, 26 files |
| `bun test scripts/toggle_indicators.test.js` | Bun 1.4.4: 57 pass, 391 expectations |
| `bunx bun@1.2.22 test scripts/toggle_indicators.test.js` | 57 pass, 391 expectations |
| `bun test scripts/stimulus_lite.test.js` | 1 pass, 2 expectations |
| `bunx bun@1.2.22 test scripts/stimulus_lite.test.js` | 1 pass, 2 expectations |
| `bin/performance` | All five checks pass; full output below |
| `bin/i18n-sync --check` | Up to date, 111 keys |
| `bundle exec bundle-audit check` | No vulnerabilities |
| `bundle exec bundle-audit check --update --database tmp/ruby-advisory-db` | Updated database, 1443 advisories, no vulnerabilities |
| `bun audit` | 43 packages checked, no vulnerabilities |
| `git diff --check` | Clean |
| `git diff --exit-code d1b7e41 -- templates lib/senren/rails registry/components.yml test/component_copier_test.rb test/registry/registry_test.rb test/integration/dummy_assets_security_test.rb test/dummy/app/views/layouts/application.html.erb` | Empty diff |

Ruby advisory DB commit: `22ff3aca77ace01220222b600abf7bc763f6d0cb`, last
updated 2026-12-08 14:02:54 -0500.

```text
==> Performance checks
PASS Stimulus controller payload
     total=62007B budget=62500B
     gzip=14173B budget=14250B
     largest=templates/controllers/rich_text_editor_lite_controller.js 19692B budget=20000B
PASS Component template payload
     total=153236B budget=154000B
     largest=templates/components/carousel/carousel_component.html.erb 6839B budget=8000B
PASS Stimulus runtime boundaries
     no network calls or external UI framework imports
PASS Stimulus timer cleanup
     every scheduled timer is cleared on disconnect
PASS Importmap lazy-loading is installed, not documented
     senren:install wires on-demand controller loading
```

## Operational notes and limits

- Initial `git restore --source=d1b7e41 -- …` exited 128 because the sandbox
  denied `.git/worktrees/toggle-followup/index.lock`. Restored working files
  using read-only `git show` and direct writes inside this worktree instead.
- An initial ancestor-file discovery loop used zsh's special `path` variable,
  causing `ls`/`cat` lookup failures in that subprocess (exit 127). Re-ran
  discovery with a normal variable; no ancestor/repository AGENTS files found.
- Auxiliary `bundle exec bundle-audit update --database
  tmp/u3g/ruby-advisory-db` exited 1: the update subcommand does not accept that
  option. A subsequent help probe also exited 1 because that subcommand treats
  `--help` as a destination; no database was downloaded by the probe. Corrected
  to the supported `check --update --database tmp/ruby-advisory-db` form, which
  refreshed successfully and passed. The exact requested plain check also
  passed independently.
- Non-failing existing Ruby warnings: Bundler uses a temporary home because
  `/Users/dogo` is not writable; parser/ruby34 notes Ruby 3.4.13 compatibility;
  gemspec warns about open-ended dependencies.
- Browser-free DOM doubles do not verify real Stimulus action wiring,
  MutationObserver timing, or CSS rendering. No browser, GUI, dev server,
  Chrome profile, `bin/system`, system-test runner, or `.env*` read was used.
- No push, PR, branch creation, or external messages. Commit outcome recorded
  after the final staging attempt below.

## Commit outcome

Final `git add -- <explicit U3g files>` exited 128: `Unable to create
'/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock':
Operation not permitted`. No commit was attempted after staging failed.
Changes remain uncommitted at `8b41e87` on the original branch, per the user's
fallback. Intended commit message:

```text
fix(components): restore independent popup controllers and record budget raises (U3g)

Honor D-U3-BUDGET: raise only exceeded aggregate source limits, preserving
all U3–U3e behavior, the Bun 1.2.22 loader, and dummy initialization ordering.

Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>
```
