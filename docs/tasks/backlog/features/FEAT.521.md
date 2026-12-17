---
id: "FEAT.521"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "159a7eb9311a 2026-12-10"
asked_user: "2026-12-16 159a7eb9311a 3e93f54591c494c8 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
branch: "feat/fx-521"
---

# FEAT.521 — The rest of the spell effects that already arrive (client only)
## Goal and scope

Finish everything that today's events can drive, on the FEAT.520 seam.

Kind and size: FEAT. Size: medium. May be two branches: (a) attack carriers, (b) quake and shells.

Scope:
  (a) harm (dark column), dispel evil (beam), colour spray, chill touch, smother, black breath, call
  lightning's ground ring and scorch, kill variants for all attack spells; (b) earthquake dust, floor wave and indoor
  ceiling debris on "Some debris falls on you from above." (a `blow` with no actor already arriving), sanctuary shell
  through **BodyMarks** (a new state, never a second writer of the overlay, `next_pass` with a vertex grow), then armour
  and shield; the icy-ring-style flashes wait for FEAT.522. Shell budget: player, target, then nearest.

The user's words: "Earthquake, debris indoors"-class asks in BRIEF.md; "Harm (though hard to animate), fireball
  should have a stronger effect that chill touch and magic missile. But they should be noticable in a fight"; "No
  awfully flashy and long lasting effects".

Fact and owner: none new; reads the row added by FEAT.520

## Acceptance

- every one of the 15 `CombatDirector.SPELLS` has a mapped cue or is listed as deliberately undrawn;
  the overlay has a single writer; effects scale with level; shells obey the budget; no thunder-delay (no sound).

## Validation

quick_gate on the branch. Acceptance is rules a correct result satisfies, never map state. Perf tour (Mobile) and the user's look as the ticket says; no bake unless the gate's stale-from stage says so. Size limits only warn.

## Decisions and evidence

Source: indemma-knowledge, readings/spell-effects-2026-12-05/ (visual-design.md, start with its "Decisions"; review.md, Fable's review, order in its section 4, the user's verbatim answers at its end; tickets-draft.md, where this was FEAT.521).
Rules for every ticket of this set: all effects written by us (own shaders, CPU particles), no packs; the muted style of the user applies throughout; the facts registry row for "what an event looks like" arrives with FEAT.520.
Dependencies: FEAT.520.

## Handoff / resume

Landed: on main since 7e99b5ab9e (2026-12-05, d1582fbef5 included); feat/fx-521 merged at dfdba419f4.
Updated: 2026-12-05 CET
Commit: feat/fx-521 (on feat/fx-520)
Implemented (both parts, (a) and (b), in one branch):
  - Looks: harm (impact first: a ring closes at the feet, then a violet column through the one struck, a burst, dark
    smoke), dispel evil (impact first: light gathers on the chest with a faint short light from the hands, then a
    warm-white burst and a ring, sparks peeling off), colour spray (three muted coloured rays, a flashing impact,
    coloured motes), chill touch (a small cold touch, frost motes), smother (dark wisps closing on the head, a
    contracting ring), black breath (dark wind from the mouth along the caster's facing), call lightning (a ground
    ring, sparks and scorch at the feet; the sky's flash stays MapLighting's), earthquake: the wave and dust on the
    floor round the caster (area/earthquake), debris and dust falling on the one struck by "Some debris falls on you
    from above." (spell/earthquake, no caster), dust where "You fall, and hit yourself!" throws the player (self/fell).
    "color spray" and "dark powers" are aliases (data/fx/effects.json); every one of CombatDirector.SPELLS has a look.
  - Kill variants for every attack look (FxShow.KILL_AFTER): a death line flushes the blows on the dead, and the
    answer lands the spell with it (FxPlayer.land(), FxPlayer.slain()): no second clock for impacts.
  - Shells: sanctuary, armour, shield drawn by BodyMarks as the overlay's next pass (body_shell.gdshader, a vertex
    grow), faded in four steps of shared materials; budget per renderer (FxPlayer.SHELLS), player, target, then
    nearest (FxPlayer.fit_shells() from CombatDirector's 0.2 s tick); none with effects off. The moment one takes
    hold: affect/sanctuary (a bloom), affect/armour (a ring climbing the body), affect/shield (a disc in front).
  - Facts row body.overlay (one writer of material_overlay), ADR 0268.
Validation: `./run.sh --headless --script tests/fx_player_smoke.gd` OK (spells mapped, kills, impact-first, quake
  and debris through the feed, shells: one overlay, budget, warm kinds).
Pictures: <storage>/fx521/pictures (mobile, fx_capture.gd).
Next action: the user's look at the pictures; perf tour (Mobile).
Blockers / unverified: the cold "less lively" tint of chill touch and the dark wash of harm/black breath on the
  body are not drawn (a body wash from the fx layer would race CombatGroup.friend_wash's pulse; needs a decision on
  who owns a spell's wash). The earthquake felt from nearby draws nothing (no indoor fact at hand). Shell warm-up
  kinds were added for the five skinned formats in the shipped list, not recorded by a tour. Seen only in fx_capture
  pictures, not in a fight in the game.
