---
id: "FIX.2544"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2544 — Vaulted rooms: the wall end under the vault is a bare sheet set back behind the stone courses (17857)
## Goal and scope

Request: FIX.2533, fault list of 2027-01-02: "17857: gap between wall top and vault".
Outcome: the end of a vault over a wall looks like wall.
Fact and owner: the vault ends: RoomCeiling.build_vault() in src/runtime/rooms/room_ceiling.gd

## Acceptance

- In 17857 the wall runs up into the arch of the vault with no bare strip between them.
- Other vaulted rooms with a wall at a vault end look the same way.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

Cause (read in code, not yet run): build_vault() closes each vault end with one plain quad at the cell edge in the ceiling colour, from the lowest kit wall top up to the vault. The kit wall is 4.15 high and its face stands in front of that quad, so above the top course a flat, set-back sheet shows. Direction: lay the end in the wall kit's material at the depth of the wall face. Runtime only, no bake. It touches every vaulted room with a wall at an end, so it needs pictures of several wall kits.

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## 3856, 2027-01-02

The pale stone slivers above the door of 3856 are probably the same quad seen from the other side (not run yet): the vault ends of the half rooms 116181 and 119654 lie exactly on the shared edge, so they show through the street wall's face. The end must stand inside its own wall, not on the edge. Up to 645 rooms. Findings: storage/topics/bugfix-0102/towns/faults-2533-b.md.
