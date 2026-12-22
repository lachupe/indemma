---
id: "FIX.43"
kind: "fix"
status: "done"
priority: "P3"
area: "bugfix"
legacy_id: "FIX.43"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2695-2705"
closed: "2026-10-12"
---

# FIX.43 The collector's smaller slips in the second run

## Current triage

Final 2026-10-04 note says complete after typed-command wait and MMapper content refusal fix.

Evidence: ["TODO.md:2695"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2695–2705

- **FIX.43 The collector's smaller slips in the second run** (F M · U L · I S · C S) *the second run's capture,
  2026-10-03*: Clint the Dwarf was examined twice, as `examine dwarf` and `examine clint` (one creature, two keywords:
  the mob key should be the creature, not the word); `examine 2.rack` probed a second rack that is not there ("You
  don't see a second rack."); a collector `look north` went 62 ms before the player's own `north`
  (all-2026-10-03-134913.log:621-622): a look must not go out while the player is typing or within a short time of
  the player's last command.
  **The last part done 2026-10-03** (CHANGELOG): no look within 2 s of the player's own command.
  **The double examine done 2026-10-03** (CHANGELOG): MUME renamed "Clint the Dwarf" to "Clint" after the look; the
  collector now keeps the creatures looked at by id. Left: the `2.rack` probe, whose cause is MMapper's: its
  Room.Contents gave the content line "In the rack is a cudgel" as a container; fixed in MMapper (see its log).
  **Done 2026-10-04**: the looks also wait while the command line holds a command not yet sent. FIX.43 is complete.
