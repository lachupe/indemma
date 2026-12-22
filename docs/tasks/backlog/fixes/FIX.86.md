---
id: "FIX.86"
kind: "fix"
status: "done"
priority: "P1"
area: "bugfix"
legacy_id: "FIX.86"
owner: "unassigned"
source: "docs/history/todo-before-2026-10-12.md"
source_sha256: "36da875343fa5f127512ab6b306c26d6144408ba8b946b10ef9aa39d0a350ec8"
source_lines: "1590-1611"
closed: "2026-11-02"
---

# FIX.86 Findings of 2026-10-07, not looked into

## Current triage

Lead bundle, not a single diagnosed bug; subdivide cave burial, prop/model and sky findings before work.

**Triaged 2026-10-15 (night-camera); this record is now only the chest, for the user's look:**
- Caves under the land's surface: split out as **FIX.205** (still a lead; the probe's log is gone from this machine).
- A town wall along Cobble Street's east side: split out as **FIX.206** (117082's east cell is 117659 Tidy Hobbit
  Hole, cave:mume:5262204; a decision for the user).
- Archet's cottage row without roofs: split out as **FIX.207** (all three rooms roofed by the sky rule; the lids'
  drawing not read).
- The log hut inside-the-hut-11187317: closed, answered 2026-10-10 (package 6, below).
- The dark slate-blue flat patch at the Rock Face (stone-hallway-1264144, 7972): closed, fixed by 0f44b67f2
  (2026-10-08, FIX.80): it was the land's sight-line cut opening onto the background; background pixels from the
  east 5439 -> 327 in that commit's pictures.
- The chest kind: **fixed** (data/props/rules.json): the chest's piece holds `widest` 1.0, its footprint (2 x 0.5),
  as the crate is held to 0.9. The iron-bound crate (`decor_crate_iron_bound`) stands 1.0 across instead of 1.31;
  the dark iron-bound chest (0.99) and the dungeon chest are unchanged; the orcish look's junk heap keeps the 1.48
  it was sized to by hand (`widest` 1.5 of its own, since a look's keys are laid over the piece's).
  tests/meshy_looks_smoke.gd checks every chest model within 1.0. To look at: any chest drawn with the iron-bound
  crate model (a hash per room and slot picks the model), e.g. a storeroom or a cellar with a chest.
- `found run` header refresh: closed 2026-10-08 with FIX.88.

Evidence: ["TODO.md:1590 (live snapshot 2026-10-12)"]

## Acceptance and validation

Reproduce the described defect, correct its cause and preserve a focused regression. Confirm the remaining scope rather than reopening a recorded fixed subcase.

Use the named checks in the source when relevant, then the existing quick gate. Broad map/capture/live verification follows the assigned workflow. Do not infer visual acceptance from a cached headless pass.

## Imported scope and evidence

The following is dated source material; the triage above and current decisions/contracts govern what remains. Historical owners and test counts are not current assignments.

### Source lines 1590–1611

- **FIX.86 Findings of 2026-10-07, not looked into** (the evening batch; each is a lead, not a diagnosis):
  - **Caves placed by rule on steep land under the land's surface.** The surface stands well over the floor of
    cave:mume:8635837 "Dark Cave" (+16), cave:mume:13034223 (+14) and cave:mume:14549253 "Troll Cave" (+8); the probe's
    log is /home/db/mume/storage/captures/combe-miniature/probe/all-miniatures-surface.log. A lead only: which caves,
    by how much and whether it shows are not established.
  - **A town wall along Cobble Street's east side?** After the hobbit homes outside the Shire became small models
    (ae165641) a town wall may stand along Cobble Street (117082) between the street and the home's square: check,
    and decide whether it should.
  - **Archet: the cottage row north of the well without roofs.** Seen in one capture, at 235..237,-90; not looked at again.
  - **The log hut inside-the-hut-11187317** needs the next world bake before its skies can ship (TODO B.6: a 2x3
    footprint in baked land that holds 2x2).
    **2026-10-10, package 6:** nothing to write: U1 (0e75e22f) put the three rooms' `sky: roofed` in
    readings_places.json, and found.json holds the hut as a roofed building on its 2x3 footprint since (a hand entry
    in readings.json too breaks test_readings_places: taken out again); the bake took nothing of it (a local space). Its drawing on the slope (the Sleeping Quarters' wall 3.46 over the land) is not
    measured again.
  - **A dark slate-blue flat patch beside the Stone Hallway's cave mouth** at the Rock Face (stone-hallway-1264144,
    a portal since the sky changes): unexplained.
  - **The chest kind has the crate kind's fault** (found with the fix of stairs_smoke's Dusty Cellar, 11145): its
    footprint is 0.5 (1.0 across) and its piece has no `widest`; `decor_crate_iron_bound` stands 1.31 wide at the
    kind's 0.75, `single_chest_dark_iron_bound` 0.99. No test fails on it. Hold it to 1.0 as the crate is held to 0.9?
  - **`found run` header refresh:** closed 2026-10-08 with FIX.88 (branch found); see docs/history/todo-done-2026-10.md

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: branch night/camera
Implemented: chest `widest` 1.0 (orcish heap 1.5 as before); FIX.205-194 split out; log hut, slate-blue patch and
the found header closed.
Validation: tests/meshy_looks_smoke.gd (fast tier) in the branch's quick gate.
Next action: the user's look at a chest drawn as the iron-bound crate; then done.
Blockers / unverified: the chest's new size on screen.
Proposed TODO / changelog text: "FIX.86: the evening's findings triaged: chests held to their footprint (the
iron-bound crate 1.31 -> 1.0 across); caves under the land, Cobble Street's wall and Archet's roofs filed as
FIX.205-194; the Rock Face patch was fixed by the land's cut of 2026-10-08."

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
