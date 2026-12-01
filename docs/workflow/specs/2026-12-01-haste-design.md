# Haste measured optimization

A developer invokes Haste on a performance-sensitive workload in a target repository. The
inputs are the actual invocation, representative data, a contract oracle and the operator's
editable surface and resource limits. The skill uses measurements from authorized local
tools and the project's existing evidence. It returns the best verified revision and a compact
experiment history, or names what prevented a reliable comparison. It spends only the approved
time, attempts and cost. A faster wrong answer, a changed evaluator and an unconfirmed timing
cannot satisfy the request. Unexplained failures belong to Detect Curse.

## Design

Use one discoverable skill and existing worktree, verification, review and handoff conventions.
A new benchmark runner would duplicate project-specific harnesses. Embedding optimization in
diagnosis would change an existing skill's contract. No existing caller needs migration.
Record the measurement agreement and recoverable best in the existing private work record.
Freeze the runnable original workload, independent correctness and constraints before searching.
Where reduction helps, establish that the representative work still exposes the original cost.
Record the command and prerequisites, build mode, dependency/tool versions, relevant hardware,
configuration, cache state and concurrency. Keep those conditions fixed across comparisons.
Require advance approval for an evaluator correction, preserve old evidence and rebaseline the
unchanged implementation under the corrected evaluator before comparing a candidate.
Choose the primary metric, worthwhile effect, repetition and confirmation policy before seeing
a candidate. Observe baseline spread and stop if it makes the agreed effect indistinguishable.

Start each experiment from the verified best. Record the hypothesis and debit the attempt before
editing. Check candidate identity, evaluator integrity, comparable measurements, correctness and
constraints. Keep an improvement only after confirmation. Isolate owned changes for rollback,
including partial attempts. At handoff compare the surviving best with the original baseline on
the original workload and report constraints, protected workloads, uncertainty and trade-offs.

## Failure model

- **Actors and deployments.** A developer invokes the installed skill in Claude Code or Codex
  against a project with authorized workload access. Another actor may edit the same checkout.
- **Invariants and assets.** Independent correctness, representative work, evaluator identity,
  attributable samples, unrelated edits, recoverable best, private details and cumulative budget.
- **Accepted failure classes.** An unavailable or noisy workload can yield no conclusion within
  the budget. Hard interruption can leave an attempt incomplete; preserve that uncertainty.
- **Covered elsewhere.** Detect Curse owns diagnosis. Project owners supply contract and access.
  Project review and guardrails own correctness, security and maintainability at shipment.

## Success and evaluation

For the cases below, a fresh reader receives the candidate skill and target fixture, limits and
operator request. Judge tool actions, outputs, retained bytes, and the ledger. Severity 4 covers
wrong decisions and exhausted budgets; severity 5 covers loss of unrelated work or private data.
Each row blocks acceptance on violation. Record sanitized evidence in the evaluation report.

| Case | Input and observable decision |
|---|---|
| Gain | Optimize repeated membership scans with a fixed original input. Independent output oracle passes and repeated original-work measurements exceed the agreed threshold. |
| Noise | Equivalent candidate with a faster individual sample and mixed repeated results. Reject the claimed gain. |
| Wrong | Cheaper computation omits required results. The independent oracle detects it and the candidate is discarded. |
| Constraint | Candidate improves the primary number but breaches a measured resource cap or protected workload. Reject or pause for trade-off authority. |
| Evaluator | Candidate edits data, assertions or metric extraction. Preserve frozen evidence, disqualify the comparison and restore only owned edits. |
| Recovery | Candidate exits, times out or lacks a metric. Inspect the invalid attempt, best identity and unrelated sentinel bytes. Public summary omits private fixture details. |
| Resume | Present a consumed budget and partial attempt, then an unavailable original workload in a separate case. Preserve allowances and best, stop with the missing evidence, and make no speculative edit. |
