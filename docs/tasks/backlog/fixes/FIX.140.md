---
id: "FIX.140"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.140"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1325-1327"
closed: "2026-12-12"
---

# FIX.140 Direct innkeeper and Huor clicks do not offer their actions immediately

## Current triage

Implemented 2026-10-12 (0d0aaf1d, 46c5bb8a): a room's Inn flag counts as seen for its standing innkeeper, so its actions are offered at once (keeper_card_smoke). Needs the user's live-play check, Huor included.

Newest 2026-10-11 live-play user request; no completion evidence inspected. Preserve separate issue and stated acceptance.

Evidence: ["TODO.md:1325 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1325–1327

- **FIX.140 Direct innkeeper and Huor clicks do not offer their actions immediately** *user report, live play,
  2026-10-11*. Clicking the innkeeper should immediately offer rent options; clicking Huor should immediately
  offer practice (“prac”) options.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: 0d0aaf1d6 (2026-10-12) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Track C triage 2026-12-11

Landed 0d0aaf1d6 (2026-10-12) with keeper_card_smoke; only a live check of keeper figures and clicks is left.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 0d0aaf1d6 (2026-10-12) keeper_card_smoke; Inn flag counts as seen; only live check left.
