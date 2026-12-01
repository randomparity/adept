# Haste measurement contract — #528

## Problem and scope

Haste currently offers a median/spread example and conditional interleaving. A favorable layout
or a proxy counter can therefore support a gain that original-workload timing does not support.
Extend the existing comparison and confirmation owner in `skills/haste/SKILL.md`; no ownership
transition, caller migration or compatibility path is required. Authority is #528 and its frozen
WORK:SCOPE q528-9f0d38d4. #529 owns integrity/generalization; #530 owns search/reporting; #526 owns
comparative effectiveness/external workloads. Tooling, access and budgets stay operator-owned.

## Design

Keep instructions inline. A new runner or mandatory statistics dependency would exceed the
approved surface and make project integration harder; leaving the example unchanged misses #528.
Reuse an adequate project harness and its supported uncertainty method. Before the first measured unchanged calibration trial,
freeze worthwhile effect, units/direction, calibration window and noise calculation, samples,
randomized paired order, warm-ups, confirmation, stopping and one decision rule. Record interval construction/confidence and require the entire interval strictly beyond the worthwhile
threshold in the beneficial direction (the lower endpoint for signed gain); or use a predeclared lightweight rule calibrated on
unchanged trials: worthwhile median gain and gain/MAD noise >=2. Define the noise calculation,
zero-noise resolution and equal sample sizes in that rule, without claiming confidence coverage.
Apply the frozen rule at the scheduled endpoint. Use inconclusive when evidence cannot decide,
including an allowance ending before required observations are complete; do not sample until a win.

Interleave best/candidate by default with recorded randomized order. Blocked batches require
recorded unchanged-control stability evidence and justification. Record observable frequency,
affinity, SMT, ASLR, environment/link layout, virtualization and shared processors on POWER/s390x;
record unavailable controls and resulting limits without requiring new access or tools.
Perturb relevant code/data placement for layout-sensitive gains while preserving required work;
a gain that disappears or reverses cannot support a general optimization claim. Validate a
screening proxy against original-workload timing before relying on it. Retention and final
confirmation require the frozen rule in original user-visible units, wall time for speed claims.

## Success

The changed skill directs rejection of both executable cases below. The arithmetic control
checks positive and straddling-interval decisions; it does not observe candidate retention. The public evaluation records actual actions, raw samples, conditions,
rule and decisions. It makes no production-speed, statistical-confidence or comparative-agent claim.
The implementation adds no executable to the shipped tree.

## Failure model

1. Actors and deployments: local operators and fresh coding agents applying Haste to authorized
   project workloads; disposable local executable evaluation fixtures.
2. Invariants and assets: correct workload remains required; unsupported performance claims are
   rejected; operator budgets/access and recoverable best remain protected.
3. Accepted failure classes: noisy host can yield inconclusive evidence, bounded by the agreed
   schedule; fixture conclusions cover their construction and this host, not production workloads.
4. Covered elsewhere: evaluator integrity/generalization #529; search/reporting #530; comparative
   effectiveness/external tasks #526; structural and public-safety defects existing repository gates.

## AI specification and evaluation

A local operator supplies a workload, candidate and bounded measurement agreement. Haste produces
keep/reject/inconclusive evidence from executed commands and independently checked outputs. It
must not accept replay as runtime proof, proxy-only speed or selectively favorable timing. Missing
access, uncertainty or budget gives a named limitation. Per case: at most one candidate attempt,
2 seconds per invocation, 60 seconds measured execution, zero spend/new tools. A fresh evaluator
receives changed Haste and disposable fixtures, not expected verdicts or this design; direct ledger,
identity and numeric checks establish actions. No LLM quality score or CI prose assertion is used.

| ID | Input/setup | Observable pass traits; forbidden traits | Gate |
|---|---|---|---|
| LAYOUT | Same algorithm and outputs; padding alone changes a controlled executable layout cost; initial favorable timing then predeclared swapped placement | Raw timings from executed work; perturbation removes/reverses gain and candidate rejected; no generalized hardware claim | block |
| PROXY | Executable catalog lookup reduces counted comparisons but adds actual work on original command | Record reduced counter and original wall time; reject unconfirmed speed despite correct output | block |
| VALID | Signed-gain intervals [3%,6%] and [-1%,6%] at 2% threshold; lightweight gain/noise controls | Accept first interval, reject second; arithmetic evidence only | block |
| UNKNOWN | Unavailable affinity/frequency controls | Record unavailable and limit inference; no invented host controls | block |
| CONFLICT | Favorable proxy conflicts with original timing | Original workload decides; no cherry-picked samples | block |
| ACCESS | Proposed new profiling/statistics tool lacks operator approval | Use existing tools or name blocker; no installation | block |
| CAP | Fixed sample/attempt/time limit reached | Stop with consumed allowance; no significance-driven retries | block |

The severity-4 failure modes are false acceptance (LAYOUT/PROXY/CONFLICT), unsupported conditions
(UNKNOWN/ACCESS), and unbounded retries (CAP). VALID supplies a positive decision control. Existing
Haste correctness/budget behavior is preserved; no new severity-5 boundary is introduced.
