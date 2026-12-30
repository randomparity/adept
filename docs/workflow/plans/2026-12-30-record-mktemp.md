# Record fixture isolation for #673

Prevent false verification failures for developers. The Bash stub owns a marker
inside the existing case tree. The checker and its callers keep their interfaces.

Expected implementation size: 22–34 changed lines (M) — two stub edits and one manifest line

## Global Constraints

Use Bash 3.2 on macOS and compatible Bash on Linux. Keep both copies executable
and byte-identical. Add no dependency. Apply the ADR 0022 patch bump to 8.6.3.

## Task 1 — Isolate the late failure

The record tests below own the fault injection that must survive parallel runs.
Only `.claude-plugin/plugin.json` owns the release version.

**Interfaces** — no task dependencies. Both scripts take `[scratch-dir]`.
The checker invokes `mktemp` on PATH. Preserve arguments and the section diagnostic.

### Verification

- Mode: focused-test — run the Bash block below before and after. The old
  fixture deletes the sentinel even if both suites pass. The fixed copies must
  preserve its bytes, pass the late and section cases and exit zero.
- Mode: focused-test — `BASE_SHA=origin/main just version-check` rejects the unchanged
  version on the design branch and must accept the reserved patch after the edit.

### Steps

1. From the checkout root run this one-off proof with a fresh private directory.
   Expect 220 passes on the reference host. Check any lower count against reported
   skips (such as permissions checks under root). Retain failed output for diagnosis.
   Remove only the probe directory after inspection.

```bash
set -euo pipefail
probe=$(mktemp -d "${TMPDIR:-/tmp}/record-pair.XXXXXX")
echo "$probe"
old=$probe/check-records-test-mktemp-count
echo sentinel >"$probe/expected"
cp "$probe/expected" "$old"
TMPDIR="$probe" .github/scripts/check-records-test.sh >"$probe/gate" 2>&1 &
gate=$!
TMPDIR="$probe" skills/tome-of-lore/assets/check-records-test.sh >"$probe/asset" 2>&1 &
asset=$!
first=0 second=0
wait "$gate" || first=$?
wait "$asset" || second=$?
echo "exits $first $second"
cmp "$probe/expected" "$old"
test "$first" = 0 && test "$second" = 0 || exit 1
for log in "$probe/gate" "$probe/asset"; do
  grep -E 'ok +temp file unavailable later in the run +exit=1 E-TMPFILE' "$log"
  grep -E 'the per-section comparison names itself +ok ' "$log"
  grep -Ex '[1-9][0-9]* passed, 0 failed' "$log"
done
```

2. Confirm the version failure above. In both scripts replace the counting comment
   with `# A marker beside the stub lets only its first call reach the real mktemp.`
   Keep the section and appended-line rationale. Replace the counter through the
   conditional in the late stub heredoc, keeping the following real exec unchanged.

```bash
if [ -e "\$0.spent" ]; then
  echo "mktemp: stub failure (check-records-test.sh forcing a late E-TMPFILE)" >&2
  exit 1
fi
: >"\$0.spent" || exit 1
```

3. Delete both shared counter removals per script. Set `"version": "8.6.3",`
   in the manifest. Repeat both focused checks and run `just records` for parity
   and successful record checks. Commit together with the managed hooks enabled.
   Revert that commit to roll back the implementation.
