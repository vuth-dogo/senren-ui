# 2026-12-09 — Deterministic SafeWrite temp name test

## Goal

Fix task F1 on `fix/flaky-safe-write-temp-name`, based on `origin/main`
(`73418d3`), following Plan 033. PR #51's Ruby 3.4 / Rails 8.0 failure was
a false positive: a valid 24-character random hex suffix contained PID 2467.
The property to protect is that secure randomness determines the temporary
name, rather than the predictable PID naming removed in commit `d7b559a`.
Read that commit and the October 26 security audit history before editing.

## Changes and decisions

- Changed only `test/safe_write_test.rb` plus this history and Plan 033.
- Supply two fixed, distinct `SecureRandom.hex` values. One reproduces the
  reported suffix containing 2467. Assert both requests ask for 12 bytes,
  both suffixes match 24 lowercase hex characters plus `.tmp`, and each
  suffix equals its supplied random value. Check that the names differ.
- Removed the PID substring assertion. Neither PID substring matches nor
  random collisions can now cause a chance-based test failure.
- Restore the original random method in `ensure`, including on failures.
  Minitest 6.0.6 does not include `minitest/mock`; use the same explicit
  method-replacement pattern already present in the Capybara reset test.
- Production already uses `SecureRandom.hex(12)` and `O_CREAT|O_EXCL`.
  No predictability bug found; `lib/senren/rails/safe_write.rb` is unchanged.
  Existing preplaced-symlink and containment coverage remains in the suite,
  preserving the two independent protections from `d7b559a` and the security
  intent described in `history/2026-10-26-1136-security-audit-and-cve-patches.md`.

## Commands and results

Ruby 3.4.13; root bundle resolves Rails 8.1.4.1 / Minitest 6.0.6. The tests
are pure Ruby and do not boot Rails. No claim of an additional Rails matrix run.

| Check | Result |
| --- | --- |
| Original test with PID 2467 and two fixed hex values | Expected exit 1; exactly one failure at the old PID substring assertion |
| Updated test loop with PID 2467 | exit 0; 2,000 iterations, 16,000 assertions, zero failures/errors/skips |
| In-memory PID-derived naming mutation | Rejected with exactly one assertion failure; verification harness exit 0 |
| `bin/test` | exit 0; 280 runs, 2,696 assertions, zero failures/errors/skips |
| `RUBOCOP_CACHE_ROOT="$PWD/tmp/f1-rubocop-cache" bundle exec rubocop` | exit 0; 182 files inspected, no offenses |
| `git diff --check` | exit 0 |
| `git diff -- lib/senren/rails/safe_write.rb` | Empty |
| `git add test/safe_write_test.rb plans/033_deterministic_safe_write_temp_name.md history/2026-12-09-2031-deterministic-safe-write-temp-name.md` | exit 128; sandbox denied creating `.git/worktrees/flaky-safewrite/index.lock` |

The unit suite emitted the existing RubyGems open-ended dependency warnings
for Crass, Rails, and ViewComponent; these did not fail the suite.

### RED reproduction

Before editing, ran the original test with the two fixed random values and
forced PID below. To reproduce after the edit, load the original from the
immutable base commit in memory:

```sh
bundle exec ruby -Itest -Ilib - <<'RUBY'
source = IO.popen(['git', 'show', '73418d3:test/safe_write_test.rb'], &:read)
eval(source, TOPLEVEL_BINDING, 'test/safe_write_test.rb')
$stdout.sync = true
original_pid = Process.method(:pid)
original_hex = SecureRandom.method(:hex)
values = %w[32467ed4be97528a8119f179 abcdef0123456789abcdef01]
Process.define_singleton_method(:pid) { 2467 }
SecureRandom.define_singleton_method(:hex) { |_bytes| values.shift }
begin
  result = Senren::Rails::SafeWriteTest.new('test_the_temp_name_is_unpredictable').run
  puts "RED original test: #{result.failures.length} failure(s)"
  result.failures.each { |failure| puts failure.message }
  status = result.failures.one? && result.failures.first.message.include?('the pid must not be the temp name') ? 1 : 2
ensure
  Process.define_singleton_method(:pid, original_pid)
  SecureRandom.define_singleton_method(:hex, original_hex)
end
exit! status
RUBY
```

Expected RED: `the pid must not be the temp name. Expected
"32467ed4be97528a8119f179.tmp" to not include "2467".` The two names differ,
so this specifically reaches the flaky assertion rather than the uniqueness
check. Exit 1 signals the reproduced failure; exit 2 signals unexpected evidence.

### 2,000-run verification

```sh
bundle exec ruby -Itest -Ilib - <<'RUBY'
require 'safe_write_test'
$stdout.sync = true
original_pid = Process.method(:pid)
original_source = SecureRandom.method(:hex).source_location
Process.define_singleton_method(:pid) { 2467 }
assertions = 0
status = 0
begin
  2_000.times do |iteration|
    result = Senren::Rails::SafeWriteTest.new('test_the_temp_name_is_unpredictable').run
    unless result.passed?
      puts "Iteration #{iteration + 1}: #{result.failures.map(&:message).join("\n")}"
      status = 1
      break
    end
    raise 'SecureRandom.hex implementation was not restored' unless SecureRandom.method(:hex).source_location == original_source
    assertions += result.assertions
  end
  puts "Loop: 2,000 iterations, #{assertions} assertions, #{status.zero? ? 0 : 1} failures; forced PID 2467"
ensure
  Process.define_singleton_method(:pid, original_pid)
end
exit! status
RUBY
```

`Minitest::Test#run` invokes setup, assertions, and teardown each iteration.
`passed?` also rejects errors/skips. Each iteration checks that the original
random implementation has been restored. `exit!` prevents autorun from adding
an unrelated suite run after the manual loop.

### Security regression check

In a separate Ruby process, loaded the current production file as a string,
replaced the literal interpolation `#{SecureRandom.hex(12)}` with
`#{Process.pid}`, and evaluated that string in memory. Ran the updated test
via the same `Minitest::Test#run` entry point. It rejected the mutation:

```text
each write must request 12 secure random bytes.
Expected: [12, 12]
  Actual: []
```

The harness required exactly this failure and exited 0. Re-evaluation emitted
an expected constant-redefinition warning. No production file was modified.

## Next steps

Git staging was blocked by filesystem permissions (`Operation not permitted`),
so no commit was created and all three files remain uncommitted, as authorized
for this outcome. No wider permissions were requested. Intended commit:
`test: make SafeWrite temp name assertions deterministic`, referencing Plan 033
and this history file in its body, with
`Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>`.
No push, PR, browser, GUI, dev server, Chrome profile, or `.env*` reads.
