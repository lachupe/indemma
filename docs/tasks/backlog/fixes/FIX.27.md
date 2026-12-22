---
id: "FIX.27"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.27"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2567-2583"
closed: "2026-11-02"
---

# FIX.27 The exit collector looks very slowly

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2567 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2567–2583

- **FIX.27 The exit collector looks very slowly** (F H · U H · I M · C S) *the user, live test 2026-10-03 (the same
  session)*: "looking for exits is very slow". Ideas to weigh (no research done): several `look <dir>` per prompt
  instead of one look a round trip; the mapper's quiet command (5b4d827d, `look` is allowlisted) so the looks and their
  replies stay out of the transcript and need no waiting on the player's prompt; a shorter wait and STALE_MS; skipping
  exits whose description another source already gives; a visible "collecting n of m" so the pace can be judged.
  FIRST (the session's capture, archive: tasks/live-test-2026-10-03/README.md (git tag docs-archive-2026-10-21)): 30 of 34 looks came back to MMapper as
  Room.Look kind "empty" with no lines, so the looks mostly collect nothing: find why before speeding them up.
  **Built 2026-10-03** (CHANGELOG): the capture's raw text shows MUME answers `look <dir>` along a plain exit with
  its prompt alone, so "empty" is MUME's answer, not a lost reply; it was never filed, so every visit asked again.
  It is filed now (`description` "", `nothing` true) and the exit counts as known. One look went into MUME's pager
  at a shop list ("Type help for help on the text viewer."): the collector now waits while the pager is open. The
  interval between looks is 1.5 s (was 4 s). Unverified live: the pace, and whether 1.5 s disturbs play.
  **Checked 2026-10-08:** on main (6d96568c; tests/collector_smoke.gd green). Since FIX.43 a look also waits 2 s after
  the player's own command and 1.5 s after the room changes, so a room of four unknown exits takes about 7.5 s of
  standing still and a player walking through collects nothing there; each exit is asked once ever (exits.json). Open
  only as the user's verdict in a live session (*live*): if it is still slow, the choices are the looks through
  MMapper's quiet command (out of the transcript, no need to wait on the player's typing) or a shorter settle.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
