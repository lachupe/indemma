---
id: "FIX.637"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "cada5a351b6f 2026-12-23"
landed_work: "cada5a351b6f"
review: {"reviewer": "independent reviewer agent (opus)", "model": "opus", "day": "2026-12-23", "sha": "cada5a351b6f", "verdict": "land", "check": ["twilight_light_smoke"], "remaining": "pictures at 2434 and 3373 at hours 5.2 and 19.2; the lit horizon on the sun's side at 5.2 (it lifts evenly), unless the user's 'Add blue hour' replaces that line", "source": "reviewer agent's report of 2026-12-23, first HOLD at bb212dadbf mended; summary in the ticket's notes", "topic": {}, "recorded_by": "fd712138-7c73-4c6f-90d3-3db67da0901c", "landed": "cada5a351b6f 2026-12-23"}
implementers: ["FIX.637, 638: twilight, stray lines in the sky", "Fix 637 twilight", "fd712138-7c73-4c6f-90d3-3db67da0901c"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.637 — No twilight: dawn (hour 5.2) and dusk (19.2) look like full night
## Goal and scope

Seen in the showcase captures (2026-11-24, world_capture `--hour=5.2` and `--hour=19.2`, rooms 2434 Bridge over the Water, 3373 Fornost, 7646 Grey Mountains): at dawn and dusk the land is as dark as at midnight. There is no twilight step between night and day: no lit horizon, no low warm light, no blue hour. Owned paths: the sky and sun light code under src/runtime (day/night cycle), not the bake.

## Acceptance

- At hour 5.2 and 19.2 the land is clearly lighter than at 0.0 and darker than at 12.0, with a lit horizon on the sun's side.
- Night (0.0) and noon (12.0) look as before.

## Validation

Captures at 0.0, 5.2, 6.5, 12.0, 19.2 at 2434 and 3373 (tools/verify_capture.sh with VERIFY_FLAGS=--hour=H), compared side by side. Quick gate.

Named checks: a new test: test_twilight_light.py (to be written by the fix: the light at hours 5.2 and 19.2 lies between midnight and noon).

## Decisions and evidence

Found by the coordinator while taking the showcase pictures; not yet traced to code.

## Handoff / resume

Updated: 2026-11-24 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: reproduce with the captures above
Blockers / unverified: none

## Capture

Capture rooms: 2434, 3373
Capture set-up: #hour 5.2
Capture set-up: #hour 19.2
Look from the south at the land at dawn and at dusk.
## State 2026-12-17 (old-bugs batch 10): needs a picture of today's main and one question

Read on main c52e8a20d8 (sky code unchanged since 2026-12-01). The client's twilight is MUME's own dawn and dusk hours:
WorldClock.daylight() rises 0 to 1 over the dawn hour (dawn_hour to +1) and falls over the dusk hour (dusk_hour to +1);
warmth() peaks at their middles and fades within 1.25 hours; SkyModel.outdoor() lerps night to day light, sky and horizon by them
and warms the horizon (WARM_HORIZON). With no MMapper clock the hours are DAWN_DEFAULT 6 and DUSK_DEFAULT 18, so the captures'
hour 5.2 lies before MUME's dawn (daylight 0, warmth 0) and 19.2 after MUME's "dark" (daylight 0, warmth about 0.4: a warm horizon,
night land). The showcase's own "sunrise at 6" pictures (keep/showcase/images/moods/01-03) are clearly lighter and warmer than its
night picture (04), so a step exists at MUME's dawn; 5.2 and 19.2 were not that step.

Wanted: today's main at 2434 and 3373 at hours 0.0, 6.5, 12.0 and 18.5 (the middle of the default dawn and dusk hours), same play
view, plus one low view toward the east at 6.5 and the west at 18.5 with the horizon in frame: is the land between night and noon and
the sun's horizon lit?

Question for the user (only if they want light before MUME's sunrise): should the sky lighten in MUME's last night hour before "rise"
and its first after "dark" (a blue hour outside MUME's dawn and dusk)? Recommended: no, keep the light on MUME's own sun events
(the hour MUME calls night stays night); then this ticket closes on the pictures above.

## Note 2026-12-23

Traced on origin/main 4b883223d7: WorldClock.daylight() is 0 outside dawn_hour..dawn_hour+1 and dusk_hour..dusk_hour+1, and warmth() reaches 1.25 h from their middles. With the default hours (6 and 18) hour 5.2 has daylight 0 and warmth 0, so SkyModel.outdoor() gives exactly midnight's light; 19.2 has daylight 0 and a little warmth. Not a drawing bug: no light is defined outside MUME's own dawn and dusk hours. No ADR or recorded decision on a blue hour was found.

## Note 2026-12-23

Proposal, not decided and not built: a blue hour on each side of MUME's day. Over the 1.5 h before dawn_hour and after dusk_hour+1 a twilight share rises to at most 0.25 of the day's light and runs on into the dawn and dusk hours without a dip. It only adds light, so nothing gets darker; midnight and noon stay as they are. Worked out with hours 6 and 18: light share at 5.2 0 -> 0.11, at 19.2 0 -> 0.24; ambient energy 0.380 -> 0.407 and 0.437 (noon 0.620). phase(), ticks_to_night() and Event.Sun stay MUME's. Against it: the note of 2026-12-17 recommends keeping light on MUME's own sun events, since the sky would then be lighter in hours MUME calls night. Files are free (Shader, 2026-12-23: only WARM_FIRST in map_lighting.gd and shader_warmup.gd are theirs).

## Note 2026-12-23

The user decided on 2026-12-23, his exact words: "Add blue hour". The question he answered: should the sky lighten a little during the 1.5 hours before MUME's dawn and after its dusk, faintly, although MUME still calls it night. Passed on by the lead session Laptop Stabilization. This overrules the recommendation of 2026-12-17. Building it on fix/637-twilight-1223: at most 0.25 of the day's light, only adding light, midnight and noon unchanged, phase(), ticks_to_night() and Event.Sun unchanged.

## Note 2026-12-23

Independent review (opus, 2026-12-23): HOLD at bb212dadbf (the blue hour dimmed window and lamp glow by up to 10% under a full moon), mended, then LAND at cada5a351b. Still open against the acceptance: (1) no pictures yet at 5.2 and 19.2, asked of the coordinator for after the landing; (2) the lit horizon on the sun's side is not met at 5.2: warmth is 0 there, so the horizon lifts evenly all round; whether the user's "Add blue hour" replaces that line is not decided; (3) in the month with dusk at 22 the blue hour ends at 00:30, so midnight is slightly lighter there (ADR 0538). Not covered by a test: the glow's refresh during play (_skies()), only through snap().

## Independent review 2026-12-23 · cada5a351b6f · independent reviewer agent (opus)

- reviewer: independent reviewer agent (opus)
- model: opus
- day: 2026-12-23
- sha: cada5a351b6f
- verdict: land
- check: twilight_light_smoke
- remaining: pictures at 2434 and 3373 at hours 5.2 and 19.2; the lit horizon on the sun's side at 5.2 (it lifts evenly), unless the user's 'Add blue hour' replaces that line
- source: reviewer agent's report of 2026-12-23, first HOLD at bb212dadbf mended; summary in the ticket's notes
- recorded_by: fd712138-7c73-4c6f-90d3-3db67da0901c

## Note 2026-12-23

The lead, 2026-12-23: the user was not asked about the sun's side, so "Add blue hour" does not answer the acceptance line on a lit horizon there. The even lightening lands as it is and that line stays open; the user judges it from the pictures after the landing. Pictures to ask for: 2434 and 3373 at hours 0.0, 5.2, 6.5, 12.0 and 19.2, plus a low view to the east at 5.2 and one to the west at 19.2 with the horizon in frame.

## Note 2026-12-23

Handed over in the bundle land/small-fixes-1223 @ cbf4099e53, gate 18 of 18 green (2026-12-23)

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
