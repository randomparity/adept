# Bind host evidence to a reusable baseline

Expected implementation size: 35–70 changed lines (M) — one shared rule and four consumers.

## Global Constraints

Use the base-tip record, four stable detector families, private evidence and existing
applicability gates. Preserve all current response rules for failures. Work from
the target checkout. Do not change the detector, classification helper or concurrency.

## Task 1 — Define and consume the fingerprint

Extend references/true-seeing.md with canonicalization, validation and reuse.
In skills/attunement/SKILL.md retain the stable lines and digest from the activated guardrail shell. In
skills/campaign/SKILL.md replace unconditional resume reuse with a current
applicability comparison before the baseline phase. In skills/forge/SKILL.md
preserve checkout-specific setup and migrate reuse and failure reports to the same
rule. In skills/detect-curse/SKILL.md list stable observations for same-SHA local-red/CI-green divergence before forming
hypotheses and require them before an environmental exit. Set the plugin version to 7.40.0.

- Mode: task-test-not-applicable: workflow decisions are followed by a model. Manually exercise
  the design table, checking the selected action and reported facts for each case.
- Mode: focused-test: dry-run the reference's canonical algorithm against two detector
  captures with only volatile changes and one with a stable change. Expect equal,
  then unequal hashes. Remove a required family and expect no usable digest.
- Run the detector and baseline fixture suites with
  `just test detect-host-architecture attunement-baseline` and expect all matched suites to pass.
  Check the reserved version with `jq -e '.version=="7.40.0"' .claude-plugin/plugin.json`.
  Run commit checks and the managed push hook's isolated full guardrail, then confirm both OS jobs.
