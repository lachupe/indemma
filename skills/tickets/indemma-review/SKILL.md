---
name: indemma-review
disable-model-invocation: true
description: >-
  Independently review a batch of new Indemma tickets before closure. Check each topic and ticket criterion,
  inspect the change for regressions and record separate verdicts. Use after the required evidence is available.
---

# Independent completion review

Runs in a fresh session outside the implementation. Check `tools/status.py capacity` first. Use an available capable
model. A fresh Codex reviewer is valid when Codex is the only option. If none can run, leave the review pending.

1. Work in a checkout whose main holds the landing (the records are the records branch, ADR 0400). Use `tools/ticket_review.py list` and
   `tools/ticket_review.py prepare ID [ID...] > REVIEW.json` in scratch. Include only ready, related tickets.
2. Read each request, later answers and applicable decisions. Inspect the actual implementation diff and callers.
   Reconstruct what must remain true before reading the builder's verdict. Challenge the highest-risk regression.
   Check the test would fail for the broken behaviour and protects the existing contract. Reuse matching proof.
3. Compare every generated criterion against the evidence. Give each a `verdict` of `pass` or `fail` and nonempty
   `evidence` with an observable result and location. A topic requirement outside a slice needs an explicit
   boundary and the remaining work, never a claim the entire topic passed. The closing topic ticket must prove
   all shared outcomes in full. An unverified required result stays pending or fails. Inspect the pictures yourself
   using [visual verification](../indemma-verify-tickets/SKILL.md) when applicable.
4. Run `tools/ticket_review.py apply REVIEW.json --model=MODEL` from your own session. The tool records the session,
   model and per-ticket findings. Do not impersonate a reviewer. The findings are published on the records branch at once.
   Record failures in the open backlog. The next worker claims the ticket via `tools/task_index.py pickup ID`. Test-only proof can close after this review. A visual pass goes to the user.
   Other player-visible results still need the dated no-picture decision under ADR 0294.
5. Optional third-party reviews via `tools/ext_review.py` ([external-review.md](../../../docs/manual/external-review.md),
   ADR 0437): agents and the coordinator may propose a third-party reviewer for suitable non-visual or quota-constrained
   changes (`tools/ext_review.py propose`), must ask the user first, must never block waiting on the user if they are
   away, and formal ticket closure requires the user's `--apply` confirmation.
   After approval, `tools/chatgpt_review.py` prepares the ChatGPT prompt and watches for the downloaded review.
   A session that implemented the ticket cannot apply the result.
