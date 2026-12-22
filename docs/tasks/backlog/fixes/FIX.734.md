---
id: "FIX.734"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.734 — Smeared elven house models: regenerate the elven cottage and house above 6k, new pictures
## Goal and scope

The user, 2026-11-30, on the elven cottages at the Grey Havens village (110560): "this cottages and all similar models gotta go or get
fixed. They are distorted and smearing and disformed", then "This needs more triangles then 6000" and "And possibly a new image?".

The elven house models kept in keep/meshy come from the first Meshy jobs of 2026-10-04/05: the old `latest` model, remeshed down to
3,000 triangles (`should_remesh`, `target_polycount` 3000), from small source pictures (669 px). Their texture smears over bent,
melted shapes. No higher-detail mesh was kept: the remesh is the only file. The rules of skill indemma-fix-models allow no fix that
adds detail (never remesh, never reshape), so the fix is a new picture and a new generation, not an edit.

Owned paths: tools/house_models.py (`Elven_Cottage` row), tools/house_waves.py (`ELVEN_HOUSE`), assets/props/meshy-houses/,
docs/model-requests.md rows `building:house-elven-village` and `building:town-house-elven`.

## The models and their verdicts

Pictures: [docs/image-batches/2026-11-30-elven-houses/](../../../image-batches/2026-11-30-elven-houses/).

| Model (keep/meshy job) | Triangles | Where it is used | Verdict |
|---|---|---|---|
| `elven-cottage` (one storey) | 2,763 | installed as Elven_Cottage on branch fix/elven-cottages-apron, not landed; drawn for 110566, 110630, 110638, 21932, 119764 | **retire**: regenerate from a new picture ([sides](../../../image-batches/2026-11-30-elven-houses/elven-cottage-sides.jpg), [in game](../../../image-batches/2026-11-30-elven-houses/elven-cottage-in-game.jpg)) |
| `elven-house` (two storeys) | 2,498 | nowhere | **retire**: back and right side smeared to mush ([sides](../../../image-batches/2026-11-30-elven-houses/elven-house-sides.jpg)) |
| `elven-dwelling-latest` (two storeys) | 2,744 | nowhere | **retire**: its door is 0.5 m wide at house size, and it has the same remesh ([sides](../../../image-batches/2026-11-30-elven-houses/elven-dwelling-latest-sides.jpg)) |
| `elven-dwelling-lite` | 2,896 | nowhere | **retire**: back and sides smeared |
| Elven_Jetty, Elven_Quay_Edge, Elven_Street_Lamp (assets/props/meshy-elven), Stone_Feast_Table (meshy-stone): the installed pieces of the same old batch | 1-3k each | the Grey Havens quays, Rivendell | **keep**: simple shapes with clean faces on every side ([sheet](../../../image-batches/2026-11-30-elven-houses/old-batch-props-kept.jpg)) |

The uninstalled pieces of the same batch (elven-archway, -doorway, -gate, -house-wall, -wall, -wall-corner, -wall-panel, -pier-head,
-quay-steps) are placed nowhere and need no verdict until a place asks for them.

## Plan (each step the user's word first where marked)

1. A new picture batch (skill indemma-picture-batches, no credits): a one-storey elven cottage and a two-storey elven house in the
   style of the kept pictures ([cottage](../../../image-batches/2026-11-30-elven-houses/elven-cottage-source-picture.jpg),
   [house](../../../image-batches/2026-11-30-elven-houses/elven-house-source-picture.jpg)): white carved stone, pale wood posts and
   brackets, vines, curved grey slate eaves (MapRoof.ELVEN's slate). Large pictures, all sides readable, the door a person's size.
   The user renders it in ChatGPT.
2. **User's word (spend):** Meshy image-to-3D, meshy-t2.5 with the N1 texture, at more than 6,000 triangles (the user: "more
   triangles then 6000"). Proposed: 12,000, the house-shell cap the user set on 2026-11-19, which is above the building class's
   6k goal and 8k cap. The class or the cap moves only by the user's word. About 20-25 credits a model.
3. Review off screen (render_views, all sides), then install through tools/house_models.py in place of the old Elven_Cottage, with
   the door measured. The branch's elven rule in house_waves.py stays as it is.

## Acceptance

- No elven house model drawn in the game shows a smeared or melted face from any side.
- Its door is at least a person's size at the size it is drawn.

## Validation

Blender stills of every side (tools/blender/render_views.py), then off-screen game captures of 110560 from above and at eye level.

## Decisions and evidence

- 2026-11-30: the cottage part of fix/elven-cottages-apron is on hold until this ticket lands. The apron fix (a house model's pad
  takes the floor round it) went alone as fix/house-apron-floor.
- 2026-11-30 the user, on the regenerated models: elven models at "very high polygon count", "t2.5 at 30k" (both ~28-30k
  triangles, over the 12,000 proposed here: the user's word wins). Installed and landed in package 3 (s1130l, b25fb8ee6).
- 2026-12-01 verdict on the after-landing pictures (storage/cities-icons/after-elven-1201/sheet.jpg, main): PASS. 110560 Cobblestone
  Street's three elven cottages stand clean on their places; 110638, 119764, 21932 inside hide their own model. The dark boxes over
  the yard are FIX.732; a neighbour room drawn round its own house model from inside (110566, 110630) is FIX.768.

## Handoff / resume

Updated: 2026-11-30 (Europe)
Commit: fix/elven-cottages-apron (the cottage install, on hold)
Implemented: verdicts and pictures
Validation: Blender stills of every model listed
Next action: the user's look in the game
Blockers / unverified: none

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ticket note: landed 2026-12-01, verification owed (FIX.791 unstage)
