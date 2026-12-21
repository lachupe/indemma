---
id: "FEAT.703"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Improving visuals"
verification: {"visual": "Exterior wear meets soil and paving at actual spans, open gaps and interiors stay clean"}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "room_materials_smoke partial spans, public and secret entries"
deep_check: "Matched prototype street, doorway, rain and cutaway views"
implementers: ["01a2952d-d635-7351-8f3d-abd92b8fcb66", "Improving visuals"]
stage: "in-progress"
branch: "feat/visual-contact-703"
worktree: "mume3d"
assignment: {"session": "01a2952d-d635-7351-8f3d-abd92b8fcb66", "name": "Improving visuals", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/visual-contact-703", "started": "2026-12-20T20:51:42Z"}
---

# FEAT.703 — Weather exterior wall feet and blend adjoining soil and paving at actual house frontages
## Goal and scope

User, 2026-12-20

I'd say work together with House Kit and Improve landscape sessions. Align on what and how we do. 

And work on 1 and 3.

Use deepseek worker as much as you can

The numbered priorities are architectural materials and weathering, and continuous terrain blending and object grounding. First combined trial on the House Kit prototype. ADR 0439 keeps this local. FEAT.633 and FEAT.689 supply geometry, supports and openings. Use room.static_geometry (RoomSink.add), with RoomAttach.frontage and the wall finish as inputs. No new placement or land facts.

## Acceptance

- Weather exterior finishes near their base with irregular patches and a corresponding roughness response. No new stains on interior linings, glass or party walls.
- At an occupied frontage blend soil and paving into the foot. Preserve public threshold wear and a continuous margin beside it. Leave gaps between buildings clear. A missing exit by itself produces no dirt stripe. Hidden openings give no outward cue.
- Keep doors, walking surfaces, storeys, water, snow, fades and natural cover intact. Use existing samplers. Preserve the outside Fornost entrance.

## Validation

Compare daylight street, close threshold and cutaway against the same House Kit preview, then wet and oblique views. Run room_materials_smoke and an actual render. Check a partial frontage, clear side and secret opening.

## Decisions and evidence

House Kit approved 8ca39e838a as the local base and retains geometry. Land improvement owns natural cover, slopes, fields and route shaping. Board replies d4bed09e2217 and 4da1f6717daf. Wait for win1300-final before pictures.

## Handoff / resume

Local trial only, no landing before user inspection.

## Prototype views

Capture rooms: 117078 117091 117093 117079

## Local prototype 2026-12-20

House Kit agreed base 8ca39e838a. Local feat/visual-contact-703 @ 3ad32b5dc5. DeepSeek Flash investigated and implemented the shader pass. Codex shared frontage_wear across the raised sidewalk and land and checked split spans, public opening and material isolation. Headless checks in <storage>/visuals-poc/dec20/ passed (shader_compile_smoke 61 shaders parsed, 129 checks, room_materials_smoke 405). The queued checks finished before the freeze notice was seen. No pictures yet. Hold under board alert 7c6cc152a5c0. After clearance use views in that directory with the House Kit preview preview-mume3d-fornost-tharbad-barracks-cities-walls-east-all-ground, baseline then trial, one capture at a time. Compare wet and clear, gaps, unraised street, actual visible curb and cutaway. No landing under ADR 0439. FrameLand tops beyond local room floors remain separate from this pass.

## Bree comparison requested

User 2026-12-20: "Once the freeze is lifted, do the before and after pictures in Bree and show me. Check the performance impact too." House Kit message 53910302c63a updates the geometry base to 3f48610d8c. Identical trial on feat/visual-bree-703 @ bd9e06272a. Scratch visuals-poc/dec20/bree.sh and bree.gd prepared for serial captures with viewport timings. Check clearance first.

## Comparison preparation during hold

The 2026-12-21 board message ddbf0a8c9d8e selects preview-mume3d-fornost-tharbad-bronze-1220-cities. Matched geometry 3f48610d8c, trial bd9e06272a, no later alley or roof edits. Scratch visuals-poc/dec20/bree.sh, bree.gd and compare.py prepared, unrun. Order before1 after1 after2 before2. The store and stable are roofed rooms, so use street anchors 117075 east and 117081 north. Read six public openings from the preview ways. The street shader packs two spans per side via RoadLines.span_vectors. A third separate wall could be omitted, no such Bree case established. The newer House Kit pass adds sealed wall and projected alley wear. Keep that out of the isolated comparison. No runs during package hold.

## Rejected trial, user 2026-12-21

Mmm, whats the point of softening the wear? Green doorway - yes, very subtle. Windows - don't see a thing Green doorway in rain - very, very subtle and at the wrong spot? Ok, i dont get it. I literaly either dont see a thing or dont like what was done. What was the point? Where are the visual improvement? Where is variety? Detail? Fine small differences? Trial bd9e06272a rejected, keep separate. Comparison visuals-poc/dec20/Bree-pictures.html. Preserve purposeful wear to doorways, separate it from boundary dirt. The wall shader did not model active rain or sill and drain locations. The isolated performance repeat is deferred under release notice 6228b7a5a362, discard overlapping GPU timings. House Kit notified 99dd956b244e.

## Paused by user 2026-12-21

User: “But what are you even doing? The original plan involved some big changes” and “Ok, lets pause on this one for now. Wrap up, add a handover. We will work on this later.” Keep this trial rejected. No integration or automatic restart. The intended work is priorities 1 and 3 of the visual review under FEAT.624. On explicit resumption, re-scope a whole Bree street with House Kit (geometry, openings, foundations) and Land improvement (natural cover, slopes, route shaping). Use DeepSeek for implementation where possible. Aim for immediately visible variety at playing distance, with individual finishes, age and repairs, small window and sill details, plausible runoff, continuous soil and paving, meaningful tracks, worn paths to doors and grounded objects. Preserve traffic wear. Judge a whole scene before expanding. Clean local branches feat/visual-contact-703 at 3ad32b5dc5 and feat/visual-bree-703 at bd9e06272a on matched base 3f48610d8c. The latter is the pictured trial. House Kit was notified that it was rejected, check for inherited changes in their separate work. Nine paired views in <storage>/visuals-poc/dec20/Bree-pictures.html, original samples under initial/. The comparison used matched-world with edges.var exported from the same bronze preview JSON. No reliable performance conclusion due to overlapping GPU work. Repeat only for a future candidate with the shared capture lock and an exclusive slot. No active jobs or claims.
