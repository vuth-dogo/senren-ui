# U3f — Bun 1.2.22 imports and unchanged payload budgets

Branch: `fix/toggle-indicators-followup`; base: `d1b7e41`.
Plan: [032](../plans/032_toggle_indicator_followup.md#round-u3f--bun-1222-and-payload-budgets-base-d1b7e41).

## Changes and evidence

1. Replace source-sized base64 data imports in `scripts/toggle_indicators.test.js`
   with transformed files in a unique `mkdtempSync(join(tmpdir(), ...))` directory.
   Import file URLs; remove the directory in `afterAll`, including failed tests.
   Rewrite the shared helper's importmap specifier only in these test copies.
   No data-URL source imports remain. Parent-process checks around both Bun
   versions confirm that no new temporary controller directories remain.
2. Extract identical lifecycle, listener, trigger ARIA, indicator deduplication,
   and pending-focus application into `templates/controllers/popup_controller.js`.
   The dropdown retains menu keys/navigation; Popover retains native/link-button
   key handling. Inherited `open` values remain the state source. The panel is
   visible before applying pending focus, with the pending index cleared first.
   Both registry entries ship the helper independently; a narrowly scoped
   allowlist and copier mapping preserve source-copy installation, `--no-client`,
   local edits, and `--force`. Remove verbose popup comments and duplicate token
   merging. Component Ruby/ERB code and markup match the base when comments and
   whitespace are ignored; no component logic or rendered controls were removed.
3. Review fixes: use the bare `controllers/senren/popup_controller` importmap pin,
   because production Propshaft emits digested assets and does not rewrite ES
   relative imports. Add the corresponding dummy importmap alias and exercise
   its served module through an integration request. Call dummy Stimulus
   `initialize()` before initial value callbacks/connect; a separate browser-free
   test proves ordering and one initialization per active instance.

Neither `scripts/performance_check.rb` nor `config/performance_budgets.yml` changed.
Savings: controllers **5510B**, gzip **690B**; components **3326B**.
Remaining raw controller headroom is **3B**; component headroom is **90B**.

## RED → GREEN and review

- `bunx bun@1.2.22 --version`: 1.2.22, downloaded through bunx; global Bun stays
  1.4.4. No package/lockfile or global install changes.
- Original harness on Bun 1.2.22: **2 pass / 55 fail**, exit 1,
  `NameTooLong while resolving package 'data:text/javascript;base64,...'`.
  This macOS result is broader than CI's reported 32 failures.
- Temp-file loader: **57 pass / 391 expectations**, exit 0 on Bun 1.2.22.
  The original test bodies/assertions remain unchanged throughout U3f.
- Original performance gate: controllers **62007B / gzip 14173B** and components
  **153236B**, exit 1, exceeding their unchanged budgets.
- Shared-module installer regressions: **2 runs / 2 assertions / 2 failures**
  before copying the helper, then **2 / 12 / 0 failures** after implementation.
- First full gate pass caught a source-contract test relying on a removed
  `root_attrs` comment and RuboCop's 150-line Registry limit. Restore a concise
  comment without changing assertions; inline a one-use validation wrapper.
  Both gates pass on the final tree.
- One read-only independent review found two Important integration defects in
  the extraction: relative imports bypassed production pins, and the dummy
  runtime skipped initialization. No Critical/Minor findings. Both accepted and
  fixed in one pass, with RED→GREEN evidence:
  - Importmap installer check: **2 runs / 8 assertions / 2 failures** → **2 / 12 / 0**.
  - Dummy importmap/served-helper request: **1 / 1 / 1 failure** → **1 / 4 / 0**.
  - Dummy lifecycle: **0 pass / 1 fail** → **1 pass / 2 expectations** on Bun 1.2.22.
  No second review dispatched; primary reviewed the final corrections and reran
  the complete requested non-system gate set.
- Tooling note: `bundle-audit check --help` is interpreted as a missing directory
  (exit 1); `bundle-audit help check` succeeds. The actual audit passes below.

Ruling: include dummy-runtime initialization and the importmap alias because
the extracted module must work through both supported asset paths. This is
verified without a browser or additional dependencies.

## Final verification

All commands below exit **0**. Full local logs are in ignored `tmp/u3f-*.log`.

| Command | Result |
| --- | --- |
| `bun install --frozen-lockfile` | 36 packages installed; lockfile unchanged |
| `bin/test` | 285 runs / 2718 assertions; no failures/errors/skips |
| `bundle exec rake test:integration` | 140 runs / 892 assertions; no failures/errors/skips |
| `bundle exec rubocop` | 183 files; no offenses; `RUBOCOP_CACHE_ROOT` points to worktree `tmp/rubocop-cache` |
| `bundle exec erb_lint --lint-all` | 68 files; no errors |
| `bun run templates:lint` | 69 clean files; zero offenses |
| `bun run controllers:check` | Syntax and Biome pass for 27 files |
| `bun test scripts/toggle_indicators.test.js` | Bun 1.4.4: 57 pass / 391 expectations |
| `bunx bun@1.2.22 test scripts/toggle_indicators.test.js` | 57 pass / 391 expectations |
| `bunx bun@1.2.22 test scripts/stimulus_lite.test.js` | 1 pass / 2 expectations |
| `bin/performance` | All five checks pass; full output below |
| `bin/i18n-sync --check` | 111 keys up to date |
| `bundle exec bundle-audit check --update --database tmp/ruby-advisory-db` | No vulnerabilities; 1443 advisories, database commit `22ff3aca77ace01220222b600abf7bc763f6d0cb` |
| `bun audit` | No vulnerabilities; 43 packages checked |
| `git diff --check` | Clean |

```text
==> Performance checks
PASS Stimulus controller payload
     total=56497B budget=56500B
     gzip=13483B budget=14000B
     largest=templates/controllers/rich_text_editor_lite_controller.js 19692B budget=20000B
PASS Component template payload
     total=149910B budget=150000B
     largest=templates/components/carousel/carousel_component.html.erb 6839B budget=8000B
PASS Stimulus runtime boundaries
     no network calls or external UI framework imports
PASS Stimulus timer cleanup
     every scheduled timer is cleared on disconnect
PASS Importmap lazy-loading is installed, not documented
     senren:install wires on-demand controller loading
```

## Limits and delivery

Ruby emits existing nonfatal gemspec open-ended-dependency and parser/Ruby
version warnings; Bundler uses a temporary home when the user home is not
writable. The controller suite still uses DOM/Stimulus base doubles. The new
test exercises the actual dummy lifecycle with an observer double; real
MutationObserver delivery, browser action wiring, and rendering are unverified.

No browser, GUI, dev server, Chrome profile, system test, `bin/system`, `.env*`
read, push, PR, or new branch. No graphify. Changes stay in the requested
worktree; audits/caches use its ignored `tmp` where needed. Final operation:
attempt the authorized local commit, or leave uncommitted if Git denies it.
Requested footer: `Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>`.

Commit outcome: `git add -- <the 19 changed/new files>` exited **128** because
the sandbox denied creating
`/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock`
(`Operation not permitted`). No commit was attempted after staging failed.
All changes remain uncommitted on the original branch at `d1b7e41`, following
the user's fallback. The prepared message/footer is in ignored
`tmp/u3f-commit-message`; no push, PR, or branch operation was attempted.
