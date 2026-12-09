# U3e — defer keyboard menu focus until visible (R4)

Branch: `fix/toggle-indicators-followup`; base: `9ab7e36`.

## Change

DropdownMenu records a pending keyboard item index before assigning `openValue`.
The deferred `openValueChanged` callback reveals the menu before applying focus.
Enter, Space and ArrowDown focus the first item; ArrowUp focuses the last item.
An already-open visible menu focuses directly, without waiting for another value
callback. Repeated keys before visibility retain the latest intent. Close,
mouse toggle and disconnect clear pending intent; mouse opening keeps its
existing focus behavior.

Popover has no call to focus its first focusable element, either before or
after opening, so it has no equivalent ordering bug. Its controller is unchanged.

## RED → GREEN

Command: `bun test scripts/toggle_indicators.test.js`.

Before production changes: **47 pass, 10 fail, 381 expectations**, exit 1.
RED line: `scripts/toggle_indicators.test.js:145`,
`expect(document.activeElement).toBe(items[index])`: expected the menu item,
received the trigger after the deferred callback revealed the panel. ArrowUp
also failed because the trigger handler did not recognize it.

After the fix: **57 pass, 0 fail, 391 expectations**, exit 0.
The harness uses queued microtask value callbacks, ignores unchanged values,
and gives menu items a focus method that rejects focus while their panel is
hidden. Regressions cover button/text triggers, all four opening keys,
already-open focus, repeated pending keys, canceled intent, and mouse focus
preservation for both DropdownMenu and Popover.

## Verification

| Command | Result |
| --- | --- |
| `bin/test` | Exit 0; 280 runs, 2691 assertions, no failures/errors/skips |
| `bundle exec rake test:integration` | Exit 0; 139 runs, 888 assertions, no failures/errors/skips |
| `bundle exec rubocop` | Exit 0; 183 files, no offenses |
| `bun run controllers:check` | Exit 0; syntax and Biome pass for 26 controllers |
| `bun test scripts/toggle_indicators.test.js` | Exit 0; 57 pass, 391 expectations |

`git diff --check` passes. Independent read-only code review found no actionable
issues and independently reran the Bun suite with the same passing totals.

Existing nonfatal Ruby warnings: open-ended gemspec dependencies, parser/Ruby
version mismatch, and Bundler using a temporary home because the user home is
not writable. The controller tests use DOM/Stimulus base doubles; they model
deferred callbacks and hidden focus but do not verify real action wiring,
MutationObserver delivery or browser rendering.

No browser, GUI, dev server, Chrome profile, system tests, `bin/system`,
`.env*` reads, push, PR or branch creation.

Commit outcome: staging exited 128 because the sandbox denied creation of
`/Users/dogo/vuth-dogo/senren-ui/.git/worktrees/toggle-followup/index.lock`
(`Operation not permitted`). No commit was attempted after staging failed;
changes remain uncommitted on the requested branch at `9ab7e36`.
Suggested subject: `fix(dropdown-menu): focus keyboard-opened items after visibility (U3e)`.
Requested footer:

```text
Co-Authored-By: Codex (gpt-6.1-sol) <noreply@openai.com>
```
