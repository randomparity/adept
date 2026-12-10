# Show base failures and record a bounded campaign grant

Campaign extends step 4's plan display and confirmation and step 7's follow-up routing.
The private manifest remains the record. The implementation is workflow Markdown.

Expected implementation size: 75–120 changed lines (S) — plan and follow-up edits plus the offline evidence record

## Global Constraints

- Keep existing baseline collection, resource sizing, scope approval, dependency, review,
  and commit-bound merge rules. This change adds workflow instructions and dry-run evidence.
- Keep grant text and provenance in existing private manifest notes. Only public-safe
  source evidence may enter a GitHub draft.
- Use the serial assignments `0115` and `7.46.0`.

## Task 1 — Campaign plan and follow-up routing

### Interfaces

- `skills/campaign/SKILL.md` owns the step 2 baseline, step 4 plan and step 7 routing.
  Consume the existing campaign identity, base SHA/branch, baseline classification,
  question binding and manifest notes. Keep other existing callers and contracts.
- `docs/workflow/evals/2026-12-10-campaign-base-fix-grant.md` records the offline replay.
- `.claude-plugin/plugin.json` supplies the shipping version.

### Verification

- Mode: task-test-not-applicable. The actor evaluates a bound reply, a live reproduction
  and a dedup result at runtime. A textual assertion cannot establish the actor's
  choice and action. Replay the recorded-manifest cases from the spec.
- Mode: focused-test. Check the required version bump with the existing plugin version
  gate. Its pre-change red is a changed tree with the old version; its green has 7.46.0.

### Steps

1. Preview the red baseline row before triage and include it at step 4 with the separate choice.
   Store the exact offer, decision, binding and provenance privately and re-read them.
2. Route proven cause-only candidates through the grant in step 7. Verify open matches,
   preserve bounty's evidence and create checks, and apply quest-log's risk label rule.
   Reconcile proven dependents through existing blocked-row and reservation rules.
3. Set the plugin version to 7.46.0. Run `just test plugin-version create-verified-issue` and the version gate
   with `BASE_SHA` set to the pinned base. Expect both to exit 0.
4. Perform the offline replay against a synthetic recorded manifest. Record its invented
   decision, provenance, queue effects and dry-run routes in the evaluation. Commit through the prek
   hook. Run `just shape-check plugin-check` for assembled instructions and manifest,
   then the managed push after review. Expect a green `just ci` in the hook and Verify
   on Linux/macOS.
