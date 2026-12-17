---
id: "G.17"
kind: "feature"
status: "superseded"
priority: "P2"
area: "Gameplay needs from the logs"
legacy_id: "G.17"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "4690-4705"
---

# G.17 Call the gatekeeper: `call` and `say open` on the quick panel and a key

## Current triage

Priority follows current geometry/presentation focus; review the dated scope before implementation.

Evidence: Legacy source retained; implementation and remaining scope not independently rechecked.

## Acceptance and validation

Resolve the observable requirement below against current contracts; retain focused contract/behavior verification and explicitly report visual/live omissions.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 4690–4705

- **G.17 Call the gatekeeper: `call` and `say open` on the quick panel and a key** (F H · U H · I S · C S) *the user,
  2026-10-04: "gotta add something for 'call' at portcullis and other similar gates 'call' and 'say open' great
  candidates for the quick panel may be even hotkey. I had one back then."* At a gate a keeper opens (portcullis,
  city gates, the warded doors that answer `say open`), the door row (8.13 step 6, F5-F8) offers **Call** and **Say
  open** beside Open/Unlock/Knock, and a key sends the one that fits the current door (`$door`). Which doors take
  which: from the door's name and MUME's replies to `open` there (a refusal pointing at the keeper), learnt in play
  (G.2) and kept per door; until known, both are offered at any gate-like door (portcullis, gate, wolfgate...). The
  user's old client had such a key: worth asking what it sent.
  - Built 2026-10-04: Call and Say open on the door row, key actions `door.call` and `door.say_open`; history in docs/history/todo-done-2026-10.md.
    in data/ui/action_rules.json (Say open unverified: not in the logs).
  - **The user, 2026-10-04: "Knock, call and say open, though call and say open are usually munually exclusive.
    Either its inside and there are guards or its outside and you call".** Built (CHANGELOG): Knock is back on the
    row; Call stands where no guard is in the room (outside), Say open where one is (inside: DoorRow.guards_here(),
    by the words of the creatures' names); their keys send either anywhere. The row is one button wider than before
    G.17 and still stands whole beside the smart panel and the orders (door_row_smoke).
  - Open questions: which keys to bind Call and Say open to by default, and what the user's old client sent?

## Handoff / resume

Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): superseded; September/October note series; live items owned by a 2026-10 record (FEAT.144/145, FEAT.117, FEAT.86, FEAT.151, FEAT.137, PERF.14, HUD v1)
