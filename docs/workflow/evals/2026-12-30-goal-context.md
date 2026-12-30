# Goal context across a split and restart

For #660, I exercised the task extractor and scope selector with local fixtures.
The handoffs below are a manual walkthrough. No live workers or tracker were used.

## Isolated task

The project helps operators preview deployments safely. Epic #20 makes destructive
changes visible. Issue #24 owns deletion names after cost estimates split to #25.
The operator requires a read-only preview. Sorting is an implementation suggestion.

I extracted task 2 from a three-task plan with `skills/forge/scripts/task-brief`.
With the motivation and constraints only in the header, the result gave the
worker a list to display and a name to check, but no reason to avoid writes.
Putting the contribution in task 2 yielded this complete extract.

```markdown
## Task 2: Show deletions
Help operators avoid approving unnoticed deletions. Task 2 shows the deletion names
for #24, making destructive changes visible (#20) so operators can preview a deployment
safely. The operator requires a read-only preview. Sorting names is a suggestion.
With one deletion of cache, preview must show cache and leave the deployment unchanged.
```

The worker can distinguish a preview that silently applies the change from a
correct one without seeing the header, sibling tasks or private completion notes.

## Resumed review

I gave the scope selector two pages of synthetic comments. A later comment by
the producer named another token. A later copy with the live token came from
another author. The selector returned the original complete scope. Its outcome
reached the reviewer's unchanged charter in the walkthrough.

> Show deletion names before apply so operators can preview deployments safely
> (#20) and avoid approving unnoticed deletions (#24).

The criterion required displaying `cache` without changing the deployment.
Provenance tied read-only behavior to the operator. Cost estimates stayed with
#25. The reviewer could flag a write without requiring sorting or receiving the
private incident details or a previous verdict.

## Other routes checked by inspection

- Without an epic, connect the issue directly to safe previews. Without a
  verified project goal, record the gap in backlog drafts and defer setup.
- For a light spec use Problem, Scope, Success and Validation. For no spec
  send the charter context with the criteria. Neither route needs a plan.
- If an edited issue now requests automatic application, hold the conflicting
  work at the scope checkpoint. A split or resume cannot approve that change.
