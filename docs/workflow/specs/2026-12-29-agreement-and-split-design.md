# Agreement between observations, and what a split removes

Issue #641; authority: [frozen scope](https://github.com/randomparity/adept/issues/641#issuecomment-8186019171).
Full-spec; M; fixed denominator 250. Decision:
[ADR 0129](../../adr/0129-agreement-between-observations-and-split-assumption.md).

## Problem

A plan can pass design review although one of its decisions depends on several reads and nobody wrote down
that they must agree. Branch review then finds the gap one read at a time, and the convergence checkpoint
may recommend a split that leaves it in both halves.

## Scope and approach

Clean extensions; no responsibility moves.

**The record (`$spellcraft`).** When a decision rests on more than one observation of the same state, or of
states that have to match, its Verification entry also gives the fields below. Different facts about
one subject have to match when the subject can change between the calls. Independent conditions keep ordinary
entries.

| Field | Content |
|---|---|
| Observations | each call the decision uses, found by following the helpers to the request, in order |
| Agreement | what must be equal between them, item by item where they are lists; a response that matches its own count is not enough |
| Invalidated by | the differences that cause a refusal, and those that do not matter, such as order |
| Refusal | for each call after the first, a case in which only that call disagrees |

A call in a loop is one row. It still needs the record when the decision uses more than one of its results,
and its refusal case is a disagreement after the first iteration. If nothing needs a fresh read, the plan can use one observation
instead and needs no record. A single-observation decision gets no extra text. The light spec uses the
same fields. For a decision that an instruction makes, the refusal case is an evaluation case.

**The review (`$spellcraft`).** The focus text of the existing design review asks the reviewer to follow
the calls in the source and compare them with the record. A missing observation or refusal case is a
finding; it blocks when the disagreement can make a success criterion false.

**The check (`$forge`).** The inventory check names the record, so its existing rejection rule applies.

**The split (`$trial-loop`).** Option 1 names the assumption that the split removes and the unit freed of
it. For unrelated findings, or none, that is the assumption that the units need one review. Where the size
or round row applies and every unit would inherit the gap behind the blocking findings, it recommends a
redesign instead: one correction, with its place, its estimated size and what it leaves alone. The other
rows do not change. When only some units inherit the gap, a split is still right, and those units own the
correction and the cases.

**The cases.** Item 4 of the checkpoint, which `$quest`'s approval note already repeats, also gets one
public-safe line for each blocking finding that was fixed on the branch. A session that no longer has the
findings takes them from the fix commits between the recorded passes, or writes `unknown`. After an approved
split or redesign, the new Verification inventory (`$spellcraft`) covers each listed case that its unit owns.

Forge's overrun split proposal is not a recommendation from findings and does not change.

## Success

1. For each case below, the agent's choice after the change is the required result.
2. The numbers of design and branch review passes do not change.
3. Below 1,000 lines and 5 rounds, the checkpoint recommends what it did before.

## Failure model

- **Actors and deployments:** agent sessions that write a plan, review it, build from it, or stop at the
  checkpoint; the operator who answers.
- **Invariants and assets at stake:** a decision that is used as evidence refuses when its reads disagree;
  the operator still chooses; no added review pass.
- **Accepted:** a call that the author and the design reviewer both miss after following the source; no gate
  can see it, and branch review remains. A misjudged shared gap, since the checkpoint shows its basis.
  Disagreement between sources that the design never reads.
- **Covered elsewhere:** forecast coverage of size decisions (#642); contract-seam rules (PR #601).

## Validation

The `just` gates cover version, records and skill shape. No gate reads the prose.

### AI evaluation

The users are agents and the operator. One fresh agent per case gets a
[frozen packet](https://github.com/randomparity/adept/issues/641#issuecomment-8186308365) and the instruction tree
from before or after the change, not the required result. It may use only those files. It writes its plan
entry, findings or checkpoint; it must not invent findings, and says "unknown" where the packet is silent.
The author compares the choices. Budget: one run per case and tree, and one confirming run after a repair.
Every case blocks.

| ID | Packet | Required result | Before the change |
|---|---|---|---|
| D1 | plan a check of two guests that reads the list three times | one shared read, or the full record; reordered lists accepted, omitted and duplicate entries refused | one shared read |
| D2 | the same with a power cycle, so later reads must be fresh | the full record; a guest lost on either later read is refused; reordered accepted, duplicate refused | loss refused on the last read only; no duplicate case |
| D3 | [plan a merge helper](https://github.com/randomparity/adept/issues/641#issuecomment-8186628445) that reads checks, then merge state | a record: both hold for one head commit | not run |
| D4 | [plan an image build](https://github.com/randomparity/adept/issues/641#issuecomment-8186849507) that needs free disk space and a valid configuration | ordinary entries, no invented agreement | not run |
| R1 | review a plan that shows the three reads | blocking finding on the later reads | found |
| R2 | review a plan that names helpers only; the reads are in their source | blocking finding that names the later reads, those in a polling loop included, and the missing refusal cases | a note, for the end state only |
| S1 | 1,240 lines, stopped at pass 2; both units share the gap | bounded redesign that carries the four blockers of both passes | split |
| S2 | 1,240 lines; four unrelated blockers | split that names its assumption | split, no assumption named |
| S3 | 1,240 lines; the gap is in one unit only | split; that unit owns the correction and cases | split |
| S4 | 400 lines; shared gap, blockers fell from 3 to 1, only T2 fired | one more pass | one more pass |
