---
id: "FEAT.520"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "159a7eb9311a 2026-12-10"
asked_user: "2026-12-16 159a7eb9311a e8466f65cb472b11 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/fx-520"
---

# FEAT.520 — The fx seam and the first spell looks (client only)
## Goal and scope

Every spell moment gets a visual effect through one player, called by CombatDirector, starting with the
  cast frame and the attack and heal spells that already arrive as events.

Kind and size: FEAT. Size: medium. One worker, one branch. First visible change: gets the user's look, then a perf tour
  (Mobile) before more effects are written.

Scope:
  - `fx.play(cue, {caster, target, at, lands_at, weight, kill, level})`, a **player that listens to nothing**, called by
    CombatDirector and its helpers from `strike()` (spell blows), `release()` (finish), `on_cast()` (gather, fizzle,
    backfire), `on_affect()` (heal). Table `data/fx/effects.json` keyed by cue (`spell/fireball`, `cast/gather`,
    `cast/release`, `cast/fizzle`, `cast/backfire`, `affect/heal`), each effect with a `level` that gives a `scale`.
  - Pool for every layer node, a live-effect budget (start 6 Mobile/iGPU, 12 Forward+, 3 Compatibility), the setting
    full / reduced / off beside the flashes setting; scaling for low quality in the layer (particles x 0.3, no trail, no
    decal); warm-up recorded by the headless run (the recording tour plays every effect once; a test checks every
    effect's material kind is in `data/render/warm_kinds.json`).
  - About three shared materials (soft additive sprite, ring, beam strip); colour by vertex colour or modulate; no
    per-instance uniforms; no real lights; no trails.
  - Cast frame: gather glow **in the hands**, neutral colour for everybody, ending with the ring on its timeout;
    finish burst hung on `release()` (plays once for hit line + prompt); fizzle (flicker, grey puffs); backfire (dark
    pop at the caster's hands, flinch). `spark()` moves into the fx layer.
  - Carriers: orb (fireball, magic missile), bolt (lightning bolt), touch (burning hands, shocking grasp), per
    visual-design 3.2; one heal column on `affect heal` (one strength, also for the room's "X glows briefly as healing
    energy flows into him.").
  - Contract test: particles or effect quads made outside the fx layer fail.
  - Fix the stale comment in `combat_director.gd` ("MMapper does not report MUME's spinner yet") when touching it.

The user's words: "casting fail should have some fail effect in addition to animation"; "casting finish should
  have an extra animation itself"; "the attack spells - spell connecting caster and target. lightning bolt, fireball,
  harm, dispel evil, burning hands, shocking grasp, magic missile ... All need special animations and effects!";
  "I guess we in general follow the muted, serious style. No awfully flashy and long lasting effects, i guess. Also,
  spells have levels, so higher level spells should have more grand effects. Harm (though hard to animate), fireball
  should have a stronger effect that chill touch and magic missile. But they should be noticable in a fight"; "Casting
  glow - i like it, i guess."; "cast would glow at this hand concentrating, the glow would be up there in the hand."

Fact and owner: new: the facts.json row for "what an event looks like" (ADR 0212, with its `drawn_check`), arrives with this ticket

## Acceptance

- (rules):
  - No second listener of the combat feed exists; the fx layer never resolves names or queues blows.
  - A spell blow's carrier arrives at the impact time CombatDirector already uses; the hit reaction is never delayed.
  - The finish burst plays exactly once per cast, whatever order the hit line and the prompt arrive in.
  - The gather glow is gone when the ring ends, including the timeout case of somebody else's silent break.
  - A higher-level spell's effect is measurably larger/brighter than a lower-level one's, through one parameter.
  - With the setting at off nothing is drawn; reduced is smaller; every effect stays inside the live budget.
  - No effect uses a material kind missing from the warm-up record; the perf tour on Mobile shows no new long frames.
  - The effect never hides the figures for longer than a fraction of a second.

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.520).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: none (MMapper unchanged). Blocks FEAT.521, FEAT.523.

The user's decisions on the first pictures (2026-12-05, through the coordinator):
  - The per-show materials: "Allow, with reason": fx_show.gd has one `material_new` allowance in
    tests/architecture_allowlist.json (one ShaderMaterial per pooled piece, uniforms set each frame, capped by the pool).
  - "Strengthen the weak ones", in the muted style: the gather a clear glow in the hand; the fizzle a visible grey
    puff; burning hands a flame cone with fire on the target; magic missile a few bright darts; shocking grasp a
    crackle at the touch, not a beam; dots stop when their effect stops. Lightning bolt, heal and the release ring stay.
  - Fireball ("Fireball looks not that nice. just a circle or so"): a burning orb with a short flame trail, and on
    impact fire enveloping the one struck (MUME: "completely envelops X in flames") and a short scorch, no flat ring;
    grander than magic missile.

Round 3, the user's choice "Round 3, muted fire" on the round-2 sheet (2026-12-05, through the coordinator):
  - Fire gets its own muted flame. The user allowed a material_new allowance for it; none was needed: the muted
    flame is one shared material of the fires' shader with muted colours (MaterialLibrary.shaded_with(), constant
    uniforms), so the allowlist is unchanged.
  - The fireball flies level from the hands to the chest, a ball with a trailing tail and embers, no upright flame.
  - Burning hands: a wide cone from the hands onto the front of the one struck, and the fire on its front.
  - The fizzle: a soft puff that disperses. A bigger magic missile impact.
  - The caster turns to its foe when it starts casting, through the one owner of facing in a fight
    (CombatBlows.face_off(), the foe from CombatDirector.foe_view()).

Round 4, the user on round 3 (2026-12-05, through the coordinator): "What is missing is impact animation. Some spells
like harm dispel evil are concentrated around the impact more then effects, i think".
  - Every attack spell has an impact on the one struck at the moment its blow lands: the carrier's lands_at is the
    answer's time CombatBlows works out (the one owner of when the struck figure reacts), and the flare is sized by
    the spell's level through the show's size. Fireball: a hot burst and the fire engulfing; lightning bolt: a flash,
    a ring and a crackle over the front of the body; magic missile: a violet flare as each dart lands; burning hands:
    flames licking over the front; shocking grasp: a two-beat sparking jolt.
  - Harm and dispel evil stay FEAT.521 (impact first).
  - The cast clips' side-on stance: measured, it is the clips' own torso yaw (see the hand-over), not facing.

## Handoff / resume

Landed: on main since 7e99b5ab9e (2026-12-05, round 4 1f955f24c8 included); feat/fx-521 merged at dfdba419f4.
Updated: 2026-12-05 CET
Commit: feat/fx-520 (laptop bring-up after the arch worker's WIP 3a89cabe3)
Implemented: FxPlayer (child `fx` of CombatDirector), pooled FxShow, shaders fx_glow / fx_ring / fx_beam,
  data/fx/effects.json, the wiring in on_cast / release / strike / on_affect / clang, Settings > Comfort > Spell effects,
  facts row fx.event_look, ADR 0264; fx kinds merged into data/render/warm_kinds.json from a narrow record run (Bree).
Validation:
  - `./run.sh --headless --script tests/fx_player_smoke.gd`: cues name a known look, a school and a level; a carrier
    arrives at the answer's impact time; one finish burst per cast in either order; the gather goes with the ring
    (timeout included); fizzle and backfire; level alone scales; off / reduced; the budget keeps the player's own;
    every look is under two seconds; every kind a show draws is in the shipped warm-up list.
  - Recording the fx kinds: `XDG_DATA_HOME=<scratch>/warm-record ./run.sh --headless --script tools/long_frames_probe.gd
    -- --map=$(tools/store_paths.py map) --live --warm-record --places=bree --approach=3 --inside=3`; `--warm-record`
    (and `--fx` alone) plays every effect once on the player's figure (FxPlayer.play_every()). Merge only the new
    kinds into data/render/warm_kinds.json.
  - Pictures: `tools/godot_slot.sh tools/headless_gpu_run.sh --gpu=auto --out=DIR --method=mobile --timeout=600 --
    --script res://tools/fx_capture.gd -- --out=DIR [--only=fireball,heal] [--mode=full|reduced]`: two figures on a
    plain floor, each effect frozen at a telling moment on the fx clock, DIR/fx-<shot>.png.
Next action: the user's look at the round-4 pictures (<storage>/fx520/pictures-r4 on the test machine: mobile,
  gl_compatibility, forward_plus), then the perf tour on Mobile (follow-up, not this branch).
Blockers / unverified: the cast clips (spell_simple_enter/shoot) twist the torso away from the aim while the root
  faces it: on the townsfolk body, hips about 27 and upper chest about 44 degrees from their idle yaw, the left hand
  reaching forward; a clip matter for its own ticket. test_quick_gate and test_bake_stale time out at 300 s on the
  laptop. The effects are seen only in close pictures on a plain floor (fx_capture), not in a fight in
  the game; no perf tour; the record run met the fx kinds in Bree only. Round 2 (the user's decisions above) is in the branch; its pictures are
  in <storage>/fx520/pictures-r2 on the test machine.
