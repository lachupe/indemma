---
id: "FIX.176"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.176"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.176 — shader_warmup_smoke red on main: a shipped kind cannot be made again; 16 kinds the shipped list lacks (at most 12)
## Goal and scope

`tests/shader_warmup_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache shader_warmup_smoke`), the same failure both times:

```
ERROR: FAIL: every shipped kind can be made again: its material and a mesh of its 16 vertex formats (not: ["code:4dfaa92d0618a276e8a1d9baf077d549 on 23#3"])
ERROR: FAIL: the start and the walks into Bree and Moria's gate meet at most 12 kinds the shipped list lacks (16, 5 of them in the walks)
test_support: FAIL, exit 1 (failed is set; 46 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/shader_warmup_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/shader_warmup_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- shader_warmup_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/shader_warmup_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh shader_warmup_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `919517d50` (Merge readings-p4-mist-ground: place mist thinned near the camera, ground cover (2026-10-10)); git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdict (2026-10-14, mume-da/reds-expect): stale shipped list, two causes.** (1) `code:4dfaa92d...` is the instance surround's wedge made in code from horizon.gdshader (`InstanceSurround.wedge_shader(TileShader, "world_point")`); 298f75d53 (Shaders: no vector indexed by a variable) changed horizon.gdshader, so the wedge's md5 is now `b77836d3c6f128e6ccb1d67d5e1eb68c` (checked headless: the old shader's wedge hashes to 4dfaa92d..., today's to b77836d3...). Real: the shipped kind named a shader nothing makes; the id is replaced. (2) The 16 kinds the walks met beyond the list: 919517d50's ground cover and place particles (new plain-material combinations) and the waterfall shader on format 57. The list was recorded again as the test header says (tools/long_frames_probe.gd --live --crowd=8 --warm-record --places=bree,fornost,havens,moria,rivendell,weathertop, fresh user://) and merged into the shipped list, not copied over it, so the hand-added kinds (da5f20ad4 cliff variants, 6344d5bf8 land variants, the tuft) stay: 59 -> 85 kinds.

## Handoff / resume

Updated: 2026-10-14 Europe/Berlin
Commit: 99f2d89c1 on mume-da/reds-expect (from origin/main 64dd9ba9b)
Implemented: data/render/warm_kinds.json: the wedge's id, 26 recorded kinds added
Validation: red before (both checks), ok after: 46 checks, 0 kinds lacking, every shipped kind made again, adra.xml; `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/shader_warmup_smoke.gd -- --map=/home/aza/mume/adra.xml`; tools/quick_gate.sh at handoff (the branch's report)
Next action: none; the integrator lands mume-da/reds-expect
Blockers / unverified: the map here is /home/aza/mume/adra.xml (md5 879e3bd8...), not the ThinkPad's
