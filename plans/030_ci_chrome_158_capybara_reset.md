# Plan 030 - Chrome 158 Capybara storage reset

## Purpose

Restore CI browser-test cleanup after Chrome 158 began rejecting `origin: '*'`
for `Storage.clearDataForOrigin`. The reported failures affect all 31 system
tests with Capybara 3.40.0; the last reported green run was 2026-11-24.

## Scope

Test support and browser-free regression coverage only. No application changes,
test skips, retries, browser launches, dev servers, or system-test runs locally.

## Decisions

- Prepend a small module to `Capybara::Selenium::Driver::ChromeDriver` only for
  `Capybara::VERSION <= 3.40.0`; newer versions receive no patch or output.
- Intercept only `Storage.clearDataForOrigin` with the wildcard origin. Clear
  browser cookies using `Network.clearBrowserCookies`. If `storageTypes`
  includes `local_storage`, clear storage for the running Capybara server's
  origin and for `Capybara.app_host` when configured, deduplicating origins.
- Derive origins from URL scheme and authority, without path/query/fragment.
  Preserve the original storage types and forward every other CDP call unchanged.
- Remove the shim when Capybara ships a fix. CI verifies actual Chrome behavior.
- Record a missing-module RED run before implementation. Use fake browser/server
  objects for translation tests and isolated Ruby processes for version guards.
- Add an Unreleased Internal changelog entry, following existing CI-tooling entries.

## Files to create

- `test/support/capybara_chrome_storage_reset.rb`
- `test/capybara_chrome_storage_reset_test.rb`
- `history/YYYY-MM-DD-HHMM-ci-chrome-158-capybara-reset.md`

## Files to modify

- `test/application_system_test_case.rb` - require the support file.
- `CHANGELOG.md` - document the test-infrastructure fix.

## Expected behavior

Capybara reset clears cookies and requested local storage without sending an
invalid wildcard origin to Chrome 158. Concrete-origin calls and unrelated
CDP commands retain their parameters and return values.

## Test strategy

Run the focused unit test first with the support module absent (RED), then with
the shim in place (GREEN). Cover cookies alone, cookies plus local storage,
server/app-host origin normalization and deduplication, absent server, forwarding,
and old/current/new Capybara versions. Run `bin/test`,
`bundle exec rake test:integration`, and `bundle exec rubocop`.

## Acceptance criteria

- Browser-free regression tests demonstrate the requested translation and guard.
- The three requested checks pass without launching Chrome or a dev server.
- All existing tests retain their behavior; CI verifies the system suite.
- History records RED, final commands/results, and the CI verification limitation.
