# Evaluation harness decision design

Issue #612, piece 1 of 4; authority:
[frozen scope](https://github.com/randomparity/adept/issues/612#issuecomment-8040551977).
Full-spec; S; fixed denominator 100. Decision:
[ADR 0128](../../adr/0128-evaluation-harness-lives-outside-adept.md).

## Problem

#612 leaves open where the harness lives, and the pieces after this one need fixed boundaries for
isolation, network access, operator replies and results. Without a record, each would decide them again.

## Approach

The record is the deliverable. This piece adds it, this design set and the version, and changes no skill,
reference or script. No responsibility moves, and `references/non-interactive-runs.md` stays as it is.

## Success

1. The record names the harness's location and says why adept is not it.
2. It says what an arm can reach, its one credential, and where scoring happens.
3. It says what the network limit is, which probes prove it, and what a task that needs packages gets.
4. It says whether trials use the non-interactive run contract, when the fixed reply is sent, how it is
   counted and what is equal in every arm.
5. It says what enters adept and how drift in adept's `gh` and Git remote use is noticed.
6. It covers #613's four arms, its trial count and the facts it reports.
7. Each point left open names the piece or issue that settles it, and nothing unbuilt is stated as done.

## Failure model

- **Actors and deployments:** the operator, who runs evaluations on their own host; authors of pieces 2 to 4,
  #613 and #614, who build on the record; people who read adept.
- **Invariants and assets at stake:** scoring material stays out of reach of the arms; the model key and the
  operator's money; a comparison in which arms differ only in their skill pack; no private name on a
  public surface.
- **Accepted:** an escape through a flaw in the container engine or kernel, because the harness runs on the
  operator's own host against models, not hostile tenants. Task solutions the model learned in training,
  because no isolation removes them; choosing tasks belongs to #613 and #614. A wrong answer from the
  stand-in outside the calls its tests and the dummy task cover.
- **Covered elsewhere:** the open points, with the owners the record names; spending approval (#603 R8).

### Threat model

- **Added boundaries,** once the later pieces exist: model-chosen commands inside an arm; its patch and
  repository, read by the export and grading containers; its session output, read by the runner; task text
  from a public benchmark, read by the agent.
- **Actors:** the agent in an arm, untrusted, which may look for an answer key without ill intent; the author
  of a benchmark task or skill pack, untrusted; the operator, trusted.
- **Controls:** points 2 to 5 of the record: no mount of private material, one limited key, plain model
  requests only, no network while grading, the probes, and no processing of arm-written files on the host.
  The runner treats session output as data.
- **Out of scope:** the provider's own handling of requests.

## Validation

The record is prose, and no gate reads its meaning. `just records` checks its structure, and
`just version-check` the version. The change adds no AI surface to adept, so it has no evaluation plan.
