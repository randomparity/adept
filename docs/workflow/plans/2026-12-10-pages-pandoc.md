# Pages Pandoc implementation plan

Spec: `docs/workflow/specs/2026-12-10-pages-pandoc-design.md`
Issue: #593; branch `feat/pages-pandoc-593`; base `main`.
Expected implementation size: 160–260 changed lines (workflow 20–35, fixture 140–220,
manifest 2). Fixed design denominator: 250 (M), live scope assessment in #593 WORK:SCOPE.

## Global constraints

Use the approved existing Ubuntu apt path and actionable failure outcome. Preserve deployment
and post-build security guards. No ownership transition, installer alternative, dependency,
runner floor, trust change, ADR/migration, or ADR index edit. Version is exactly 7.47.3.
Exclusions empty; narrowed from issue: none. Deferrals: none.
Use `$WORK` for checkout-local paths. Shell remains Bash 3.2 compatible with tab indentation.
Use the assigned private TMPDIR and ADEPT_TEST_JOBS=4 for checks and their subprocesses.

## Task 1 — one coupled Cast unit

**Files:** `.github/workflows/pages.yml`, `tests/fixtures/pages/install-pandoc-test.sh`,
`.claude-plugin/plugin.json`.

**Verification inventory:**

- C1 normal installation order and usable executable: Mode: focused-test; fixture normal
  case expects update, policy, install, version in order and no missing-candidate annotation;
  unchanged step fails ordering/version;
  green command `just test pages/install-pandoc` exits 0. Hosted final Pages proves real
  apt install plus both rendered pages separately.
- C2 no candidate: Mode: focused-test; fixture empty-policy and Candidate:(none) cases expect
  the actionable Ubuntu source/index diagnostic and native install failure; unchanged step
  has no diagnostic. Green command `just test pages/install-pandoc` exits 0. On Ubuntu the
  same suite also observes real apt-cache with isolated empty indexes/sources.
- C3 failure propagation: Mode: focused-test; fixture update, policy, install and version
  failures expect their distinct statuses and no later operations. Unchanged step fails
  policy/version cases. Green command `just test pages/install-pandoc` exits 0.
- Mandatory manifest version: Mode: focused-test; existing `just version-check` validates the
  field; controlled non-semver mutation fails before restoring exactly 7.47.3 and rerunning
  `just version-check` green.
- Design/plan: Mode: task-test-not-applicable; human-readable workflow decisions have no
  executable consumer and prose assertions are forbidden by repository policy.

**Steps:**

1. Add the focused fixture, extracting only the actual named Install pandoc run block with
   awk. Source the existing `scripts/test-fixture-helpers.sh` for owned scratch cleanup.
   Resolve native apt-cache to its absolute path before stubs; require it on hosted Ubuntu.
   Other apt-equipped hosts may run the probe; hosts without apt still run the stubs.
   Stubs record calls; sudo delegates to the stub apt-get. Cases cover a candidate version,
   empty output, explicit `(none)`, update/cache/install/version error statuses. Linux adds
   an actual apt-cache read using that absolute path with isolated empty source file and
   sourceparts directory, status/index/cache paths; assert exit 0 and empty stdout/stderr.
2. Stage the fixture for canonical `just test` discovery. Run `just test pages/install-pandoc`
   before changing the workflow; observe a missing-diagnostic/order failure and retain red proof.
3. Change only the install block: set strict shell flags, update normally, capture policy in
   C locale, extract Candidate with awk, print the actionable diagnostic for empty/none,
   install normally, and run `pandoc --version`. Keep external stderr and native statuses.
4. Run the focused suite green. Bump `.claude-plugin/plugin.json` to 7.47.3, observe the
   existing version gate reject a controlled invalid field, restore, and rerun it green.
5. Review the diff, then run `just commit-check` and `just actions-check`; expect exit 0
   without tool warnings. Commit the coupled change. The managed pre-push exact-head `just ci`
   owns final full local verification, followed by upstream Verify Linux/macOS and Pages.
   Record final authored head, each successful run/attempt and checkout SHA. Fetch the
   synthetic merge revision from the PR and compare its tree ID with the authored head's
   tree ID before claiming equivalent content. Use existing Pages branch dispatch for
   literal-head checkout with deploy gated off. If tree IDs differ, incorporate the base
   and repeat verification on the new candidate. Never infer head identity from a green URL.

**Acceptance:** C1–C4 as specified; observed fault fixture distinguished from ordinary hosted
success. No test bypasses host sudo or changes host apt configuration. Revert restores behavior.
