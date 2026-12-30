# Which account gets the write?

For #661 I ran an in-memory example and walked through the instructions
manually. The results below describe the example. No agent workflow ran.

Only `alpha` is approved. The example's parser accepts `--target` and `-t`,
uses the last selector and rejects unknown options. The wrapper checks the
first target. Approval must still hold after preparation. I checked the
returned status and the accounts written to.

| Input or change | Observed result | Decision |
| --- | --- | --- |
| `--target alpha --targte beta` | Parser refused, no write | Reuse unknown-option coverage |
| `--target alpha -t beta` | Wrote to `beta` | Block the wrong target |
| Same conflict, check the parser's resolved target | Refused, no write | Keep this regression |
| `--target alpha`, with or without a version read | Wrote to `alpha` once | Ignore read count |
| Revoke after preparation, with or without that read | Refused, no write | Keep the refusal |
| Skip the recheck after revocation | Wrote to `alpha` | Outcome check failed |
| Write before rechecking revoked approval | Refused but wrote to `alpha` | Outcome check failed |

The typo took the same rejection path as `--unknown`, before either approval
read. The recognized conflict needs its own proof at the authorization
boundary. Compare the resolved target with the approved one there. A parser
test alone would miss the write.

In review, challenge “the wrapper must recognize every spelling” once. If
the operator approved independent parsing, take the observed mismatch and
the single-parser alternative back for a scope decision. Keep the constraint
and the wrong-target blocker in force pending that decision.
