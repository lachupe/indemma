---
id: "FIX.14"
kind: "fix"
status: "done"
priority: "P2"
area: "bugfix"
legacy_id: "FIX.14"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "2482-2490"
closed: "2026-11-02"
---

# FIX.14 The XP bar's floor: what is left

## Current triage

Implementation/partial fixes recorded, but live or rendered acceptance still outstanding; retain verification task, not a claim all behavior is done.

Evidence: ["TODO.md:2482 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 2482–2490

- **FIX.14 The XP bar's floor: what is left** (F M · U M · I M · C M). Done 2026-09-30 (CHANGELOG "The XP floor is
  kept in the profile", "The XP bar's exact floor and travel points"): the floor is kept per character in the
  profile; the mapper (f6f0415b) answers `info MMXP %l %x %X %t %T`
  as `MMapper.Char.Level`, the client asks quietly
  (`src/runtime/session/char_level_request.gd`), shows TP in the XP tooltip and turns the bar reddish while only TPs are
  lacking (`tests/xp_floor_smoke.gd`). Left: none of it was seen live; the floor is exact only for a level whose
  previous level was asked about while this client watched (or kept in the profile), so a level first seen mid-way
  keeps the lowest-seen estimate until the next level.
  - **Open questions:** is MUME's XP table the same for every character, or per race or class? A
    table in `data/` would make the floor exact without asking (*user*).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
