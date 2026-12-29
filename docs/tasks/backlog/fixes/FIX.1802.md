---
id: "FIX.1802"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "ceiling_halls_smoke"}
topic_plan: "self"
fast_check: "ceiling_halls_smoke"
deep_check: "ceilings_smoke"
implementers: ["64b7a994-05e7-4325-9ca1-d27dbb25f694", "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
review: {"reviewer": "indemma-reviewer", "model": "opus", "day": "2026-12-26", "sha": "b80818b535", "verdict": "land", "check": ["ceilings_smoke", "ceiling_halls_smoke"], "remaining": "Picture of 34382 from the cave; the piece's tone there (acceptance 2), cause unproven.", "source": "<storage>/bugfix-1226/review-1802-b80818b535.md", "topic": {}, "recorded_by": "64b7a994-05e7-4325-9ca1-d27dbb25f694"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1802 — A smooth pale panel stands above the doorway at 54 seams between a cave and a masonry room, seen from the cave
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- At the 54 seams between a cave and a masonry room no smooth pale panel stands above the doorway, seen from the cave: the piece shows the shell's own rock.
- The piece has the tone of the rock around it (34382).
- One lost_face() serves this and FIX.1768; no second one is written.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: ceiling_halls_smoke.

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

## Decisions and evidence

2026-12-26, from FIX.1768 (storage/topics/bugfixing-1224b/1778-findings.md): 54 of the 64 seams roofed above 4.5 that FIX.1701 closes show the room's smooth wall stone towards the cave. Picture /home/aza/mume/storage/rented/results/fix-1778-walls-to-lower-floor-1226-1226-083740-3024923/seen/e34382_180.png. FIX.1768 gives the 11 seams of halls without a visible ceiling the shell's own rock (CaveLight.lost_face()); the same face would do here. At 34382 that piece is greyer than the rock around it, probably because the shell's vertex colour carries the room's tone and the piece's is white; curing that needs the tone in the shell's frame header (bake/cave_shell/step.py near line 134) and a cave shell bake.

## Note 2026-12-26

Laptop 26 Dec: not built. The cure needs seam_across and the per-surface seam face from fix/1778-walls-to-lower-floor-1226, which is not on main. Exact change: storage/bugfix-1226/1802-findings.md on the laptop. Ready to build once 1778 lands.

## Independent review 2026-12-26 · b80818b535 · indemma-reviewer

- reviewer: indemma-reviewer
- model: opus
- day: 2026-12-26
- sha: b80818b535
- verdict: land
- check: ceilings_smoke, ceiling_halls_smoke
- remaining: Picture of 34382 from the cave; the piece's tone there (acceptance 2), cause unproven.
- source: <storage>/bugfix-1226/review-1802-b80818b535.md
- recorded_by: 64b7a994-05e7-4325-9ca1-d27dbb25f694

## Note 2026-12-26

26 Dec, pushed, partial: fix/1802-seam-panel-1226 @ b80818b535 (on 0a2fc6f742), review LAND, 169 seams; lands with or after 1225k. Open: tone at 34382 (cause unproven) and a picture from the cave. Replaces the earlier 'not built' note.

## Note 2026-12-26

26 Dec, tone at 34382 measured: the grey was the room's smooth stone; on b80818b535 the panel is rock, mean RGB 78,51,27 against shell 72,46,24 right and 50,32,16 left (shell vertex tone 1.0 right, 0.78 left; panel white). No separate tone fault. Two smooth strips there are unchanged by the cure and not identified. Pictures: <storage>/bugfix-1226/1802-pics.

## Note 2026-12-26

26 Dec: the flat strip right of the door at 34382 is a cave-kit half wall of the side pieces, another owner: FIX.1911. The thin band above the door is the room ceiling's lip; cure on fix/1802-lip-over-seam-1226.

## Note 2026-12-26

Lip over the seam face and the corner slit it opened are cured on fix/1802-lip-over-seam-1226 @ 0af8f874b117da3cf7a43eabfbb6de8f610fcbb5 (on b80818b535), no bake. ceilings_smoke red then green; gate red only in three base-red checks; two fresh reviews: land as a part. Still open: the strip (FIX.1911), no picture of a corner. Details: <storage>/bugfix-1226/1802-findings.md.

## Note 2026-12-26

26 Dec: this ticket's finished part is merged in fix/bugfixing-laptop-1226d @ 14946d5e74810aee0706fcd5e777e9e8ba2e6358, handed to Bake maintenance for the next bake. The ticket stays open for the rest. Its first working branches were deleted after the merge.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
