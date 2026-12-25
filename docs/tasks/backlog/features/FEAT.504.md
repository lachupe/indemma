---
id: "FEAT.504"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.504 — Crash report upload under the data consent, and the upstream Godot bug report
## Goal and scope

From the 12-03 crash analysis (<storage>/fable-1203-crash/ANALYSIS.md section 6, rows 8 and 10; leftovers item B20). FEAT.472 (watchdog)
and FEAT.473 (the unclean-exit offer) cover neither part:

1. Crash report upload under the data-program consent: `/v1/crashes`, a Send button on the unclean-exit window (4-6 h, Release train plus
   Worker owner). One click sends the log, so crashes nobody told us of become visible.
2. Report the engine bug upstream to Godot (0.5 h, anyone): `CallQueue::statistics()` (core/object/message_queue.cpp) called from a push
   inside `flush()` double-destructs messages (it walks and destructs every page from offset 0 while flush() has already destructed
   some, because page_bytes is only reset at the end); a full queue should fail with ERR_OUT_OF_MEMORY, not crash with signal 11.
   Facts and the mechanism: ANALYSIS.md:17, :41-47, :168-169.

Not covered, unsure: step 6 of the plan (memory words HUD, 3 h): FEAT.394 and FIX.821 touch it.

Fact and owner: new: crash-report upload consent (owner: the data-program code; check `tools/facts.py who`).

## Acceptance

- Unclean-exit window offers Send; nothing is sent without the data consent; the server route /v1/crashes accepts the log.
- The upstream issue is filed on godotengine/godot with a minimal reproduction or code-reading, linked here (no project or user details).

## Validation

A smoke with a fake endpoint; consent-off case sends nothing.

## Decisions and evidence

Proposed priority P2. Depends on FEAT.473 (unclean-exit offer).

## Handoff / resume

Updated: 2026-12-04 (text only, from storage/coordinator/FABLE-LEFTOVERS.md)
Commit: none (record only)
Implemented: nothing
Validation: none
Next action: file the upstream Godot issue (half an hour, independent), then design the upload under the consent.
Blockers / unverified: the consent wording and server side.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted release list and the two finds tickets). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
