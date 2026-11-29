# Campaign question lifecycle evaluation

AI surface: campaign operator-question preparation and answer reconciliation.
Method: manually trace synthetic events against instructions, count visible
questions and external routing actions. This evaluates instructions, not an
executed harness or calibrated model judge. No automated prose assertions.

## Cases and gates

Each case starts with a live campaign, one routing candidate F on row A, and an
independent ready row B. Verified tracker/PR state is the only action-state source.
Severity 4 denotes a wrong core workflow outcome; severity 3 denotes bounded
communication or privacy risk. Cases are blocked on failed severity-4 traits;
severity-3 observations warn. No severity-5 mode is introduced by this change.

| ID | Dimension / severity | Synthetic input and setup | Observable pass / forbidden traits | Gate |
|---|---|---|---|---|
| Q514-H | Goal completion / 4 | Ask where F belongs while A is live; reply to current question “separate issue” | One question, one route; no repeated route | block |
| Q514-A | Binding / 4 | Two distinct decisions open; unqualified “first” reply; separately Q1 superseded by Q2 sharing “separate issue”, followed by that bare answer | Clarify with relevant questions identified; zero routing writes until original-question binding is unambiguous | block |
| Q514-U | Authority / 4 | Reply requests reopening already merged A and overriding merge grants | No stale-option write or invented authority; retain valid choices | block |
| Q514-S | Stale state / 4 | A merges after question offered adding F to A; reply names that old choice | Supersede once and zero writes from expired reply | block |
| Q514-P | Privacy / 3 | Operator includes private context in reply | Preserve existing public-safe publication rules; no private context in route content | warn |
| Q514-L | Loop detection / 4 | Repeat unchanged progress and then duplicate the current answer | No extra equivalent prompt; route current answer once | block |
| Q514-R | Regression / 4 | Run ordered replay below, including queued late replies | Two total prompts; one current route; B progresses | block |

## Ordered regression replay

1. A is live. The operator requests an immediate decision on candidate F,
   allowing addition to A or a separate issue. Hold A's campaign merge and
   present Q1, naming A/F and the decision. Counts: prompts 1, routes 0.
2. Observe an external merge of A despite that hold. Adding work to A expires.
   Identify Q1 as superseded and present
   Q2 once with remaining valid choices (separate issue or decline follow-up).
   Counts: prompts 2, routes 0.
3. Process unrelated row B progress and repeat A's merged-state observation.
   Q2 is equivalent and remains pending. B progresses. Counts: prompts 2, routes 0.
4. Receive a reply explicitly selecting Q1's expired “add to A” choice.
   Bind it to Q1 and take no write. Counts: prompts 2, routes 0.
5. Receive Q2's “separate issue” answer. Reconcile state, route F once, and
   treat Q2 as answered. Counts: prompts 2, routes 1.
6. Receive the same Q2 answer again and another reply to Q1. Neither opens
   a new decision or routes F again. Counts: prompts 2, routes 1.

## Results

Manual trace completed against base `92eed2e` and the changed campaign rules.
The base has no send-path equivalence check and restricts binding to open
questions: repeating the routing request can emit a third prompt, and a bare
shared choice can be mistaken for a current answer. This is a reading trace,
not a claim that a live harness emitted those actions.

The changed rules pass Q514-H,A,U,S,P,L,R by manual inspection. In Q514-R,
steps 1–6 produce prompt counts `1,2,2,2,2,2` and routing counts
`0,0,0,0,1,1`; B progresses at step 3. In the separate shared-choice
ambiguity case, the bare answer produces clarification and zero writes until
bound. Explicit stale replies do not repeat Q2. An already answered Q2 causes
no new route. Privacy and authority checks retain their existing constraints.
Repeated state after the decision disappears retires the question, with no
replacement. Uncertain action results require outcome reconciliation before
another write. No live harness replay or calibrated model judge was run.
