# Plan 029 — Distinct open and closed indicators

## Purpose

Make every library-provided expansion indicator reflect the actual open state.
Work only in this worktree; no browser, server, system tests, preview changes,
push, PR, or other branch.

## Scope and audit

Reviewed all 64 component template/class pairs and controller actions, including
ARIA, data-state, hidden panels, native pickers, and composed components.
No details/summary or navigation_menu component exists in this revision.

| Component | Trigger | Indicator glyph? | Changes before / after | State source |
| --- | --- | --- | --- | --- |
| accordion | button per section | Chevron SVG | Yes / unchanged | aria-expanded; controller and SSR open item |
| collapsible | button | Static + | No / rotating chevron | aria-expanded; controller and SSR open: true/false |
| combobox | button | Chevron SVG | Yes, duplicated icon state / derive directly from ARIA | aria-expanded plus legacy data-state |
| native_select | select, custom-arrow mode (default) | Chevron SVG | Focus only (incorrect) / native :open | Browser-owned picker state; no author-managed ARIA |
| select | delegates to native_select | Same chevron | Same fix inherited | Native :open |
| native_select / select, native_arrow: true | select | Browser-owned arrow | Platform-owned; preserve opt-in | Native picker; no library indicator |
| dropdown_menu | div wrapping caller trigger | None supplied | Intentional caller content | aria-expanded and data-state updated on wrapper/control; root data-state |
| popover | div wrapping caller trigger | None supplied | Intentional caller content | Controller writes aria-expanded on wrapper; openValue / hidden panel |
| sidebar | icon button (hamburger) | Action icon, no expansion indicator | Intentionally unchanged icon button | aria-expanded; SSR variant and controller width sync |
| context_menu | contextmenu div with caller content | None | Intentional context-menu target | Controller openValue / hidden menu |
| dialog | caller trigger span / hidden fallback button | None | Intentional caller content / text fallback | Controller openValue / hidden panel and overlay |
| alert_dialog | caller trigger span / hidden fallback button | None | Intentional caller content / text fallback | Controller openValue / hidden panel and overlay |
| sheet | caller trigger span / hidden fallback button | None | Intentional caller content / text fallback | Controller openValue / hidden panel and overlay |
| invite_member_dialog | caller span / text button | None | Intentional caller content / text action | Controller hidden panel and overlay |
| hover_card | focusable span | None | Intentional caller content | Controller hidden panel on hover/focus |
| tooltip | focusable span | None | Intentional caller content | aria-describedby; controller hidden bubble |
| date_picker | input type=date | Browser-owned calendar action icon | Intentional native control, no library expansion indicator | Browser-owned picker state |
| top_nav | links / caller actions | None supplied | No built-in expandable menu; composed triggers audited separately | No expansion state |
| filter_bar | caller content | None supplied | Layout only; composed triggers audited separately | No expansion state |
| app_shell | caller slots | None supplied | Layout only; sidebar etc. audited separately | No expansion state |
| tabs | tab buttons | None | Selection, not expansion indicator | aria-selected / data-state=active/inactive |
| api_key_field | reveal text button | None | Text changes Reveal/Hide; password visibility, not panel expansion | Controller input type and text |
| rich_text_editor_lite | link toolbar button / content link | None | Formatting or navigation/prompt, not expandable panel | aria-pressed for formatting |

Remaining components have no built-in opening/closing trigger: activity_feed,
alert, aspect_ratio, avatar, badge, billing_plan_card, breadcrumb, bulk_action_bar,
button, calendar (inline grid), card, carousel (slide selection), cart,
checkbox, checkbox_group, clipboard, codeblock, command (inline list filtering),
data_table (sorting), empty_state, form, input, label, link, masked_input,
page_header, pagination, product_card, progress, radio_button, search_input,
separator, settings_section, shortcut_key, skeleton, stat_card, switch,
table, team_member_list, textarea, theme_toggle, typography.

## Decisions

- Use Accordion's single aria-hidden chevron and
  `group-aria-expanded:rotate-180 transition-transform` for Collapsible.
  Choose the chevron rather than a plus-to-x for consistency.
- Align Combobox with the same ARIA binding. Preserve its legacy chevron
  target/data-state writes for installed-copy compatibility; these no longer
  drive the new template's appearance.
- Native selects cannot truthfully expose picker state through authored
  aria-expanded. Use Tailwind's arbitrary peer variant `peer-[:open]:rotate-180`
  tied to the actual select, not focus, click guesses, or new JavaScript.
  Browser support for native :open remains a platform limit; do not fake ARIA.
- Preserve action-only icon buttons and caller-owned triggers without adding
  library indicators. If a built-in indicator is added later, the property
  test must check its state binding.
- No one-off CSS. This gem ships tokens, not precompiled Tailwind utilities or
  a safelist/source configuration. Installed templates live in the host's
  app/components; literal variants are discovered just like Accordion's.

## Files to create

- This plan; integration property/regression tests; browser-free controller
  regression tests if needed; dated completion history.

## Files to modify

- Collapsible, Combobox, NativeSelect templates; NativeSelect class comments
  and classes describing the native state binding.

## Expected behavior

- Closed Collapsible shows a downward chevron, open shows upward, including
  initial open: true rendering and subsequent controller toggles.
- Combobox rotation follows exactly the ARIA state maintained with its panel.
- NativeSelect and Select custom arrows follow native picker :open, returning
  when the picker closes even if the control retains focus.

## Test strategy

- Record RED before template edits: render all registered previews, discover
  open/close triggers and built-in indicators, require real state bindings.
- Render explicit open/closed states where the component provides a server
  API (Accordion, Collapsible, Sidebar); check initial panel visibility.
- For client-only/native picker state, assert a selector bound to the actual
  trigger, and execute changed-controller state transitions without a browser.
- Run bin/test, bundle exec rake test:integration, bundle exec rubocop,
  bundle exec erb_lint --lint-all, bun run controllers:check,
  bin/i18n-sync --check. No bin/system or browser tests.

## Acceptance criteria

- [x] All expansion triggers and intentional exclusions audited above.
- [x] Built-in expansion indicators use actual open state, with RED evidence.
- [x] Server-rendered open/closed Collapsible and controller toggles covered.
- [x] Required checks recorded, history written, conventional commit attempted.

## Results

### RED before implementation

`bundle exec ruby -Itest test/integration/toggle_indicators_test.rb`:
`7 runs, 61 assertions, 5 failures, 0 errors, 0 skips` (exit 1).
Tests initially shared a file; the property class was subsequently moved to
`test/integration/toggle_indicators_property_test.rb` to follow RuboCop.

| Component | Regression test | RED failure line |
| --- | --- | --- |
| collapsible, closed | test_collapsible_closed_indicator_and_panel | Expected ["flex", …] to include "group". |
| collapsible, initially open | test_collapsible_initially_open_indicator_and_panel | Expected ["flex", …] to include "group". |
| combobox | test_combobox_indicator_uses_aria_instead_of_a_second_icon_state | Expected […, "data-[state=open]:rotate-180"] to include "group-aria-expanded:rotate-180". |
| native_select / inherited select | test_native_select_and_select_indicators_use_picker_open_state_instead_of_focus | Senren::NativeSelectComponent. Expected […] to include "peer". |
| all registered components | test_every_expansion_indicator_is_bound_to_its_trigger_state | collapsible: indicator does not follow trigger state: <span aria-hidden="true" …>+</span> (also flagged combobox and native_select, including Select's delegated markup). |

### GREEN and commands

| Command | Final result |
| --- | --- |
| bin/test | 270 runs, 2638 assertions, 0 failures, 0 errors, 0 skips |
| bundle exec rake test:integration | 106 runs, 459 assertions, 0 failures, 0 errors, 0 skips |
| bundle exec rubocop | 180 files inspected, no offenses detected |
| bundle exec erb_lint --lint-all | Linting 68 files with 13 linters; no errors |
| bun run controllers:check | Syntax check passed: 26 files; Biome checked 26 files, no fixes |
| bin/i18n-sync --check | senren.en.yml up to date (111 keys) |
| bun test scripts/toggle_indicators.test.js | 3 pass, 0 fail, 24 expect() calls |
| bun run templates:lint | 69 files clean, 0 offenses |
| bun install --frozen-lockfile | 36 packages installed; no tracked dependency changes |
| git diff --check | Exit 0 |

One-shot Tailwind compilation, without a server or watcher:
`bunx --package @tailwindcss/cli@4.1.18 tailwindcss -i <temporary>/input.css -o <temporary>/output.css`
(exit 0, done in 56ms). Temporary input imported Tailwind v4.1.18 with
`source(none)` and an explicit `@source` pointing only at this worktree's
`templates/components`. Output assertions verified both literal variants:

```css
.group-aria-expanded\:rotate-180 {
  &:is(:where(.group)[aria-expanded="true"] *) { rotate: 180deg; }
}
.peer-\[\:open\]\:rotate-180 {
  &:is(:where(.peer):is(:open) ~ *) { rotate: 180deg; }
}
```

The unchanged Collapsible controller was executed from both initial states,
with repeated toggles. Combobox state transitions were executed without an
icon target, proving the template can depend solely on button ARIA. Neither
controller needed a behavior change.

### Limits

- Native picker open state is browser-owned and cannot be server-rendered;
  tests assert the binding to native :open, not a fabricated ARIA state.
  Older browsers without :open support keep a static custom arrow.
- Native-arrow opt-in and DatePicker's native calendar icon are platform-owned.
- Browser/system/visual tests were deliberately not run, per task instruction.
- Existing installed 0.3.0 copies do not change automatically; consumers need
  to update installed component templates through their normal review process.
- Initial RuboCop runs caught two classes in one test file, then a trailing
  blank line after splitting; both corrected. Final run passes.
- Local commit attempt blocked at staging: Git could not create
  `.git/worktrees/fix-toggle-indicators/index.lock` (`Operation not permitted`).
  Per task instructions, changes remain uncommitted; HEAD stays at the base SHA.
