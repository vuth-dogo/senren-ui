# Plan 031 - Development and Test Dependency CVE Patches

## Purpose

Restore the root dependency audit gate using the December 2026 Ruby advisory
database, and document the security limits of each supported Rails matrix line.
Follow `history/2026-10-26-1136-security-audit-and-cve-patches.md` and the 0.4.2
release precedent.

## Scope

- Conservatively update the flagged Rails components, Addressable, Loofah,
  Nokogiri, Puma, Rack, rails-html-sanitizer, and websocket-driver, plus only
  dependencies that must change with them.
- Keep root Rails on 8.1.x and each matrix bundle within its existing series.
- Audit all five lockfiles and run the requested non-browser verification.
- Record every version change and every remaining upstream advisory.

## Decisions

- Update the Rails family together because its components require identical
  versions. Do not upgrade unrelated dependencies.
- Preserve ignored matrix lockfiles as local compatibility artifacts, as in
  the security-patch precedent. They are absent in the clean worktree; generate
  them from the original root lock as a baseline before targeted updates.
- Preserve gemspec runtime constraints. The flagged Rails components belong
  to the existing framework compatibility range; raising the Rails floor to
  8.1 would remove supported matrix lines. Crass and ViewComponent already
  enforce the patched runtime floors introduced in 0.4.2. Host applications
  resolve their own Rails and transitive dependency versions.
- Do not suppress advisories or claim an EOL compatibility bundle is secure.
  Patch available releases within each series and record unresolved findings.
- The default advisory database cannot update its Git metadata in this
  sandbox. Use a fresh database under `/tmp` with `BUNDLER_AUDIT_DB`,
  preserving the requested `bundle-audit check --update` command.
- Do not run browser/system tests, a GUI, a dev server, push, or open a PR.

## Files to create

- `plans/031_dependency_cve_patches.md`.
- A dated `history/*-dependency-cve-patches.md` with changes and results.
- Local ignored `gemfiles/rails_{7.1,7.2,8.0,8.1}.gemfile.lock` files.

## Files to modify

- `Gemfile.lock`.
- `CHANGELOG.md`, under `[Unreleased]` / `Security`.

## Expected behavior

The root lockfile has no known vulnerabilities in the refreshed advisory
database. Each matrix lock selects the safest available compatible versions;
unsupported upstream Rails advisories remain explicit compatibility limits.

## Test strategy

- Root: `bundle exec bundle-audit check --update`.
- Matrix: select each bundle using `BUNDLE_GEMFILE` and pass an explicit
  `--gemfile-lock` path to bundler-audit 0.9.3.
- `bin/test`, `bundle exec rake test:integration`, `bundle exec rubocop`,
  `bin/matrix` (all four Rails versions), and `bun audit`.
- Review every lockfile version delta and run `git diff --check`.

## Acceptance criteria

- Root audit is clean; all required checks run and their outcomes are recorded.
- Only flagged gems and strictly necessary dependency changes appear in the
  root delta; Rails stays within 8.1.x.
- All four matrix audits are reported with any unresolved advisories and why.
- No runtime support-policy changes, advisory ignores, browser activity,
  publication, or unrelated upgrades.
- Commit locally if permitted, referencing this plan and the history record.

## Results

Completed: root audit clean, all requested non-browser checks pass, and all four
matrix unit/integration legs pass on Ruby 3.4.13. See
`history/2026-12-09-1316-dependency-cve-patches.md` for commands and results.
The sandbox blocked Git staging at `.git/worktrees/deps-cve/index.lock`; changes
remain uncommitted as authorized by the task's fallback rule.

## Version changes by lockfile

The matrix lockfiles did not exist in this clean worktree. Their before
versions below are local baselines resolved from the original root lock
under each existing matrix Gemfile. They remain ignored and uncommitted.
Nokogiri changes apply to all eight existing platforms; no platforms changed.

### `Gemfile.lock`

| Gem | Before | After |
| --- | --- | --- |
| actioncable | 8.1.3.1 | 8.1.4.1 |
| actionmailbox | 8.1.3.1 | 8.1.4.1 |
| actionmailer | 8.1.3.1 | 8.1.4.1 |
| actionpack | 8.1.3.1 | 8.1.4.1 |
| actiontext | 8.1.3.1 | 8.1.4.1 |
| actionview | 8.1.3.1 | 8.1.4.1 |
| activejob | 8.1.3.1 | 8.1.4.1 |
| activemodel | 8.1.3.1 | 8.1.4.1 |
| activerecord | 8.1.3.1 | 8.1.4.1 |
| activestorage | 8.1.3.1 | 8.1.4.1 |
| activesupport | 8.1.3.1 | 8.1.4.1 |
| addressable | 2.9.0 | 2.9.2 |
| loofah | 2.25.2 | 2.25.3 |
| nokogiri | 1.19.4 | 1.19.7 |
| puma | 8.0.2 | 8.2.0 |
| rack | 3.2.6 | 3.2.9 |
| rails | 8.1.3.1 | 8.1.4.1 |
| rails-html-sanitizer | 1.7.1 | 1.7.2 |
| railties | 8.1.3.1 | 8.1.4.1 |
| websocket-driver | 0.8.2 | 0.9.2 |
| websocket-extensions | 0.1.5 | 0.3.0 |

### `gemfiles/rails_7.1.gemfile.lock`

| Gem | Before | After |
| --- | --- | --- |
| addressable | 2.9.0 | 2.9.2 |
| loofah | 2.25.2 | 2.25.3 |
| nokogiri | 1.19.4 | 1.19.7 |
| puma | 8.0.2 | 8.2.0 |
| rack | 3.2.6 | 3.2.9 |
| rails-html-sanitizer | 1.7.1 | 1.7.2 |
| websocket-driver | 0.8.2 | 0.9.2 |
| websocket-extensions | 0.1.5 | 0.3.0 |

Rails stays at 7.1.6; no patched 7.1 release is available.

### `gemfiles/rails_7.2.gemfile.lock`

| Gem | Before | After |
| --- | --- | --- |
| addressable | 2.9.0 | 2.9.2 |
| loofah | 2.25.2 | 2.25.3 |
| nokogiri | 1.19.4 | 1.19.7 |
| puma | 8.0.2 | 8.2.0 |
| rack | 3.2.6 | 3.2.9 |
| rails-html-sanitizer | 1.7.1 | 1.7.2 |
| websocket-driver | 0.8.2 | 0.9.2 |
| websocket-extensions | 0.1.5 | 0.3.0 |

Rails stays at 7.2.3.2; no patched 7.2 release is available.

### `gemfiles/rails_8.0.gemfile.lock`

| Gem | Before | After |
| --- | --- | --- |
| actioncable | 8.0.5.1 | 8.0.5.2 |
| actionmailbox | 8.0.5.1 | 8.0.5.2 |
| actionmailer | 8.0.5.1 | 8.0.5.2 |
| actionpack | 8.0.5.1 | 8.0.5.2 |
| actiontext | 8.0.5.1 | 8.0.5.2 |
| actionview | 8.0.5.1 | 8.0.5.2 |
| activejob | 8.0.5.1 | 8.0.5.2 |
| activemodel | 8.0.5.1 | 8.0.5.2 |
| activerecord | 8.0.5.1 | 8.0.5.2 |
| activestorage | 8.0.5.1 | 8.0.5.2 |
| activesupport | 8.0.5.1 | 8.0.5.2 |
| addressable | 2.9.0 | 2.9.2 |
| loofah | 2.25.2 | 2.25.3 |
| nokogiri | 1.19.4 | 1.19.7 |
| puma | 8.0.2 | 8.2.0 |
| rack | 3.2.6 | 3.2.9 |
| rails | 8.0.5.1 | 8.0.5.2 |
| rails-html-sanitizer | 1.7.1 | 1.7.2 |
| railties | 8.0.5.1 | 8.0.5.2 |
| websocket-driver | 0.8.2 | 0.9.2 |
| websocket-extensions | 0.1.5 | 0.3.0 |

### `gemfiles/rails_8.1.gemfile.lock`

| Gem | Before | After |
| --- | --- | --- |
| actioncable | 8.1.3.1 | 8.1.4.1 |
| actionmailbox | 8.1.3.1 | 8.1.4.1 |
| actionmailer | 8.1.3.1 | 8.1.4.1 |
| actionpack | 8.1.3.1 | 8.1.4.1 |
| actiontext | 8.1.3.1 | 8.1.4.1 |
| actionview | 8.1.3.1 | 8.1.4.1 |
| activejob | 8.1.3.1 | 8.1.4.1 |
| activemodel | 8.1.3.1 | 8.1.4.1 |
| activerecord | 8.1.3.1 | 8.1.4.1 |
| activestorage | 8.1.3.1 | 8.1.4.1 |
| activesupport | 8.1.3.1 | 8.1.4.1 |
| addressable | 2.9.0 | 2.9.2 |
| loofah | 2.25.2 | 2.25.3 |
| nokogiri | 1.19.4 | 1.19.7 |
| puma | 8.0.2 | 8.2.0 |
| rack | 3.2.6 | 3.2.9 |
| rails | 8.1.3.1 | 8.1.4.1 |
| rails-html-sanitizer | 1.7.1 | 1.7.2 |
| railties | 8.1.3.1 | 8.1.4.1 |
| websocket-driver | 0.8.2 | 0.9.2 |
| websocket-extensions | 0.1.5 | 0.3.0 |

The 13 Rails-family gems move together because Rails declares exact matching
versions. websocket-driver 0.9.2 requires websocket-extensions >= 0.2.0;
Bundler selected 0.3.0. Addressable 2.9.2 and Nokogiri 1.19.7 are the patch
releases selected by conservative patch resolution. Conservative minor
resolution selected Puma 8.2.0 and websocket-driver 0.9.2. No other gems
changed during the targeted updates, and none were added or removed.

Generating the missing matrix baselines necessarily selected their Rails
series and dependencies: Rails 7.1 adds benchmark 0.5.0, cgi 0.5.2, and
mutex_m 0.3.0 and omits action_text-trix, uri, and useragent; Rails 7.2 adds
benchmark 0.5.0 and cgi 0.5.2, requires minitest < 6 (selecting 5.27.0 instead
of the root 6.0.6), and omits action_text-trix and uri; Rails 8.0 adds benchmark 0.5.0
and omits action_text-trix. These are initial compatibility resolutions,
not unrelated upgrades during security updates.

## Remaining upstream advisories

Advisory database: `22ff3aca77ace01220222b600abf7bc763f6d0cb` (2026-12-08),
1,443 entries, freshly fetched on 2026-12-09. Findings are counted uniquely
by gem and advisory, avoiding repeated platform entries.

| Lockfile | Rails | Audit exit | Remaining findings |
| --- | --- | --- | --- |
| Gemfile.lock | 8.1.4.1 | 0 | 0 |
| gemfiles/rails_7.1.gemfile.lock | 7.1.6 | 1 | 28 |
| gemfiles/rails_7.2.gemfile.lock | 7.2.3.2 | 1 | 18 |
| gemfiles/rails_8.0.gemfile.lock | 8.0.5.2 | 0 | 0 |
| gemfiles/rails_8.1.gemfile.lock | 8.1.4.1 | 0 | 0 |

All remaining findings are in Rails itself. No fixed gem releases exist
within Rails 7.1 or 7.2. Preserving compatibility matches the 0.4.2 precedent;
removing a supported series is a separate maintainer decision. These bundles
must not be described as secure. The 18 shared findings require Rails
8.0.5.2 or 8.1.4.1; the ten additional 7.1 findings have older fixed 7.2/8.x
releases, but no fixed 7.1 release. No advisory ignores were added.

| Gem | Advisory | Affected matrix lines | Title |
| --- | --- | --- | --- |
| actionmailbox | [GHSA-5957-c7qm-m469](https://github.com/rails/rails/security/advisories/GHSA-5957-c7qm-m469) | 7.1, 7.2 | Possible signature replay in Action Mailbox Mailgun ingress |
| actionpack | [GHSA-2586-8ghr-69fj](https://github.com/rails/rails/security/advisories/GHSA-2586-8ghr-69fj) | 7.1, 7.2 | Possible restoration of destroyed sessions in Action Dispatch CacheStore |
| actionpack | [GHSA-gmj8-hvj3-49mw](https://github.com/rails/rails/security/advisories/GHSA-gmj8-hvj3-49mw) | 7.1, 7.2 | Missing SameSite attribute on session cookies from Action Pack session stores |
| actionpack | [GHSA-r9jg-fmfx-2gv6](https://github.com/rails/rails/security/advisories/GHSA-r9jg-fmfx-2gv6) | 7.1, 7.2 | Possible cache poisoning in Action Pack content negotiation |
| actionpack | [GHSA-rwvh-fw6r-pwvp](https://github.com/rails/rails/security/advisories/GHSA-rwvh-fw6r-pwvp) | 7.1, 7.2 | Possible DoS vulnerability in Action Controller Live streaming |
| actionpack | [GHSA-wm3x-v3qw-4jh3](https://github.com/rails/rails/security/advisories/GHSA-wm3x-v3qw-4jh3) | 7.1, 7.2 | Possible Strong Parameters bypass in Parameters#each_key in Action Pack |
| actionpack | [GHSA-x6mj-8jx9-qhqv](https://github.com/rails/rails/security/advisories/GHSA-x6mj-8jx9-qhqv) | 7.1, 7.2 | Possible sensitive session information leak in Active Storage proxy mode |
| actionview | [CVE-2026-33168](https://github.com/rails/rails/security/advisories/GHSA-v55j-83pf-r9cq) | 7.1 | Rails has a possible XSS vulnerability in its Action View tag helpers |
| actionview | [GHSA-2p2f-4rq4-gjwc](https://github.com/rails/rails/security/advisories/GHSA-2p2f-4rq4-gjwc) | 7.1, 7.2 | Possible XSS vulnerability in Action View text helpers |
| actionview | [GHSA-68p9-83h6-5wpj](https://github.com/rails/rails/security/advisories/GHSA-68p9-83h6-5wpj) | 7.1, 7.2 | Possible XSS vulnerability in Action View tag helpers |
| actionview | [GHSA-rq8q-p985-fjq7](https://github.com/rails/rails/security/advisories/GHSA-rq8q-p985-fjq7) | 7.1, 7.2 | Possible XSS vulnerability in Action View strip_tags |
| actionview | [GHSA-v6rj-xm57-3p59](https://github.com/rails/rails/security/advisories/GHSA-v6rj-xm57-3p59) | 7.1, 7.2 | Possible XSS vulnerability in Action View highlight helper |
| activestorage | [CVE-2026-33173](https://github.com/rails/rails/security/advisories/GHSA-qcfx-2mfw-w4cg) | 7.1 | Rails Active Storage has possible content type bypass via metadata in direct uploads |
| activestorage | [CVE-2026-33174](https://github.com/rails/rails/security/advisories/GHSA-r46p-8f7g-vvvg) | 7.1 | Rails Active Storage has a possible DoS vulnerability when in proxy mode via Range requests |
| activestorage | [CVE-2026-33195](https://github.com/rails/rails/security/advisories/GHSA-9xrj-h377-fr87) | 7.1 | Rails Active Storage has possible Path Traversal in DiskService |
| activestorage | [CVE-2026-33202](https://github.com/rails/rails/security/advisories/GHSA-73f9-jhhh-hr5m) | 7.1 | Rails Active Storage has possible glob injection in its DiskService |
| activestorage | [CVE-2026-33658](https://github.com/rails/rails/security/advisories/GHSA-p9fm-f462-ggrg) | 7.1 | Rails Active Storage has a possible DoS vulnerability in proxy mode via multi-range requests |
| activestorage | [CVE-2026-66066](https://www.cve.org/CVERecord/SearchResults?query=CVE-2026-66066) | 7.1 | Possible arbitrary file read and remote code execution in Active Storage variant processing |
| activestorage | [GHSA-3f4q-8x5m-76v8](https://github.com/rails/rails/security/advisories/GHSA-3f4q-8x5m-76v8) | 7.1, 7.2 | Possible local file disclosure in Active Storage video previews and analysis |
| activestorage | [GHSA-3w93-6hmw-whh4](https://github.com/rails/rails/security/advisories/GHSA-3w93-6hmw-whh4) | 7.1, 7.2 | Unsigned Content-Type in Active Storage GCS direct uploads with cache_control |
| activestorage | [GHSA-f3w6-w445-fwh9 / CVE-2026-122006](https://github.com/rails/rails/security/advisories/GHSA-f3w6-w445-fwh9) | 7.1, 7.2 | Possible arbitrary file write and read in Active Storage image analysis |
| activestorage | [GHSA-hfr4-8rjc-97m2](https://github.com/rails/rails/security/advisories/GHSA-hfr4-8rjc-97m2) | 7.1, 7.2 | Possible circumvention of file size limits in Active Storage direct uploads to Google Cloud Storage |
| activestorage | [GHSA-p2pm-g2h6-7j5j](https://github.com/rails/rails/security/advisories/GHSA-p2pm-g2h6-7j5j) | 7.1, 7.2 | Possible DoS vulnerability in Active Storage filename handling |
| activestorage | [GHSA-v924-7rp8-4mxh](https://github.com/rails/rails/security/advisories/GHSA-v924-7rp8-4mxh) | 7.1, 7.2 | Possible arbitrary file read and remote code execution in Active Storage video previews, analysis and image processing |
| activesupport | [CVE-2026-33169](https://github.com/rails/rails/security/advisories/GHSA-cg4j-q9v8-6v38) | 7.1 | Rails Active Support has a possible ReDoS vulnerability in number_to_delimited |
| activesupport | [CVE-2026-33170](https://github.com/rails/rails/security/advisories/GHSA-89vf-4333-qx8v) | 7.1 | Rails Active Support has a possible XSS vulnerability in SafeBuffer#% |
| activesupport | [CVE-2026-33176](https://github.com/rails/rails/security/advisories/GHSA-2j26-frm8-cmj9) | 7.1 | Rails Active Support has a possible DoS vulnerability in its number helpers |
| activesupport | [GHSA-8474-xrp6-wh69](https://github.com/rails/rails/security/advisories/GHSA-8474-xrp6-wh69) | 7.1, 7.2 | Possible DoS vulnerability in Active Support safe_constantize |

