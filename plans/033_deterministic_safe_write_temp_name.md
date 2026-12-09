# Plan 033 - Deterministic SafeWrite Temp Name Test

## Purpose

Remove the chance-based PID substring failure in
`SafeWriteTest#test_the_temp_name_is_unpredictable` while preserving the
random-name security intent of commit `d7b559a` and the containment coverage
recorded in `history/2026-10-26-1136-security-audit-and-cve-patches.md`.

## Scope

Change the test only; leave `lib/senren/rails/safe_write.rb` unchanged.

## Decisions

- Supply two distinct, fixed hex values from a scoped `SecureRandom.hex`
  replacement and restore the original method in `ensure`.
- Assert that each write requests 12 random bytes, uses the supplied value,
  and has a 24-character lowercase hex suffix followed by `.tmp`.
- Compare the two names with controlled inputs, eliminating random collisions
  as well as incidental PID substring matches.
- Reproduce the old failure with PID 2467 and a fixed suffix containing 2467.
- No dependency changes, browser/GUI/server activity, push, or PR.

## Files to create

- `plans/033_deterministic_safe_write_temp_name.md`.
- A dated `history/*-deterministic-safe-write-temp-name.md` with evidence.

## Files to modify

- `test/safe_write_test.rb`.

## Expected behavior

The test verifies the random source controls the name and catches a return to
PID-derived or reused names, without rejecting valid random hex values just
because they contain PID digits. Existing symlink protection tests still pass.

## Test strategy

- Run the original assertion with a forced matching PID and random suffix;
  expect a deterministic failure (RED).
- Run the updated test 2,000 times in one process, each with setup/teardown.
- Verify a test-only PID-derived mutation is rejected without editing production.
- Run `bin/test`, `bundle exec rubocop`, and `git diff --check`.

## Acceptance criteria

- RED evidence reproduces the old false positive.
- All 2,000 iterations pass with zero failures/errors/skips.
- Full unit suite and RuboCop pass; production code has no diff.
- Record commands/results in history and commit locally if permitted, using
  the requested co-author trailer and referencing plan/history in the body.

## Results

The original assertion fails deterministically for forced PID 2467. The
updated test passes 2,000 iterations (16,000 assertions) and rejects an
in-memory PID-derived naming mutation. `bin/test` passes all 280 tests and
RuboCop reports no offenses in 182 files. Production code is unchanged.
See `history/2026-12-09-2031-deterministic-safe-write-temp-name.md` for evidence.
Git staging was denied at the worktree's `index.lock`; changes remain uncommitted.
