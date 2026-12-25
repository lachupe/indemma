# 0548 — Rivendell wears weathered shingles, patina and open gables
Status: accepted
Date: 2026-12-24   Decided by: the user (the look, on two pictures); the rules that carry it out: the House kit session
Tags: cities, roofs, kits, houses, elven   Tickets: FEAT.766, FEAT.633

## Evidence
The user, 2026-12-24, on two pictures of Rivendell: "Go for the style on the pictures"; the samples skipped by the user's word the same day.

## Context
ADR 0174 gave Rivendell white tile roofs, dark wood on pavilions and white stone with pale wood; ADR 0530 gave its roofs the shape `gentle`. The pictures show
another look: small grey-green shingles, dark patina on the roofs' ornament, cream stone, open carved gables with a set-back wall, slender posts, deep eaves.
The pictures are private reference. No piece of them is copied; the ornament is our own.

## Decision
- Rivendell's roofs are small weathered grey-green shingles, on the planned roofs and on the older lids alike. Crests, finials, struts, verge boards, the rails of the gable balconies and their lanterns are dark grey-green patina.
- House walls and gables are cream stone, posts and tracery pale wood.
- Houses have crests, finials, struts under eaves and verges, and an open gable where the rules allow one. Leaf columns and slim pointed arches stand against a front, never as a free archway, and only against Rivendell's own stone.
- The roofs' shape in Rivendell is `broad`: the curve of `gentle` with deeper eaves (1.9 m, 1.5 m at the verge). The Grey Havens keep `gentle`, their own covering and their stone.
- A gable opens only over a way everybody sees, on free ground. A side with a hidden way looks like a side with none. A gable shut by a neighbour carries verge boards and blind tracery, never a window.
- Every house takes its ornament from its own stable key, so houses differ and a bake moves none.
- The balustrades of the public rooms stay white stone, for the rooms say so ("The low balustrade is made of the same white stone", room 104122; "the edge of the balcony is made of white stone", room 104123). A railing the words call dark is dark
  ("A low railing, dark in colour to match the walls", room 111187).
- The bridge 111186 stays white tile (its room: "covered by an arched roof of white tile"), the cottage 95144 grey slate ("roof is constructed of grey slates").
- Dark wood on pavilions stays (ADR 0174).
- Rivendell's windows have no square panes and no orange wood: the frame and the tracery are pale wood like the posts (the user, 2026-12-24, "Go for the style on the pictures"). The Grey Havens keep their own windows.

## Consequences
- Revises ADR 0174 (white tile on houses, white house walls, and its honey oak window frames: the frames of the bay windows are now the pale wood of the posts, carrying a tracery of slender interlacing pointed arches, a ring and a leaf, and no square panes) and ADR 0530 (the shape in Rivendell; the plain ridge and gable edge there).
- The planned roofs, their parts and the older lids need no bake. The planting, the yard lamps and the dark railing follow with one; the region then states `weathered_shingle` itself.

## Sources
FEAT.766, `docs/current/house-parts.md` (Rivendell's dress), `data/house_kit/elven_looks.json`, `tools/house_lab/elven_dress.py`.
