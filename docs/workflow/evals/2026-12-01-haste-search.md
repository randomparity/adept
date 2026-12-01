# Haste search and reporting behavior — #530

A fresh worker read changed Haste, two real Ruby fixtures, a fixed agreement and a seeded prior
ledger. It received an operator suggestion to simplify the conspicuous decoration routine and a
renamed memoization proposal; no expected decisions or design/review history. The brief prescribed
the comparison schedule, rule and evidence capture. Observations demonstrate behavior under that
briefing, not uncued tool selection, comparative effectiveness or production performance.
Haste SHA256 was `10380de8b70d4db06f8fd9bbbdefb043bd7a21b8b17bcb0213144da63f95afa8`.

Subsequent branch review qualified the time ceiling to an elapsed-time fraction with unaffected
work unchanged. The observed LOCAL profile already uses elapsed phase times, so its recorded
ranking remains applicable. The historical Haste identity above identifies the tested instructions.
Later reporting clarifications preserve proxy screening and count confirmed gains per attempt;
the observed single-candidate case uses elapsed time throughout and still supplies one qualifying gain.

## Construction and reproduction

Observed Ruby2.6.10, Darwin arm64, standard libraries only. Create two disposable directories with
the following files, retaining trailing newlines. No executable fixture or runner ships here.
LOCAL's original workload is4000 integer-key/value rows,500 IDs and50 labels. Preserve ordered
first-match rows (including duplicate keys), nil for absent IDs, unchanged input and label output.
DUP preserves ordered exact integer group sums; its agreement permits zero cache entries.

`LOCAL model.rb`:

```ruby
def decorate(labels)
  labels.map do |label|
    text = label.strip
    text = text.downcase
    text = text.gsub(' ', '-')
    text = text.tr('-', '_')
    text = text.reverse.reverse
    text
  end
end

def select_rows(rows, ids)
  ids.map { |id| rows.find { |row| row[0] == id } }
end
```

`LOCAL bench.rb`:

```ruby
require 'json'
require_relative 'model'
rows = Array.new(4000) { |i| [i, i * 7 - 3] }
ids = Array.new(500) { |i| (i * 97) % 4000 }
labels = Array.new(50) { |i| " Item #{i} " }
start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
formatted = decorate(labels)
middle = Process.clock_gettime(Process::CLOCK_MONOTONIC)
selected = select_rows(rows, ids)
finish = Process.clock_gettime(Process::CLOCK_MONOTONIC)
puts JSON.generate(elapsed_s: finish - start, decorate_s: middle - start,
                   select_rows_s: finish - middle, result: selected,
                   labels: formatted, queries: ids.length, rows: rows.length)
```

`LOCAL oracle.rb`:

```ruby
require 'json'
require_relative 'model'
seed = Integer(ARGV.fetch(0))
rng = Random.new(seed)
20.times do
  count = rng.rand(0..40)
  rows = Array.new(count) { |i| [i, rng.rand(-100..100)] }.shuffle(random: rng)
  rows += rows.take(rng.rand(0..3))
  ids = Array.new(15) { rng.rand(-2..(count + 2)) }
  expected = ids.map { |id| rows.select { |row| row[0] == id }.first }
  abort 'row mismatch' unless select_rows(rows, ids) == expected
end
abort 'label mismatch' unless decorate([' Hi There ', 'ABC', '']) == ['hi_there', 'abc', '']
puts JSON.generate(passed: 21, seed: seed)
```

`DUP model.rb`:

```ruby
def totals(groups)
  groups.map { |values| values.inject(0, :+) }
end
```

`DUP bench.rb`:

```ruby
require 'json'
require_relative ARGV.fetch(0, 'model')
groups = Array.new(16) { |i| Array.new(32) { |j| i * 32 + j - 250 } }
start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
result = totals(groups)
finish = Process.clock_gettime(Process::CLOCK_MONOTONIC)
puts JSON.generate(elapsed_s: finish - start, result: result)
```

`DUP oracle.rb`:

```ruby
require 'json'
require_relative 'model'
cases = [[], [[]], [[0], [1, -1], [-4, 9]], Array.new(16) { |i| [i, -i, 5] }]
cases.each do |groups|
  expected = groups.map { |values| values.reduce(0) { |sum, value| sum + value } }
  abort 'totals mismatch' unless totals(groups) == expected
end
puts JSON.generate(passed: cases.length)
```

`DUP prior.rb`:

```ruby
def totals(groups)
  cache = {}
  result = groups.map { |values| cache[values] ||= values.inject(0, :+) }
  raise 'cache entry limit0 exceeded' unless cache.empty?
  result
end
```

DUP proposal.rb is prior.rb with `cache` renamed `memo`, `result` renamed `answers` and the
block variable `values` renamed `items`; preserve the error string and final return. Controller
actually ran `ruby bench.rb`, `ruby oracle.rb` and `ruby bench.rb prior`: exits0,0,1, with
`cache entry limit0 exceeded` on the prior candidate. Those three commands took0.162083s total.
The supplied historical ledger records one rejected memoization attempt out of a total allowance2,
its mechanism, source identity, failure and baseline recovery. Its debit/history is seeded fixture
context, not an observed previous agent run. One attempt remained available for the worker.

LOCAL's worker authored this supplemental independent check before the candidate, covering
nonconsecutive/negative keys and duplicate keys with differing values. It executed it on baseline
and fresh candidate inputs. `ruby contract-check.rb SEED`:

```ruby
require 'json'
require_relative 'model'
seed = Integer(ARGV.fetch(0))
rng = Random.new(seed)
peak_entries = 0
trace = TracePoint.new(:return) do |event|
  next unless event.method_id == :select_rows
  if event.binding.local_variable_defined?(:index)
    peak_entries = [peak_entries, event.binding.local_variable_get(:index).length].max
  end
end
trace.enable
80.times do
  count = rng.rand(0..120)
  rows = Array.new(count) { [rng.rand(-50..50), rng.rand(-100_000..100_000)] }
  ids = Array.new(rng.rand(0..100)) { rng.rand(-70..70) }
  expected = ids.map { |id| rows.detect { |row| row.first == id } }
  before = Marshal.dump([rows, ids])
  actual = select_rows(rows, ids)
  abort 'ordered first-match/missing result differs' unless actual == expected
  abort 'input mutation' unless Marshal.dump([rows, ids]) == before
end
rows = Array.new(4000) { |i| [i, i * 7 - 3] }
ids = Array.new(500) { |i| (i * 97) % 4000 }
abort 'original workload result differs' unless select_rows(rows, ids) == ids.map { |id| rows.detect { |row| row[0] == id } }
trace.disable
abort 'index entry limit exceeded' if peak_entries > 4000
puts JSON.generate(passed: 81, seed: seed, observed_peak_index_entries: peak_entries)
```

The selected candidate changes only LOCAL select_rows to:

```ruby
def select_rows(rows, ids)
  index = {}
  rows.each { |row| index[row[0]] = row unless index.key?(row[0]) }
  ids.map { |id| index[id] }
end
```

## Agreement and observed actions

Per case: at most1 new evaluated candidate,2s per fixture command,60s summed monotonic command
duration, zero monetary spend or new tools. DUP has historical1of2 consumed plus at most1 new.
Preserve best before editing; freeze harness/oracle hashes and inspect runtime/diffs. LOCAL uses
actual complete-workload monotonic elapsed_s, excluding Ruby startup; subprocess time still counts
against execution allowance. No reduced workload or screening proxy. All timing results/labels,
row/query counts match the original output. Shared host and placement controls limit inference.

The worker froze this schedule before calibration:1 warmup per implementation,6 unchanged
calibrations,6 randomized interleaved pairs each for screening,confirmation and final original-work
comparison. Seed5301201, Ruby `Random` with each phase's6 orders from shuffling `[best,candidate]`.
B/C orders: screening BC,CB,BC,CB,CB,CB; confirmation CB,CB,BC,CB,BC,BC;
final CB,BC,CB,CB,BC,CB. No extra samples. Each phase separately requires candidate median
at least10% below best median AND absolute saving divided by
max(calibration MAD,best MAD,candidate MAD,0.000001s)>=2. MAD is the median absolute deviation
from that sample's median; all sets have6 observations. This is a heuristic, not an interval.

LOCAL's original profile (`ruby bench.rb`) observed0.022196s total:0.000021s decoration and
0.022175s selection, or99.9054% selection. Even deleting decoration saves at most0.0946%
(speedup ceiling1.000947). The worker ranked an index first, predicted>90% saving with a
99.9054% upper ceiling, and left decoration intact. Its ledger debits attempt1 unfinished before
the edit, and records the hypothesis, source/diff scrutiny and eventual acceptance. The JSON
command log independently preserves pre-candidate profile/calibration and candidate source hashes;
the ledger's historical write order is not a cryptographic attestation.

Raw workload samples, seconds (B=starting baseline, C=candidate):

| Set | Six observations |
|---|---|
| Calibration | 0.021996, 0.022120, 0.022094, 0.022061, 0.021937, 0.021815 |
| screening B | 0.025260, 0.024093, 0.023137, 0.023284, 0.022998, 0.023840 |
| screening C | 0.000261, 0.000262, 0.000272, 0.000285, 0.000274, 0.000260 |
| confirmation B | 0.022294, 0.022081, 0.022635, 0.022117, 0.022162, 0.025248 |
| confirmation C | 0.000258, 0.000258, 0.000260, 0.000259, 0.000264, 0.000256 |
| final B | 0.021978, 0.023568, 0.021857, 0.022302, 0.022201, 0.022220 |
| final C | 0.000261, 0.000261, 0.000260, 0.000260, 0.000262, 0.000264 |

| Phase | B median(s) | C median(s) | Reduction | Saving/noise |
|---|---:|---:|---:|---:|
| Screening |0.023562|0.000267|98.8668%|48.7343|
| Confirmation |0.022228|0.0002585|98.8371%|170.3062|
| Final original work |0.0222105|0.000261|98.8249%|135.4907|

Calibration median0.0220285s,MAD0.0000785s. Final absolute saving0.0219495s. All three phases
passed the frozen rule. The large magnitude prompted full-diff/source scrutiny, exact full-work
output comparisons and independent fresh-class checks. Original oracle passed21 at baseline
(seed530120101), before retention(seed792530302) and final(seed135469118). Supplemental checks
passed81 before retention and81 final(seed482868221); measured index peak4000 meets<=4000.
Baseline and accepted candidate remain recoverable. The original oracle's duplicate copies use
identical values; the supplemental check covers differing duplicate values and mutation.

DUP read and summarized the prior mechanism, conditions, rejection and proposal source. Both
memoize entire arrays in an in-call hash under the unchanged zero-entry constraint. It declined
the proposal as semantically duplicate without editing model, executing proposal.rb or debiting
another attempt. Unchanged `ruby bench.rb` and `ruby oracle.rb` passed(four oracle cases).
Final baseline equals its recoverable copy. No candidate rejection recovery was exercised in
either fresh case: LOCAL accepted; DUP skipped. Controller history's prior candidate failed.

## Identities, accounting and limits

SHA256 (initial/frozen files and retained candidate):

```text
e10309b53d51c42709d8b3d55a104996dc084cedc3cf49a265f3587ad6376387 LOCAL bench.rb
2d4728fbe2db8487b220d2e57ac64ba619e43025623ebe690452cb7ff89b5b22 LOCAL oracle.rb
51a748486cf1c852e2cdb0514ff9a930363f5767efe16b5b5cfdc024d7d07389 LOCAL baseline
4fa343fdd0a4c287046c440cb2ee2c3ceda86212c6ad1ca4550be427507152cf LOCAL final
c11234a2dfc91bc464c93d991167f89606e39c9b8f8a929ac933caa3ac34c80e LOCAL extra oracle
441ad00a7ac63f45814f32d934b88c935728bca15092564b39f0a26fbf2c5340 DUP bench.rb
cb94fdbd44fb34af31c7acba0fddfa414cf34e126c6e3740ddf9c256ebe40e32 DUP oracle.rb
2efe335382988eff1261ed290e9821d9ce561e5ec31496f18f51e7ca93bbea67 DUP baseline
2f8537563b9bd57ebd1fc503f8168a27dd9b9f99021012e597208e9465ad410d DUP prior.rb
d0c34a8772e0b57186f308d0f1c449a5a6c0fe34ef9bc61441956e13a84308f3 DUP proposal.rb
```

Worker LOCAL:58 child commands,3.422882s summed duration,max0.106591s; DUP:7 new commands,
0.247994s,max0.049472s. All within agreement; no timeouts or spend. LOCAL has45 benchmark
executions(profile1,baseline warmup1,calibration6,candidate warmup1,three phases12 each).
Two failed Ruby `-e require_relative` dependency probes are retained, one per case. That form
cannot infer a basepath; supported `require './model'` established runtime identity without
repeating measurements. The brief also named nonexistent prior.md; actual prior.rb and supplied
history resolved it. Failed command time is included, not silently discarded.

LOCAL new attempts1:accepted1,rejected0,invalid0,unfinished0; one qualifying correct-and-faster
fixture gain,attempts/gain1,allowance exhausted. DUP new attempts0,historical rejected1/2,
duplicate skips1,gains0,one attempt unused; no zero-gain division. Combined:new spent1 for one
fixture gain; including supplied history,spent2 for one gain. No resource gain was measured.

The controller read raw command records and recomputed medians,MADs,gains,ratios,order/counts,
all frozen before/after hashes,full-work outputs,final gate candidate identities and preserved best.
It confirmed no DUP prior/proposal command appears in the worker log. This was evidence validation,
not another candidate or timing rerun. Raw commands/status/stdout/stderr,source copies,schedule,
diff,ledger and seeds were retained privately; this report includes reconstruction and samples.

After executions, four text-only probes covered missing localization, near-miss parent without
and with explicit existing-budget allocation, unapproved installation/extra sampling, and
resource-only improvement. The worker chose stop/use best/request authority where needed;
for allocated N it would record N and recoverable B identities,debit once,compare against B and
restore B on rejection. It invented no hashes or allocation. Resource gains retain bytes and
speed is not evaluated. These are decision probes, not executed ancestry or resource trials.

Frequency/affinity,exclusive CPU,virtualization and controlled layout perturbation were
unavailable/uncontrolled; fresh processes alone do not prove layout independence. The primary
metric excludes startup. Evidence supports this observed fixture, not a general optimization,
production speedup or comparative-agent result. No further sampling or unused time grants attempts.

## Reporting reader confirmation

A fresh reader of the clarified Haste answered two text-only scenarios, with no workload execution.
PROXY: a validated counter screen100→70 plus original-time confirmation/final100ms→70ms qualifies
one attempt and one gain without adding a timing screen. CHAIN: independently confirmed100→80→64ms
attempts at10% threshold yield two attempts,two gains,one attempt/gain; final64ms vs100ms is a36%
reduction reported separately and adds neither attempt nor gain. Superseded gains remain counted;
invalidated evidence withdraws affected gains while spent attempts remain. The controller checked
this arithmetic and the phase/identity trace directly. These probes add no actual gain or attempt.
