---
name: indemma-review
disable-model-invocation: true
description: >-
  Independently review Indemma tickets once, before their branch lands: check each topic and ticket criterion, inspect the
  change for regressions and name the check that proves the fix. Use before PLEASE LAND, or for a landed ticket that
  still lacks its review. Also holds the rule for closing a ticket on the user's own word.
---

# Independent completion review

Runs in a fresh session outside the implementation. Check `tools/status.py capacity` first. Use an available capable
model, never Codex (ADR 0455). If none can run, leave the review pending.

The review happens once, before the landing (ADR 0521). `tools/ticket_review.py closing [ID...]` shows what a ticket lacks.

1. Before the landing: check out the branch at the SHA you are given and judge that commit. It must hold all the work: later
   code is not covered. For a landed ticket without a review work in a checkout whose main holds the landing. If the ticket has no
   `verification` plan, judge its request and acceptance and use `record` (step 5). If it has one, run
   `tools/ticket_review.py prepare ID [ID...] > REVIEW.json` in scratch. Related tickets share one run.
2. Read each request, later answers and applicable decisions. Inspect the actual implementation diff and callers.
   Reconstruct what must remain true before reading the builder's verdict. Challenge the highest-risk regression.
   Check the test would fail for the broken behaviour and protects the existing contract. Reuse matching proof.
3. Compare every generated criterion against the evidence. Give each a `verdict` of `pass` or `fail` and nonempty
   `evidence` with an observable result and location. A topic requirement outside a slice needs an explicit
   boundary and the remaining work, never a claim the entire topic passed. The closing topic ticket must prove
   all shared outcomes in full. An unverified required result stays pending or fails. Inspect the pictures yourself
   using [visual verification](../indemma-verify-tickets/SKILL.md) when applicable.
4. Name the check that proves the fix: a `test_*.py` or `*_smoke` that would fail without it, or `indemma-libs:TestName` for the shared C++ libraries. For a PERF ticket name the
   measured number, for a BAKE ticket the number when it is about speed and the check otherwise. If no check proves it, say so; the ticket then stays open. Say what of the ticket the work leaves undone.
5. Record the verdict. It is published on the records branch at once.
   - Before the landing: `tools/ticket_review.py record ID --reviewer=WHO --model=MODEL --sha=JUDGED --verdict=land|hold
     --check=NAME[,NAME] --source="file or message"`, with `--builder=NAME` where the record does not name the builder, `--measured="..."` for PERF or bake speed and `--remaining="..."` for unfinished work.
     The worker may enter it for the reviewer and names the reviewer and the source.
   - After it, with a plan: set `named_check` in REVIEW.json and run `tools/ticket_review.py apply REVIEW.json --model=MODEL` from your
     own session. A failed criterion returns the ticket to the open backlog.
   A HOLD stays through pickup and landing. Its own reviewer lifts it, or `--answers="how the HOLD was met"`.
   Do not impersonate a reviewer. The next worker claims a returned ticket via `tools/task_index.py pickup ID`.
6. **The user's word.** `tools/task_index.py close ID --quote="..." --day=YYYY-MM-DD --source="..."` closes a ticket when the user
   said so about it. Give his exact words, the day and where he said them. Never use it for your own opinion, a reviewer's or another
   agent's, a paraphrase, or a general permission to close things. The word closes once; a reopened ticket needs a new one. If you must interpret whether he meant the ticket, ask.
7. Optional third-party reviews via `tools/ext_review.py` ([external-review.md](../../../docs/manual/external-review.md),
   ADR 0437): agents and the coordinator may propose a third-party reviewer for suitable non-visual or quota-constrained
   changes (`tools/ext_review.py propose`), must ask the user first, must never block waiting on the user if they are
   away, and formal ticket closure requires the user's `--apply` confirmation.
   After approval, `tools/chatgpt_review.py` prepares the ChatGPT prompt and watches for the downloaded review.
   A session that implemented the ticket cannot apply the result.
