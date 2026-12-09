# 2026-12-09 11:50 - Chrome 158 Capybara storage reset

## Goal

Implement Plan 030 to restore system-test cleanup with Chrome 158 without
changing application behavior, skipping tests, or retrying tests.

## Evidence and changes

- The lead reports all 31 CI system tests erroring since approximately
  2026-12-01, with Chrome 158 rejecting `origin: '*'`; the last reported green
  run was 2026-11-24. No browser reproduction was attempted locally.
- Inspected the installed Capybara 3.40.0 Chrome specialization: `reset!`
  navigates to `about:blank` before calling `Storage.clearDataForOrigin` with
  the wildcard origin and `cookies` / `cookies,local_storage` storage types.
- Added `test/support/capybara_chrome_storage_reset.rb` and required it from
  `test/application_system_test_case.rb`. The private interceptor replaces only
  that wildcard command with `Network.clearBrowserCookies` and, when requested,
  storage clearing for the actual test-server and configured app-host origins.
  Origin normalization removes paths, queries, fragments, and credentials;
  equivalent origins are deduplicated. All other CDP calls pass through.
- The prepend is silent and limited to Capybara versions up to 3.40.0. The
  comment identifies Chrome 158, Capybara 3.40.0, and removal after an upstream fix.
- Added seven browser-free tests using Capybara's real Chrome specialization
  with a recording fake browser. Isolated Ruby processes verify the prepend
  guard for 3.39.2, 3.40.0, 3.40.1, and 3.41.0, including silent loading.
- Added an Unreleased Internal changelog entry, consistent with existing
  entries for CI and test tooling.

## Commands and results

- Initial test setup: `bundle exec ruby -Itest test/capybara_chrome_storage_reset_test.rb`
  exited 1 because this bundle has no `minitest/mock`. Replaced that dependency
  with temporary singleton-method overrides restored in `ensure`; no gems changed.
- **RED, before creating the shim:**
  `bundle exec ruby -Itest test/capybara_chrome_storage_reset_test.rb`
  exited 1 with `LoadError: cannot load such file -- .../test/support/capybara_chrome_storage_reset`.
- **GREEN:** the same focused command exited 0:
  `7 runs, 29 assertions, 0 failures, 0 errors, 0 skips`.
- `bin/test` exited 0:
  `277 runs, 2667 assertions, 0 failures, 0 errors, 0 skips`.
- `bundle exec rake test:integration` exited 0:
  `99 runs, 369 assertions, 0 failures, 0 errors, 0 skips`.
- First `bundle exec rubocop` exited 1 for a missing blank line after module
  inclusion in the new unit test. Added that blank line; the final run exited 0:
  `180 files inspected, no offenses detected`.
- `git diff --check` passed.
- Attempted `git add` for the six changed files, but the sandbox denied creation
  of `/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/ci-chrome-158/index.lock`
  with `Operation not permitted` (exit 128). Changes remain uncommitted as
  authorized by the task; no permission escalation was attempted.

The unit suite reported existing open-ended gem dependency warnings. Integration
reported a temporary Bundler home because `/Users/dogo` is not writable, plus a
parser/Ruby patch-version warning; neither prevented the checks from passing.

## Decisions and next steps

- Stayed on `fix/ci-chrome-158-capybara-reset`, based on `main` at `373c4c9`.
- No browser, GUI, dev server, Chrome profile, or system-test command was opened
  or run. No `.env` files were read. No push or PR was performed.
- CI must verify all 31 browser tests on Chrome 158. The local regression tests
  prove command translation and version gating, not Chrome's actual storage state.
- Remove this workaround when Capybara ships its fix; versions above 3.40.0
  deliberately receive no prepend.
