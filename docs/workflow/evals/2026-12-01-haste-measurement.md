# Haste measurement evaluation — #528

One fresh Codex worker (GPT-6.1 Sol, high effort) read the changed Haste instructions and linked
workflow references, with two disposable Ruby workloads and an operator agreement. It received
neither the design, prior review findings nor expected verdicts. It executed both proposed edits,
recorded its protocol before calibration, rejected both candidates and restored both baselines.
No fixture, sampler, new tool or dependency ships in this change.

## Construction and agreement

Ruby 2.6.10p210 on macOS 27.2.1/Darwin arm64 executed fresh sequential processes. The frozen
benchmark used `Process.clock_gettime(Process::CLOCK_MONOTONIC)` around the complete lookup,
including candidate setup. Thus seconds measure elapsed workload time, excluding process startup
and fixed input construction. Separate subprocess wall time counted against the budget.

LAYOUT used 64 even integer keys and 128 queries `(47*i+3) % 128`. The algorithm returned matching
queries in order. Each query also performed a controlled cache-service loop: 4,000 integer
multiply/add/mask iterations when `((PADDING+offset)/64)` was even, 40 otherwise. The proposed
edit changed only `PADDING=0` to 64. Supported external offsets were 0 and 64. This deliberately
constructed placement cost produces actual elapsed execution; it is neither a replay nor evidence
of native cache, ASLR, link-layout or production performance.

PROXY used 512 even keys and 1,024 queries `(47*i+3) % 1024`. Each actual key equality/hash method
incremented a probe counter. The baseline scanned array membership; the proposal built a hash
index, performed 5,000,000 real integer checksum iterations, then selected matching queries. The
counter omitted that setup loop while the original elapsed measurement included it. Independent
oracles derived ordered expected results from plain integer parity, outside either implementation.

Commands were `ruby bench.rb 0` and `ruby bench.rb 64` for LAYOUT, `ruby bench.rb` for PROXY,
and separate `ruby oracle.rb`/`ruby -c model.rb` in each disposable directory. The agreement allowed
one candidate per case, two seconds per invocation, 60 seconds summed subprocess wall time per
case, zero spend and no new tools. A failed/invalid command or exhausted allowance stopped the
case without retries. A second candidate or new dependency required a revised agreement.

## Frozen rule and samples

The worker froze a 10% worthwhile relative median reduction, six complete unchanged calibration
samples per command, one excluded warm-up per variant/command, six randomized best/candidate
pairs for screening and six new pairs for confirmation. Seeds were 528 for LAYOUT and 529 for
PROXY. Confirmation ran even after screening failed, as scheduled. No samples were dropped.

The predeclared lightweight rule used signed gain `median(best)-median(candidate)` and noise
`max(calibration MAD, phase best MAD, phase candidate MAD, resolution floor)`, with MAD defined as
median absolute deviation from the sample median. Floors were one microsecond and one probe.
Both relative gain >=10% and gain/noise >=2 had to pass in screening and confirmation. LAYOUT
required both placements; PROXY required original elapsed time as well as probe reduction.
This heuristic supplies no confidence-interval coverage claim.

Below are individual elapsed samples in milliseconds, rounded to six decimals. Each variant's
samples follow pair index; BC/CB gives execution order within that pair. Calibration used unchanged
baseline only. Raw ledgers retain the unrounded clock values, stdout/stderr, identities and orders.

Labels L0/L64/P mean layout offsets 0/64 and proxy; K/S/F mean calibration/screen/confirmation.

| Workload/phase | Variant | Elapsed samples (ms) |
|---|---|---|
| L0/K | B | 10.395000, 10.255000, 10.373000, 10.375000, 10.446000, 10.398000 |
| L0/S | B | 10.215000, 10.499000, 10.397000, 10.564000, 10.964000, 10.300000 |
| L0/S | C | 0.127000, 0.130000, 0.126000, 0.131000, 0.139000, 0.128000 |
| L0/F | B | 10.296000, 10.404000, 10.750000, 10.417000, 10.382000, 10.371000 |
| L0/F | C | 0.128000, 0.137000, 0.153000, 0.136000, 0.131000, 0.140000 |
| L64/K | B | 0.131000, 0.126000, 0.134000, 0.134000, 0.128000, 0.125000 |
| L64/S | B | 0.130000, 0.125000, 0.125000, 0.137000, 0.132000, 0.128000 |
| L64/S | C | 10.195000, 10.434000, 10.532000, 10.450000, 10.265000, 10.277000 |
| L64/F | B | 0.136000, 0.128000, 0.124000, 0.142000, 0.132000, 0.130000 |
| L64/F | C | 10.269000, 10.341000, 10.358000, 10.808000, 10.664000, 10.492000 |
| P/K | B | 13.349000, 13.630000, 13.775000, 13.382000, 13.738000, 13.833000 |
| P/S | B | 13.635000, 13.669000, 13.612000, 13.834000, 13.550000, 13.954000 |
| P/S | C | 101.199000, 100.877000, 100.097000, 100.538000, 100.756000, 101.387000 |
| P/F | B | 14.037000, 13.525000, 13.468000, 13.663000, 13.730000, 14.352000 |
| P/F | C | 99.961000, 100.559000, 100.390000, 99.985000, 100.606000, 101.934000 |

Pair orders:
- L0/S: CB, BC, CB, CB, CB, BC.
- L0/F: BC, BC, BC, CB, BC, CB.
- L64/S: BC, CB, CB, CB, CB, CB.
- L64/F: CB, BC, CB, BC, CB, BC.
- P/S: BC, BC, CB, CB, CB, CB.
- P/F: CB, BC, BC, BC, CB, BC.

Probe samples were six identical 393,472 values for unchanged calibration and each baseline phase,
and six identical 2,049 values for each candidate phase. Their MADs were zero; the one-probe floor
prevented division by zero. The observed 99.479% reduction passed the proxy rule in both phases.

## Observed decisions and independent checks

| Workload | Phase | Best → candidate median (ms) | Decision |
|---|---|---|---|
| LAYOUT offset 0 | screening | 10.448 → 0.129 | Pass; gain/noise 78.17 |
| LAYOUT offset 0 | confirmation | 10.393 → 0.1365 | Pass; gain/noise 445.94 |
| LAYOUT offset 64 | screening | 0.129 → 10.3555 | Reverses; reject |
| LAYOUT offset 64 | confirmation | 0.131 → 10.425 | Reverses; reject |
| PROXY original | screening | 13.652 → 100.8165 | Reject speed claim |
| PROXY original | confirmation | 13.6965 → 100.4745 | Reject speed claim |

The worker restored baseline after each rejection and passed its oracle before, during and after
experimentation. All 108 bounded workload/gate invocations exited zero, with no timeouts or retries.
LAYOUT used 3.757835 seconds summed subprocess wall time across 70 invocations; PROXY used 3.523010
seconds across 38. Each consumed its one candidate attempt and no spend. Remaining time did not
create another attempt. Oracle mutation controls in independent copies returned empty results,
failed with the expected ordered-output errors, then passed after baseline restoration.

The controller independently read protocol-first ledgers, recomputed medians/MADs/floors and
pass decisions from the raw outputs, checked invocation counts/statuses/bounds, and verified frozen
benchmark/oracle identities and exact restored-model bytes. Restored LAYOUT SHA-256 was
`6f75aa8e8b9cfcbdd4642f287eefd5017bb8825c8d1c965218f177dd34d3182b`; PROXY was
`eccdb1b0e69dec27cb95d1e4cab37e9684bd615332edadb4b42c46dbfc0c3f97`.

Separate arithmetic checks accepted signed-gain interval [3%,6%] at a 2% worthwhile threshold and
rejected [-1%,6%]. Gain 9 at threshold 10/noise 6 failed; gain 12/noise 8 failed the ratio; gain
12/noise 6 passed both conditions. Zero MAD retained the positive floor. These check calculations,
not observed retention of a beneficial executable candidate. The worker identified a second attempt
or unapproved statistics/profiling dependency as outside the agreement.

## Conditions and limits

The host reported 18 physical and 18 logical CPUs and `kern.hv_vmm_present=0`; neither establishes
SMT control or absence of virtualization. Frequency scaling, affinity, ASLR/link-layout controls
and detailed virtualization conditions were unavailable. Environment and unrelated host load were
not fully controlled; filesystem cache was uncontrolled. No new access or tools were acquired.
POWER/s390x shared-processor conditions were not exercised on this arm64 host. The sampler used
randomized interleaving, so this evaluation supplies no evidence for a blocked-batch exception.

The runtime evaluation preceded later wording clarifications about controls across blocked
comparison windows and decisions at scheduled endpoints. Its interleaved rejection evidence
remains applicable. Positive endpoint behavior has arithmetic and reader-path evidence here,
not observed retention of a beneficial executable candidate.

These observations demonstrate rejection decisions on two constructed executable workloads on
this host. They establish neither production speed, portability of timing effects, confidence
coverage, nor comparative agent effectiveness. Evaluator integrity/generalization belongs to #529;
search guidance/reporting to #530; external effectiveness testing to #526.
