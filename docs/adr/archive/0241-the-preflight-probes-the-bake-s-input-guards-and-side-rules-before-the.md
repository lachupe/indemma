# 0241 — The preflight probes the bake's input guards and side rules before the bake
Status: superseded by 0517
Date: 2026-12-04   Decided by: the user via the coordinator (Fable's exits3 review, recommendation 2, rule R4)
Tags: landing, bake, process   Tickets: FIX.875, FIX.876, FIX.877

## The user's words
> Yes, go with fable recommendations. Let fable review when done

## Context
The combined build exits3 (2026-12-03) failed three times; two of its reds needed no bake to show. Attempt 1 stopped 33 minutes in on
the side rule T10 (90 doubled sides); attempt 2 stopped 13 minutes in on found.json without `facts.masonry`. Fable's review
(storage `coordinator/FABLE-REVIEW-exits3.md`, R4): "Two probes join the preflight ... (a) every bake stage's input guards, run right
after the found refresh (seconds); (b) the side rules T0-T10 ... with the merged code on the kept release's world (3-4 min). A red here
is a red before the bake."

## Decision
- `tools/preflight.sh` (land_package step 5a, after the found refresh) runs `python3 tools/input_guards.py`: every bake stage's own
  input guard (`tools/input_guards.py` GUARDS), at once. Every module under `bake/` that raises a refusal class (a SystemExit subclass
  defined there) has a guard in that list (tests/test_input_guards.py); the list is a tool, no stage's code, so a new guard stales no bake.
- It runs `tools/preflight.py sides` beside the Python tier: `bake/side_pieces.stage()` (the bake's one side path) with the package's
  code on the shipped world, completed with the bake-only files (sides.json, ...) by the manifest's recorded sums: from the probe's own
  copy, `<storage>/preflight-sides/<key>/` (release.sh writes it after a verified release; the last two keys), else the release keep.
  Its line names the world it ran on (the release's key, or "data/world as the failed bake left it"). A rule failure or a crash is a
  red. Where it cannot run, the preflight's last line and steps.log say "SIDES PROBE NOT RUN (why)": the bake is unprobed.
- One way out, recorded: the coordinator's `tools/land_package.sh --sides-probe=warn:REASON` turns the side probe's red into a WARN
  with the reason in steps.log (new code on the old world's files can be red where the bake is not: a new plan or edge format, new
  rooms, a frame whose land the package brings). No automatic downgrade.
- Where only the Godot code the bake runs changed, `bake/stale.py --decide` runs the probe (`bake/release.sh --probe`) for `land.sh`
  and quick_gate.sh's NEEDS BAKE: fresh (remembered) or stale; unknown (3) without a kept release (no probe then: it would bake a
  whole trial) or while a package runs; FAILED (4) when a Godot step of the bake fails with the branch's code, which is red in the
  gate and stops the landing before its bake. It is not yet the one owner: `tools/gate_auto.py` still runs the probe itself (FIX.876).

## Why
Each red found in the bake costs about 50 minutes (bake and gates); both probes together cost about 90 s of wall time over the old
preflight, and on exits3 they would have stopped attempts 1 and 2 at minute 5.

## Consequences
A branch that changes the land itself (stage 1, the planes) can still fail only in the bake: the rest risk. The release verify's
other rules are not probed: they read check-only files (rock.bin, corridors.bin) that neither the store nor the keep holds as the
release's verify read them. Follow-ups: plain sys.exit guards join the input-guard contract (FIX.875); gate_auto.py asks --decide
(FIX.876); the probe from gates measured and its memory noted (FIX.877).

## Sources
storage `coordinator/FABLE-REVIEW-exits3.md`; `tools/preflight.sh`, `tools/preflight.py`, `tools/input_guards.py`, `bake/stale.py`.
