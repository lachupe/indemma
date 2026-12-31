---
id: "FIX.2259"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "House kit track"
verification: {"scenario": "At 1683 at noon from above the leaf and the wave right of the pillar show no dark dots, and from near the ornament still reads"}
topic_plan: "self"
fast_check: "lane_bend_smoke"
deep_check: "two pictures of 1683 noon: orbit 0:1.1:14 and close"
implementers: ["4b239d31-938c-5f4c-97ec-74f75b0fed03", "High Worker"]
landed: "f342696f706a 2026-12-31"
landed_work: "f342696f706a"
review: {"reviewer": "fresh review agent specks-1231", "day": "2026-12-31", "sha": "f342696f706a", "verdict": "land", "check": ["lane_bend_smoke"], "remaining": "1635 north was not photographed again; four faint dots at the bay joint are box courses, not carving", "source": "<storage>/topics/specks-1231/review.md (read-only agent with a fresh context, started by the building session High Worker)", "topic": {}, "recorded_by": "4b239d31-938c-5f4c-97ec-74f75b0fed03", "landed": "f342696f706a 2026-12-31"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2259 — Black specks on the Grey Havens low walls (the plain box parapet; 1683 west, 1635 north)
## Goal and scope

Request: dark specks on the Grey Havens low walls, 1683 west and 1635 north (title). House kit's order 486c1604c0b1, 31 Dec: "Implement the tested 35% normal tilt in Havens _rib() only. Keep geometry, shader, shadows, kit and bake inputs unchanged."
Outcome: the carved lines on sunlit walls no longer break into dark dots. The blocky dots on the plain box are gone since world 1230e.
Depends on: none
Constraints: client only; the prop at 1757 is FIX.2458.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 1683 at noon, clear, orbit 0:1.1:14: the leaf ornament and the wave right of the pillar show no dark dots.
- 1683 from near: the ornament still reads as carved lines.
- If the wave keeps its dots, its source is traced before the ticket closes.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Cause as far as proven, and the check

Seen: rented pictures of fix/havens-roofs-1229 (slab-south 1683 west, slab-east 1635 north, street-1634): a plain cream box with blocky dark dots on top and side. Drawn by: kit havens_wall, edge side low 1.6 town -> side_kits.parapet() lays one box kit:house_parts/grey_havens/bay-plain:box (role kit_plain) -> SideKitDraw.plain_box(). 25 sides of the map have this havens box (data/world side_pieces.bin of the landing checkout, 29 Dec 05:34). main (7faf72b0cd) has the same code. Proven from the files: one box per side, no second side piece in the same place on 1683 west or 1635 north; the one UV the box reads is plain plaster in bay-plain_stone.jpg and flat in bay-plain_relief.jpg. So not two pieces, not a missing texture, not a wrong material row. Not proven (no Godot): every vertex of the box has the same UV, while the palette shader takes mapped_normal() and rock_relief_uv() from UV screen derivatives, which are then rounding noise. FIX.1917 (fix/bugfixing-nobake-1229e@72fa9de07a, commit 24358a58e6) removes plain_box() and cuts the box from the kit's own module, with real UVs. Do not fix twice: after it lands, render slab-south (1683:orbit:0:1.1:14) and slab-east (1635:orbit:0:1.1:14) at noon, clear. Clean: close this. Still speckled: render once with use_normal_map off and once with relief 0 on that material to tell which read it is.

## Note 2026-12-31

31 Dec, seen on world-dbe85e8a (main 0.6.1, noon, orbit view): the plain box with blocky black dots is gone at 1683 and 1635. NOT clean: the new wall bays show broken dark hairlines and rows of dots along the cornice, the foot moulding and the carved arches. Cause not examined. Stays open. Pictures: storage/topics/after-bake1230e/specks.png.

## Independent review 2026-12-31 · f342696f706a · fresh review agent specks-1231

- reviewer: fresh review agent specks-1231
- day: 2026-12-31
- sha: f342696f706a
- verdict: land
- check: lane_bend_smoke
- remaining: 1635 north was not photographed again; four faint dots at the bay joint are box courses, not carving
- source: <storage>/topics/specks-1231/review.md (read-only agent with a fresh context, started by the building session High Worker)
- recorded_by: 4b239d31-938c-5f4c-97ec-74f75b0fed03

## Left after landing 2026-12-31

House kit (3a38b42e0aa9): keep 1635 north open for one look after landing, with the next planned Grey Havens capture, no dedicated run or bake; no expansion into the box courses. High Worker takes it with the street-level views after 1810's stonework is baked (1683, 1635, 1642, 1757, ships from 1707 west and 1724 south).

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
