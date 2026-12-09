# U3c — panel instance identity, opaque slots, anchor activation

Branch: `fix/toggle-indicators-followup`; base: `fd55a51`.
Review: `/private/tmp/claude-501/s/197928407069/scratchpad/codex/selfreview/review-U3.md`.
Authority: user lead decisions D-U3-ID for L1, L2, R3.

## Changes and RED → GREEN evidence

- **L1:** Without root `id:`, DropdownMenu and Popover memoize an instance-unique
  `SecureRandom.hex(4)` panel identity. Explicit symbol/string root IDs retain
  bounded deterministic digest IDs; label hashing and label extraction are gone.
  Each component's regression assembles two Actions and two icon-only triggers
  on one page and checks uniqueness and each IDREF's unique local destination.
  An additional regression checks repeated panel-ID calls on the same instance.
  RED command: `bundle exec ruby -Itest test/integration/popup_indicators_test.rb -n '/repeated_triggers|memoizes/'`.
  Result: **4 runs, 6 assertions, 2 failures**; both components reported
  `Expected: 4 / Actual: 2` distinct IDs. After implementation: popup suite
  **16 runs, 92 assertions, 0 failures**. Existing explicit-ID stability,
  long-root-ID bounds, and string-keyed IDs remain covered. Registry determinism
  and i18n equivalence fixtures now pass explicit popup IDs. No snapshot files
  containing old popup IDs were found.
- **L2:** No HTML parsing or Nokogiri require remains in either popup component.
  Render the marked generated indicator unless disabled explicitly. Controllers
  deduplicate against live caller chevrons while excluding template/noscript
  ancestors; reconnect never recreates indicators or moves inert nodes.
  Ruby RED: `bundle exec ruby -Itest test/integration/popup_indicators_test.rb -i '/noscript|caller_chevron_requires/'`
  reported **4 runs, 7 assertions, 3 failures**. Both scripting-enabled HTML5
  noscript repros reported `Expected: 1 / Actual: 0` usable indicators; the SSR
  custom-chevron contract also failed as expected. Bun RED reported **33 pass,
  4 fail**, with the generated indicator removed for inert template/noscript
  nodes in both controllers. GREEN: popup suite **19 runs, 100 assertions,
  0 failures**; Bun **37 pass, 0 fail, 306 expectations** before R3.
  Initial test setup used unsupported `scripting:`; reading installed Nokogiri
  source identified `parse_noscript_content_as_text: true`. The corrected test
  was rerun and observed failing before implementation.
- **R3:** Popover handles Space explicitly for anchors (preventing scrolling),
  leaves href-anchor Enter to one native click, and handles Enter/Space directly
  for role-button anchors without href. Tests cover both forms plus the native
  Enter delegation boundary. RED: `bun test scripts/toggle_indicators.test.js`
  reported **39 pass, 1 fail**: href-anchor Space expected preventDefault `true`,
  received `false`. GREEN: **40 pass, 0 fail, 330 expectations**.

## Documentation and scope

Component comments, CHANGELOG, README, Plan 023, Plan 032 and the base-helper
comment describe the explicit-ID stability contract. Repeated cached fragments
must pass distinct IDs. Caller chevrons should use `indicator: false` to avoid a
pre-JavaScript duplicate.

A gem-wide “never parses HTML at runtime” statement cannot truthfully be
restored: `DataTableComponent#sort_value` still extracts text from HTML-safe
cells using Nokogiri, and the rich text editor parses pasted HTML in the browser.
README/plans/packaging commentary now state the accurate popup-specific scope
and Rails' existing transitive Nokogiri dependency. Those unrelated parsers and
the dependency graph were not changed.

## Final verification

All commands exited 0:

| Command | Result |
| --- | --- |
| `bin/test` | 280 runs, 2691 assertions, 0 failures/errors/skips |
| `bundle exec rake test:integration` | 133 runs, 872 assertions, 0 failures/errors/skips |
| `bundle exec rubocop --cache-root /private/tmp/senren-u3c-rubocop-cache` | 183 files inspected, no offenses |
| `bundle exec erb_lint --lint-all` | 68 files, no errors |
| `bun run controllers:check` | Syntax and Biome passed, 26 files |
| `bun test scripts/toggle_indicators.test.js` | 40 pass, 0 fail, 330 expectations |
| `bin/i18n-sync --check` | Up to date, 111 keys |
| `bun run templates:lint` | 69 files clean, 0 offenses |
| `git diff --check` | Clean |

The first full integration run exposed the additional i18n fixture assumption
(133 runs, 870 assertions, 1 failure: English-file equivalence for the two
popups). Supplying explicit popup IDs restored the comparison without masking
any markup differences. Initial RuboCop found three correctable offenses:
useless private modifier after removing parsing helpers, ambiguous block
association in an assertion, and one long test line. All were corrected and
the Ruby suites and RuboCop rerun successfully. RuboCop uses a writable temporary
cache. Existing gemspec open-ended dependency and Ruby parser-version warnings
remain nonfatal; Bundler uses a temporary home when the user home is unwritable.

## Limits and handoff

Controller tests retain their documented Stimulus-base/DOM doubles; native
clicks are simulated, and real Stimulus action wiring, MutationObserver timing
and browser CSS rendering are unverified. The HTML5 noscript regression parses
real component output with scripting-enabled semantics. No browser, GUI, dev
server, Chrome profile, system tests, `.env*` reads, push, PR or branch creation.

Git staging/commit is attempted only after verification, with this footer:

```text
Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>
```

Commit outcome: `git add` exited 128 because the sandbox denied creation of
`/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock`
(`Operation not permitted`). No commit was attempted after staging failed.
All U3c changes remain uncommitted in the original worktree/branch, as requested
for this case. Suggested subject: `fix(components): resolve popup identity, inert indicators and anchor keys (U3c)`.
