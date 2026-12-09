# Toggle indicators — round U3b

Branch: `fix/toggle-indicators-followup`; base: `c42cd20`.
Worktree: `/Users/dogo/vuth-dogo/senren-ui/.claude/worktrees/toggle-followup`.
Read the full debate input and prior Plan 032 before changing code. The user's
D1–D6 decisions supersede the historical U3 scope and deferred ID issue.

## Decisions and evidence

| Decision | Change | Tests / observed RED |
| --- | --- | --- |
| D1 | Name and explain ContextMenu/right-click, DatePicker/native picker and NativeSelect/Select platform-arrow exemptions in Plan 032 and property tests. Keep modal, preview, tab-selection, TopNav and inline Command exclusions with their reasons. | Global audit now rejects missing indicators even on new/nested controls. RED: missing-indicator probes returned empty results. Native-arrow ownership is determined by the root select, not missing SVGs. |
| D2 | Replace hamburger/X with panel-expand for compact rail and panel-collapse for expanded navigation. CSS reads only `aria-expanded`. | Both SSR variants assert panel geometry, distinct paths and exactly one visible glyph. RED: `Sidebar glyph must depict a panel` (no rect). |
| D3 | Default-on glyph; false suppresses only that glyph. Read-only slot inspection suppresses SSR duplicates for custom `data-senren-chevron`, without changing/re-serializing caller markup. Controllers handle older/cached duplicate nodes, move the active indicator inside the same button and restore close listeners on reconnect. | Text/button/caller-icon/custom-chevron/opt-out/repeated-connect tests. Initial Bun RED: 25 pass / 4 fail (duplicates and missing reconnect listeners). SSR RED: expected one chevron, actual two. Additional sibling-chevron RED: 31 pass / 2 fail. Inert-template suppression RED reproduced a missing visible default. |
| D4 | Short deterministic panel IDs hash namespaced root identity (symbol/string id) or normalized visible text. Decorative SVG/hidden/inert subtrees do not affect IDs. Keep caller controls IDREFs and append the real panel. | RED: 1,133-character generated ID; markup-dependent identity; decorative SVG title drift; explicit-ID/label collision; string-keyed ID ignored. Existing plain-text Popover role/tabindex and Enter/Space behavior was already GREEN at the base; strengthened tests exercise open and close for both keys. |
| D5 | Explicit `data-senren-indicator` markers on library arrows and Sidebar glyphs. Audit supports rotation and complementary glyph swaps, ignores ordinary caller icons, and rejects absent markers for in-scope controls. | RED: decorative caller SVG was incorrectly collected. Further RED: absent markers on a future control, nested Popover and custom NativeSelect went undetected. Full rendering/property and method suites are now GREEN. |
| D6 | CHANGELOG labels a default VISUAL behavior change and gives custom-chevron, icon-only opt-out, actual-trigger selector and panel-ID migration guidance. Refresh command includes Accordion and copies Ruby, ERB and registered controllers together. | Documentation reviewed against component copier/registry behavior and final code. No runtime RED applies to prose changes. |

## RED / GREEN runs

- Baseline: `bun test scripts/toggle_indicators.test.js`: 23 pass, 0 fail,
  210 expectations. Popup Ruby baseline: 5 runs, 46 assertions, no failures.
- First Ruby RED: focused indicator integration tests: 18 runs, 397 assertions,
  **6 failures**, no errors/skips. Missing markers, incorrect decorative icon
  selection, old Sidebar glyph, unbounded/markup-dependent IDs.
- First Bun RED: **25 pass, 4 fail**, 222 expectations. Both controllers failed
  custom-chevron duplicate removal and open reconnect listener restoration.
- SSR custom-chevron RED: 8 runs, 59 assertions, **1 failure**: two chevrons.
- First focused GREEN: 19 runs, 457 assertions, zero failures/errors/skips;
  Bun 31 pass, 0 fail, 268 expectations.
- Review Ruby RED: 27 runs, 471 assertions, **7 failures**, no errors/skips.
  ID title/namespace/string-key gaps, inert-template suppression and three
  missing-indicator audit gaps.
- Additional sibling-chevron Bun RED: **31 pass, 2 fail**, 270 expectations.
- Stricter global-audit follow-up exposed RichTextEditorLite's existing
  non-expansion link/formatting action. Its Plan 029 exclusion is now named;
  no actual library expansion control is exempted by the presence of no icon.
- Final GREEN: all 126 integration tests (including the focused indicator
  tests), and all 33 controller-method tests, as recorded below.

## Required command results

| Command | Final result |
| --- | --- |
| `bin/test` | Exit 0: **280 runs, 2691 assertions, 0 failures, 0 errors, 0 skips**. |
| `bundle exec rake test:integration` | Exit 0: **126 runs, 844 assertions, 0 failures, 0 errors, 0 skips**. |
| `bundle exec rubocop` | Exit 0 with `RUBOCOP_CACHE_ROOT=/private/tmp/toggle-u3b-rubocop-cache`: **183 files inspected, no offenses detected**. |
| `bundle exec erb_lint --lint-all` | Exit 0: **68 files**, no errors found. |
| `bun run controllers:check` | Exit 0: syntax passed **26 files**; Biome checked **26 files**, no fixes. |
| `bun test scripts/toggle_indicators.test.js` | Exit 0: **33 pass, 0 fail, 270 expect() calls**. |
| `bin/i18n-sync --check` | Exit 0: English locale current, **111 keys**. |
| `bun run templates:lint` | Exit 0: **69 clean files, 0 offenses**. |
| `git diff --check` | Exit 0, no output. |

Intermediate tooling issues were corrected: default RuboCop cache writes to
`/Users/dogo/.cache` were sandbox-denied, so only its cache moved to temporary
storage. RuboCop then identified test complexity/block association, followed by
helper parameter count. The parameter cleanup introduced a Ruby syntax error;
it was corrected, `ruby -c` passed, and full integration plus RuboCop were rerun
to the GREEN results above. No lint rules were disabled. Existing RubyGems
open-ended-dependency and parser/Ruby-version warnings remain non-fatal.

## Review and limits

One independent read-only whole-diff review was performed. Important findings
were fixed through the RED→GREEN pass above, without another review round.
The inert-template finding was regraded from minor to important because it
suppressed the only visible default glyph. The refresh-command minor was
already corrected during the review (Accordion included). No deferred minors.

Ruling: real Stimulus wiring and browser CSS rendering remain unverified.
`import.meta.resolve` could not resolve `@hotwired/stimulus`, `happy-dom` or
`linkedom`, and the installed package tree contains none of them. Per D5, no
new dependency was added. The Bun header and Plan 032 state that these are
method tests with DOM doubles: actual action delivery, MutationObserver timing
and CSS pixels are not verified. Cost if wrong: integration/lifecycle issues
outside SSR and method coverage could remain.

Stable automatic IDs use visible labels. Equal labels and icon-only triggers
need distinct root `id:` values, consistent with the existing deterministic-ID
convention. Read-only Nokogiri inspection uses Rails' existing dependency;
caller slot HTML is never re-serialized or newly marked HTML-safe.

No browser, GUI, dev server, Chrome profile, system tests, `.env*` reads, push,
PR or branch creation. Worktree and branch are preserved. A local commit with
the user-requested co-author footer is the final operation if Git permits it.

## Commit outcome

Git staging was attempted with the explicit changed-file list and failed:

```text
fatal: Unable to create '/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock': Operation not permitted
```

Per the user's fallback instruction, all changes remain uncommitted on
`fix/toggle-indicators-followup` at `c42cd20`. No commit was created and no
permission escalation was attempted. The intended commit message ended with
`Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>`.
