# Plan 032 — Complete open and closed indicators (U3 / U3b / U3c / U3d / U3e / U3f / U3g)

## Purpose

Finish the rule “every dropdown or collapse, icon close/open must be different”
after PR #48, addressing independent review R-B1–R-B3 and lead decisions D-U3.
Plan 029 records the previous audit; this plan supersedes its exemptions for
DropdownMenu, Popover, and Sidebar. Base: main `73418d3`.

## Scope and decisions

- DropdownMenu and Popover gain `indicator: true` by default and accept
  `indicator: false` for icon-only triggers. Existing `with_trigger` slots,
  panel styling, caller attributes, and content-panel APIs remain available.
- Slots return opaque rendered HTML (including arbitrary caller buttons and
  ViewComponents). Do not re-serialize or mark it HTML-safe to inject an SVG into the
  slot on the server. U3c removes all runtime parsing from these components.
  Render the generated sibling unless `indicator: false`; callers with their own
  `[data-senren-chevron]` should opt out to avoid a pre-JS duplicate. Keep the
  existing wrapper and render a decorative chevron
  there with `group-aria-expanded:rotate-180`. During Stimulus initialization,
  move that existing SVG node into the real button/link/role=button, add `group`
  there, and move expansion ARIA from the wrapper onto that control. Plain text
  uses the wrapper as a keyboard-accessible role=button. No nested button is
  introduced. Before JavaScript, caller-button ARIA/chevron remain on the
  closed wrapper; the hidden popup already requires JavaScript to operate.
- Popover synchronizes actual-trigger `aria-expanded` and `aria-controls` with
  panel visibility for toggle, close, Escape, and outside click. Assign a
  bounded deterministic panel ID via `senren_dom_id`: hash the raw trigger
  string without parsing HTML, or explicit root `id:` alone when supplied.
  Identical inputs intentionally collide; repeated instances (e.g. an Actions
  menu per table row) and cached fragments must pass distinct `id:` values,
  following [Plan 023, decisions 1–3](023_deterministic_ids_and_value_driven_state.md).
  Preserve an existing
  caller `aria-controls` IDREFs and append the actual popup panel ID once.
- Sidebar swaps panel-expand (compact rail) and panel-collapse (expanded) SVGs using only
  `group-aria-expanded` visibility utilities on its existing ARIA button.
  Its controller remains the sole state source.

## Files to create / modify

- Create this plan, `test/integration/popup_indicators_test.rb`, and a dated
  `history/` completion record.
- Modify DropdownMenu and Popover Ruby/ERB and controllers, Sidebar ERB,
  `test/integration/toggle_indicators_property_test.rb`,
  `test/integration/toggle_indicators_test.rb`,
  `scripts/toggle_indicators.test.js`, and CHANGELOG Unreleased refresh guidance.

## Expected behavior and review focus

- Default text and caller-button triggers have a state-bound decorative
  chevron; opting out removes only the library chevron.
- Caller classes, actions, nested markup, and icon SVGs survive initialization;
  reconnecting neither duplicates the indicator nor the keyboard action.
- Each sidebar state displays exactly one of two different glyphs, from SSR
  through repeated controller toggles; no JS icon state is added.
- Trigger ARIA and popup visibility agree on every close path. Legacy installed
  templates without an indicator target continue to work with new controllers.

## Remaining audit exclusions

| Component | Reason no required expansion indicator |
| --- | --- |
| context_menu | USER D1 exemption: right-click surface has no library-provided open/close trigger button. |
| dialog | Modal action opens a separate dialog, not a dropdown or collapsible region. |
| alert_dialog | Modal confirmation action, not a dropdown/collapse. |
| sheet | Modal drawer action, not a dropdown/collapse; its dismiss icon closes the modal. |
| invite_member_dialog | Modal invitation action, not a dropdown/collapse. |
| hover_card | Hover/focus disclosure, no click expansion toggle. |
| tooltip | Descriptive hover/focus bubble, not an expansion control. |
| date_picker | USER D1 exemption: native date input; the browser owns the picker and its indicator. |
| native_select / select platform arrow | USER D1 exemption: browser-owned picker/arrow (`native_arrow: true` or fallback without `:open`). Library custom chevrons remain required. |
| tabs | Mutually selected tab panels use `aria-selected`, not expansion state. |
| top_nav | Links and caller-supplied actions; no built-in popup. Embedded popup components retain their own rule. |
| command | Inline, initially visible search/listbox; any surrounding popup trigger retains its own rule. |
| theme_toggle | Theme selection, no expandable panel. |
| api_key_field | Password reveal/hide, no expandable panel. |
| rich_text_editor_lite | Formatting toggle/link prompt, not an expandable panel (Plan 029 audit). |

The rule covers library-provided open/close controls. NativeSelect/Select retain
Plan 029's native `:open` binding; only their browser-owned platform fallback is exempt.
Other components retain the non-expansion reasons individually audited there.

## Implementation and test strategy

- [x] Add rendering/property regressions for default and disabled indicators,
  caller buttons, text slots, and both Sidebar SSR variants. Run before fixes;
  record RED for R-B1 and R-B2.
- [x] Extend browser-free shipped-controller tests for Popover nested buttons,
  text wrappers, opt-out/legacy markup, close/Escape/outside-click, and Sidebar
  repeated toggles from both widths. Record R-B3 RED before controller changes.
- [x] Implement the default indicators and ARIA/node placement described above;
  re-run focused tests until GREEN. Require DropdownMenu/Popover/Sidebar in
  the property suite; verify missing icons/state/relationships are rejected.
- [x] Add Unreleased Fixed entries and extend the refresh command to all three
  components; explain `indicator: false` and wrapper enhancement.
- [x] Run `bin/test`, `bundle exec rake test:integration`,
  `bundle exec rubocop`, `bundle exec erb_lint --lint-all`,
  `bun run controllers:check`, `bun test scripts/toggle_indicators.test.js`,
  `bin/i18n-sync --check`, `bun run templates:lint`, and `git diff --check`.
- [x] Review final diff, write history with RED/GREEN and command results, and
  commit one logical fix with the requested co-author footer if permitted.

## Constraints and acceptance criteria

Work only in this existing worktree/branch. No push, PR, new branch, browser,
GUI, dev server, Chrome profile, system test, `.env*` reads, or secrets output.
All three findings must have observed RED evidence and passing regressions.
All requested command results and material limitations belong in history and
the final response. User D-U3 supplies the implementation decisions; proceed
inline without another design/permission round.

## Final review rulings and fix pass

- Independent review found four important compatibility defects in the first
  implementation: duplicate initially-open `opened` events, missing popup ID
  when callers supply `aria-controls`, added layout classes conflicting with
  caller button styles, and non-native role=button controls without tab stops.
  Add regressions, observe RED, then correct in one pass. Bind document handlers
  in `initialize()` before Stimulus's initial value callback; let that callback
  apply state once. Add only `group` to caller controls; style the library SVG.
- Regrade legacy Popover's missing keydown action as important: assigning a tab
  stop to a control without keyboard activation is a functional accessibility
  defect. Merge the keydown action idempotently without replacing caller actions.
- Defer the review's minor panel-ID length concern: IDs currently include
  parameterized trigger HTML, even with explicit root IDs. They remain stable
  for identical inputs; a bounded digest/explicit-ID-only policy needs a later
  identifier change. Long caller SVGs can produce long IDs in the meantime.
- Accepted review limits: pre-JavaScript wrapper presentation is the documented
  opaque-slot strategy; pixel-level appearance is unverified under the user's
  browser ban; identical identifying inputs require explicit distinct root IDs
  under the existing project convention. No further verification is inferred.

## U3 completion (historical)

All requested checks pass; exact RED/GREEN and command results are recorded in
`history/2026-12-09-1510-toggle-indicator-followup.md`. Staging for the requested
commit failed with `Operation not permitted` creating this worktree's Git
`index.lock`; changes remain uncommitted on the original branch/HEAD.

## Round U3b — lead decisions D1–D6 (base c42cd20)

The user supplied the final scope and implementation decisions; this round needs
no additional design approval. The debate input was read in full:
`/private/tmp/claude-501/s/197928407069/scratchpad/codex/selfreview/debate-DU3.md`.

- D1: Library-provided open/close controls are in scope. The exemption table
  above records each reason; named, commented property-test exemptions mirror
  it, including ContextMenu, DatePicker, and NativeSelect/Select platform arrows.
- D2: Use panel-collapse while expanded and panel-expand while compact. Both
  SVGs are decorative; `aria-expanded` alone controls their visibility. Test
  distinct panel geometry and exactly one visible glyph in both SSR states.
- D3: `indicator: true` stays the default. `indicator: false` suppresses only the
  library glyph, preserving ARIA, keyboard actions, and caller state icons.
  A read-only Nokogiri fragment inspection (already available through Rails)
  suppresses the generated glyph in SSR for caller `[data-senren-chevron]`.
  Enhancement also removes the generated glyph from older/cached markup when
  a caller chevron exists, and never generates nodes during connect. Move a
  caller sibling chevron into the same button too; retain nested caller icons
  already inside that control. Inert template chevrons do not suppress the
  default. Otherwise, move the SSR glyph from its wrapper inside the same caller button. Before
  enhancement the glyph is rendered alongside the opaque slot in the wrapper;
  custom chevrons suppress that sibling from SSR onward. Reconnect and
  Turbo snapshot restore must remain idempotent and restore close listeners.
- D4: Keep the plain-text role=button/tabindex=0 fallback and Enter/Space toggle.
  Preserve caller controls IDREFs and append the actual panel ID exactly once.
  Resolve the formerly deferred long-ID issue: explicit root identity
  (symbol or string key) takes precedence in an ID namespace; without it hash the normalized visible-text
  label in a separate namespace. Remove decorative SVG/aria-hidden/hidden and
  inert template subtrees before collecting text. Tags, classes, attributes,
  SVG titles/paths and inert template text do not enter the ID seed. Equal labels
  (especially icon-only triggers) require distinct root `id:` values under the existing deterministic-ID convention. IDs stay stable
  across equivalent renders and markup changes, with a bounded digest suffix.
- D5: Mark library indicators with `data-senren-indicator`; property checks
  select only those and accept rotation or complementary glyph swaps. Preserve
  caller decorative icons. Add custom-chevron and open reconnect regressions.
  Installed-package resolution found no `@hotwired/stimulus`, `happy-dom`, or
  `linkedom`; no new dependency is permitted. Bun tests therefore remain method
  tests with DOM doubles. Their header records that real Stimulus action wiring,
  MutationObserver timing and browser CSS rendering are unverified.
- D6: CHANGELOG explicitly labels the default visual behavior change. Document
  custom-chevron migration, `indicator: false` for icon-only layouts, actual
  trigger ARIA selectors and the initial wrapper placement. The refresh command
  copies Ruby, ERB and registered controllers together.

### U3b checklist / ledger

- [x] Read debate and prior plan; verify existing isolated worktree and clean
  `fix/toggle-indicators-followup` at c42cd20.
- [x] Baseline: popup rendering 5 runs / 46 assertions, Bun 23 tests, all pass.
- [x] RED: Bun 25 pass / 4 fail: both controllers duplicate custom chevrons and
  lose open close-listeners on disconnect/connect.
- [x] RED: Ruby 18 runs / 397 assertions / 6 failures: marker, decorative-icon
  selection, Sidebar panel glyphs, short and markup-independent IDs. Additional
  SSR custom-chevron regression: 8 runs / 59 assertions / 1 failure (2 glyphs).
- [x] Implement and verify focused GREEN, including the final review fixes.
- [x] Run all eight user-requested checks and `git diff --check`; all pass.
- [x] Review diff; record exact results/limitations in history; commit if allowed
  with the requested co-author footer. No push, PR, branch, browser or system run.

### U3b final review and fix pass

One read-only independent whole-diff review found important ID and audit gaps.
No second review is dispatched; each correction is proved by RED→GREEN.

- Final: ID identity fixes — exclude SVG titles/hidden/inert text; separate
  explicit root IDs from label identities and accept string-keyed root IDs.
- Final: property audit fixes — require a marked indicator on every discovered
  in-scope trigger, including new/nested controls. Determine native-arrow
  ownership from the native root select, never absence of an indicator.
- Final: regraded inert-template suppression from minor to important: it hid
  the only visible default indicator. Ignore inert content in the read-only
  slot inspection; no caller HTML is changed or re-serialized.
- Final: also cover sibling caller chevrons: move them into the same button
  while preserving already-nested custom icons.
- Review RED: Ruby 27 runs / 471 assertions / 7 failures; Bun 31 pass / 2 fail.
  The stronger kitchen-sink audit then detected RichTextEditorLite's formatting
  toggle as a missing indicator. Its existing Plan 029 exclusion (formatting /
  link prompt, no expandable panel) is now explicitly named with that reason.
- Review minor refresh omission was already corrected while review ran:
  Accordion is included in the unified refresh command. No deferred minors.
- Ruling: real Stimulus wiring and browser CSS rendering remain unverified —
  required packages are unavailable and the user forbids dependency additions
  and browser/system runs; cost: lifecycle/event/rendering integration defects
  beyond the method and SSR coverage could remain. Header/history record this.

### U3b verification / handoff

All eight requested checks pass. Final counts: unit 280 runs / 2691 assertions;
integration 126 / 844; RuboCop 183 files; ERB 68 files; controllers 26 files;
Bun 33 tests / 270 expectations; i18n 111 keys; templates 69 clean files.
RuboCop uses a writable temporary cache after the default cache was denied.
Exact RED/GREEN, intermediate tooling failures, review outcomes and limits:
`history/2026-12-09-1636-toggle-indicator-u3b.md`.
The branch/worktree stay local; the requested commit is the final operation
if the sandbox permits Git staging/commit.

U3b commit outcome: staging was sandbox-denied creating
`.git/worktrees/toggle-followup/index.lock` (`Operation not permitted`). Per the
user's instruction, leave all U3b changes uncommitted on the original branch at
c42cd20. The history records this result and the requested co-author footer.


## U3c lead decisions (historical; D-U3-ID superseded by D-U3-ID2 below)

- L1: Remove label hashing. Memoize a per-instance `SecureRandom.hex(4)` fallback;
  keep explicit root IDs deterministic. Test repeated Actions and icon-only
  triggers, panel/IDREF agreement, and stable explicit IDs. Adapt the registry
  determinism test to use explicit popup IDs and narrow its random-ID exception.
- L2: No runtime HTML parsing in DropdownMenu or Popover. Always render the marked
  glyph unless `indicator: false`; deduplicate against the live DOM, ignoring
  inert template/noscript content, and remain idempotent on reconnect. Document
  explicit opt-out for pre-JS duplicate avoidance. A gem-wide “never parses HTML”
  claim remains false: DataTable parses HTML-safe cell sort text via Nokogiri and
  the rich text editor parses pasted HTML in the browser. README and packaging
  commentary state this scope rather than reinstating the inaccurate claim.
- R3: Popover anchors acting as buttons handle Space with preventDefault and
  toggle once; anchors with href retain native Enter activation. Anchors without
  href use the role-button Enter/Space fallback. Cover both forms without browsers.
- Observe RED for each finding before implementation; run the same eight checks
  listed above, never system tests. Record exact results in a U3c history entry.

U3c verification: all eight checks pass (unit 280/2691, integration 133/872,
RuboCop 183 files, ERB 68, controllers 26, Bun 40 tests/330 expectations,
i18n 111 keys, templates 69). `git diff --check` is clean. Exact RED/GREEN and
limits: `history/2026-12-09-1649-toggle-indicator-u3c.md`. Staging was sandbox-denied
creating `.git/worktrees/toggle-followup/index.lock` (`Operation not permitted`);
changes remain uncommitted on the original branch, per the user's fallback.


## Round U3d — D-U3-ID2 (base a6cac13)

Recorded project decisions win: D-U3-ID conflicted with
[Plan 023, decisions 1–3](023_deterministic_ids_and_value_driven_state.md)
(derive IDs, make collisions loud, keep explicit `id:` as the escape hatch).
D-U3-ID2 supersedes U3c L1 and U3b's parsed-label identity strategy.

- Derive DropdownMenu and Popover panel IDs via `senren_dom_id` from a short
  SHA-256 digest of the raw trigger string, without HTML parsing. When a root
  `id:` is supplied (symbol or string key), use that explicit identity alone.
  Namespace explicit IDs and raw triggers separately; keep output bounded.
- Identical inputs produce identical IDs by design. Repeated instances, such
  as one Actions menu per table row or icon-only controls, must pass distinct
  `id:` values. Component comments and CHANGELOG migration notes point to
  Plan 023; cached fragments follow the same rule.
- Restore Plan 023, the base-helper comment, and the original registry
  determinism test byte-for-byte from main; remove popup-specific explicit-ID
  workarounds, including the i18n equivalence fixture.
- Preserve U3c's opaque slots, controller-side deduplication ignoring inert
  content, Space/Enter link-button behavior, and ARIA on the real trigger.
- Regressions cover different trigger strings, raw markup as identity,
  identical-input byte stability (including icon-only triggers), explicit-ID
  panel/IDREF resolution, and short IDs for long trigger strings. Exercise the
  existing accessibility duplicate-ID assertion on identical-input popups to
  prove collisions remain visible.

U3d verification: all eight requested checks pass (unit 280/2691,
integration 139/888, RuboCop 183 files, ERB 68, controllers 26, Bun 40/330,
i18n 111 keys, templates 69). Focused RED: 44/207 with 6 expected failures;
GREEN: 44/219 with no failures. The requested three-file diff against main
is empty, `git diff --check` passes, and the final read-only review found no
issues. Staging was sandbox-denied creating `index.lock`; changes remain
uncommitted on the original branch at `a6cac13`. Exact evidence and limits:
[U3d history](../history/2026-12-09-1655-toggle-indicator-u3d.md).

## Round U3e — keyboard menu focus after visibility (base 9ab7e36)

- [x] Reproduce R4 with deferred value callbacks and focusable menu items:
  RED 47 pass / 10 fail; focus remains on the trigger after keyboard opening.
- [x] Apply pending first/last-item focus in `openValueChanged` after revealing
  the menu; focus directly when already open and visible. Enter, Space and
  ArrowDown select the first item; ArrowUp selects the last.
- [x] Preserve mouse focus behavior, clear canceled keyboard intent, and cover
  repeated keys before the callback. Check Popover: it has no first-element
  focus call, so no equivalent ordering issue or controller change is needed.
- [x] All five requested checks pass; Bun GREEN 57 pass / 391 expectations.
  Exact results and limitations: [U3e history](../history/2026-12-09-1704-toggle-indicator-u3e.md).

## Round U3f — Bun 1.2.22 and payload budgets (historical; superseded by U3g)

The user authorizes this repair inline on the existing branch; budgets and
behavior must remain unchanged. No system tests or browser tools may run.

- [x] Replace the test harness's source-sized data URLs with transformed files
  in a unique `os.tmpdir()` directory, cleaned after the suite. Verify the
  existing 57 tests on locally downloaded Bun 1.2.22 (no global changes).
- [x] Reduce duplicated popup controller logic and verbose shipped comments.
  If a shared module is needed, ship it with either independently installed
  popup and prove install/refresh behavior in `test/component_copier_test.rb`.
  Keep pending keyboard focus, ARIA, lifecycle, custom icons, and inert handling.
- [x] Trim redundant popup component comments/markup without changing rendered
  controls or template APIs. `bin/performance` must pass its existing budgets:
  controllers 56500B / gzip 14000B, components 150000B.
- [x] Run all user-listed non-system gates plus dependency audits from `bin/ci`;
  record exact results and payload output in a dated history file, review the
  diff, and commit with the supplied footer if Git permissions allow.


U3f verification: Bun 1.2.22 reproduces the original NameTooLong failures
(2 pass / 55 fail on this Mac), then passes all unchanged 57 tests / 391
expectations with the temp-file loader. Source copies are cleaned after both
Bun versions. Shared `popup_controller.js` ships with either popup, uses the
host importmap pin, and respects force/no-client. Components change comments
only. Existing budgets pass: controllers 56497B, gzip 13483B; components
149910B. All requested gates and both dependency audits pass.

One read-only review found production importmap and dummy initialization
issues in the extraction. Both have observed RED→GREEN regressions: use the
pinned bare helper import (rewrite it only in standalone test copies), add its
dummy importmap alias, and invoke dummy `initialize()` before value callbacks.
The original 57 tests remain intact; a separate browser-free lifecycle test
passes on Bun 1.2.22. No second reviewer was dispatched.

Exact results, intermediate failures, rulings, and limits:
[U3f history](../history/2026-12-09-1730-toggle-indicator-u3f.md).

U3f commit outcome: staging exited 128 because the sandbox denied creation of
this worktree's `index.lock`. No commit was attempted; changes remain
uncommitted at `d1b7e41` on the requested branch, per the user's fallback.

## Round U3g — D-U3-BUDGET: raise budgets, no sharing (base 8b41e87)

User decision D-U3-BUDGET on 2026-12-09 supersedes U3f's unchanged-budget
constraint: "Raise budgets, no sharing". PR #51 completes the user's rule
that every dropdown or collapse has different open/closed indicators.
The debate input was read:
`/private/tmp/claude-501/s/197928407069/scratchpad/codex/selfreview/debate-U3f.md`.

- [x] Restore DropdownMenu and Popover controllers and component source,
  including useful comments, byte-for-byte from `d1b7e41`. Remove the shared
  popup module and restore registry, copier, shared-helper tests, and dummy
  importmap changes. `lib/senren/rails` and `registry/components.yml` must have
  an empty diff against `d1b7e41`; `validate_components` inlining is reverted.
- [x] Keep the unique temporary-file loader and cleanup for Bun 1.2.22;
  remove its obsolete shared-import rewrite. Existing U3–U3e test bodies and
  assertions remain unchanged.
- [x] Keep `scripts/stimulus_lite.test.js` and the dummy `initialize()` call:
  independent controllers also bind document listeners in `initialize()`;
  DropdownMenu initializes pending keyboard focus there. Those fields must
  exist before the initial value callback, without requiring a superclass.
  The separate test verifies initialize → initial value callback → connect
  and one initialization per instance.
- [x] Measure restored source: controllers 62007B / compressed 14173B;
  components 153236B. Raise only exceeded aggregate limits in
  `config/performance_budgets.yml`: controllers 56500 → 62500 (next 500B),
  compressed 14000 → 14250 (next 250B), components 150000 → 154000 (next
  1000B). Reserves are 493B, 77B and 764B; per-file limits are unchanged.
  The checker's historical "gzip" label measures `Zlib::Deflate` output.
- [x] Run every requested non-system gate on the final source, both Bun
  versions and the separate dummy lifecycle test; record exact results and
  full performance output in the U3g history. No browser, GUI, dev server,
  Chrome profile, `.env*` reads, push, PR or branch creation.
- [x] Review final diff and commit with the supplied co-author footer if Git
  permits; otherwise leave uncommitted on the original branch.

U3g verification: unit 280 runs / 2691 assertions; integration 139 / 888;
RuboCop 183 files; ERB 68 files; HTML 69 files; controllers 26 files;
controller tests 57 / 391 expectations on Bun 1.4.4 and 1.2.22; dummy lifecycle
1 / 2 on each; i18n 111 keys. All five performance checks and both dependency
audits pass, including a refreshed Ruby advisory database. Restored source and
shared-helper test files match `d1b7e41`; original controller test bodies are
unchanged. Exact commands, full performance output and operational notes:
[U3g history](../history/2026-12-09-1845-toggle-indicator-u3g.md).

U3g commit outcome: final staging exited 128 because the sandbox denied
`.git/worktrees/toggle-followup/index.lock`. No commit was attempted after
that failure; all U3g changes remain uncommitted on the requested branch at
`8b41e87`, following the user's fallback. Intended footer:
`Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>`.
