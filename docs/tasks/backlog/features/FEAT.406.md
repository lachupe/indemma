---
id: "FEAT.406"
kind: "feature"
status: "superseded"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-30"
---

# FEAT.406 — Apply gathered finds (examines, looks, exits) into the game's data once their topic is done
## Goal and scope

The requests Worker takes four kinds (services/requests-worker/src/index.js KINDS: request, examine, look, exit); the client's
explorer examines what the stores have no description of (src/runtime/app/map_explorer.gd). `tools/finds.py pull` stores the
non-request finds in keep/finds/remote/records/<date>.jsonl and deletes them on the Worker, but nothing reads them into the
data the game uses. As of 2026-11-29 the stored records hold only requests (1,011), so check first whether the client posts
the other kinds at all.

Build the apply step that skill mume3d-apply-finds describes: per kind, group the stored finds by room or thing, find agreements and
conflicts across installs, write the agreed words into the store that owns that data with provenance (no character names),
mark the records applied, and list conflicts as cases for the user.

## Acceptance

- One command per kind turns stored finds into data the game reads, idempotently, with provenance.
- Conflicts never overwrite: they become a `## Cases to check` table for tools/accept.py.

## Validation

Unit tests on fixture records (agree, conflict, repeat apply); quick_gate.

## Decisions and evidence

- The user, 2026-11-29: "Skill to fetch, review and apply other gathered data - examines, exits, looks etc (when
  corresponding story is done)". Never drop look words (the user's rule).

## Handoff / resume

Updated: 2026-11-29
Commit: this record
Implemented: nothing (ticket)
Validation: none
Next action: check whether the client posts examine/look/exit finds
Blockers / unverified: whether the gathering is live
