# Plan 032 — Complete open and closed indicators (U3)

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
  ViewComponents). Do not parse/re-serialize or mark it HTML-safe to inject an
  SVG on the server. Keep the existing wrapper and render a decorative chevron
  there with `group-aria-expanded:rotate-180`. During Stimulus initialization,
  move that existing SVG node into the real button/link/role=button, add `group`
  there, and move expansion ARIA from the wrapper onto that control. Plain text
  uses the wrapper as a keyboard-accessible role=button. No nested button is
  introduced. Before JavaScript, caller-button ARIA/chevron remain on the
  closed wrapper; the hidden popup already requires JavaScript to operate.
- Popover synchronizes actual-trigger `aria-expanded` and `aria-controls` with
  panel visibility for toggle, close, Escape, and outside click. Assign stable
  panel IDs using the existing deterministic ID convention (explicit root
  `id:` distinguishes otherwise identical instances). Preserve an existing
  caller `aria-controls` IDREFs and append the actual popup panel ID once.
- Sidebar swaps hamburger (collapsed) and X (expanded) SVGs using only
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
| context_menu | Right-click context target, not a dropdown/collapse toggle; no open/closed trigger button. |
| dialog | Modal action opens a separate dialog, not a dropdown or collapsible region. |
| alert_dialog | Modal confirmation action, not a dropdown/collapse. |
| sheet | Modal drawer action, not a dropdown/collapse; its dismiss icon closes the modal. |
| invite_member_dialog | Modal invitation action, not a dropdown/collapse. |
| hover_card | Hover/focus disclosure, no click expansion toggle. |
| tooltip | Descriptive hover/focus bubble, not an expansion control. |
| date_picker | Browser-owned calendar picker/icon; library does not control its glyph. |
| theme_toggle | Theme selection, no expandable panel. |
| api_key_field | Password reveal/hide, no expandable panel. |

NativeSelect/Select retain Plan 029's native `:open` binding/platform fallback.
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

## Completion

All requested checks pass; exact RED/GREEN and command results are recorded in
`history/2026-12-09-1510-toggle-indicator-followup.md`. Staging for the requested
commit failed with `Operation not permitted` creating this worktree's Git
`index.lock`; changes remain uncommitted on the original branch/HEAD.
