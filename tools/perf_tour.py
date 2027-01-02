#!/usr/bin/env python3
"""PERF.1, the load test tour's results table (docs/perf/tour-results.md).

    tools/perf_tour.py extract RUN/godot.log RUN/tour.txt
    tools/perf_tour.py check RUN/tour.txt [--tour=tools/perf_tour.json] [--legs=a,b]
    tools/perf_tour.py add RUN/tour.txt --commit=SHA --machine=HOST --mode=gpu --preset=laptop --caches=warm --table=PATH [--tour=...] [--legs=a,b]
    tools/perf_tour.py proof RUN/tour.txt --mode=gpu --method=forward_plus [--tour=tools/perf_tour.json]
    tools/perf_tour.py compare BEFORE_LABEL AFTER_LABEL [--machine=HOST] [--noise=PCT] [--table=PATH]

extract: the lines of KINDS from a run's godot.log into RUN/tour.txt, the one list of what the table reads.
check: verify completion, the legs the tour file and --legs ask for, their rooms, steps and sample windows, without publishing.
add: one row per leg of the run's TOUR lines and its total, appended under the table's header (made where missing).
proof: the result of tools/perf_tour.sh --every-place (PERF.18): exit 1 on any pipeline of any source compiled in
play after the warm-up, any kind drawn but not held, an unmeasured run, a start that never ended, a number of finished proof legs other
than the tour's (the missing ones named), a leg that failed (no room, never arrived, not built in time), a state the
console refused or that did not take, or a script error in the log; the list of each compile (place, kind, cause), the
legs, the catalogue of those compiles by source and kind, the held kinds no leg showed to the camera, and the
classes of drawing this tour cannot prove.
compare: the deciding numbers of two labels' total rows on one machine (the latest row of each), with the legs whose
sign agrees. The rule (decided by Fable, 2026-11-21): a move counts when a deciding number changes by more than
max(2 x noise, 5 %) and all legs but one agree in sign; between 1x and 2x noise run both sides again; under 1x it
does not matter. --noise: the run-to-run range in percent from the baseline's same-commit runs (default 5).
"""
from __future__ import annotations

import argparse
import datetime
import json
import math
import re
import sys
from pathlib import Path

COLUMNS = ["date", "commit", "label", "machine", "mode", "preset", "caches", "leg", "walk_fps", "stay_fps", "stay_median",
           "median", "p90", "worst", "over50", "over250", "step_median", "step_worst", "late_steps", "arrive_s",
           "settle_s", "gpu_ms", "draws", "prims", "kit_ms", "pipelines", "rss_mb", "swap_mb", "majflt",
           "main_cpu_s", "worker_cpu_s", "io_wait_s", "stamp", "owners",
           "held_median", "held_p99", "held_worst", "held_over15", "held_over33", "held_over100",
           "method", "scale_median", "scale_changes", "stay_changes", "display",
           "send_n", "send_median", "send_p95", "send_worst", "send_late", "show_n", "show_median", "show_p95",
           "show_worst", "heartbeat_gap_worst", "requested", "start", "server", "walk_s", "walk_frames", "settle_frames",
           "stay_s", "stay_frames", "stay_filling", "walking_fps", "end"]
# The renderer of the rows from before the method column: perf_tour.sh's default then.
OLD_METHOD = "mobile"
# The deciding numbers and which way is better: (column, lower is better).
DECIDING = [("stay_median", True), ("gpu_ms", True), ("walk_fps", False), ("walking_fps", False), ("step_median", True), ("late_steps", True),
            ("over50", True), ("arrive_s", True), ("rss_mb", True), ("swap_mb", True), ("held_p99", True),
            ("held_over100", True), ("held_over33", True)]
HEADER = """# The load test tour's results (PERF.1)

One row per leg and run, and its `total`; every PERF ticket adds its before and after runs (`tools/perf_tour.sh`), and
`tools/perf_tour.py compare BEFORE AFTER` reads them. A leg is arrive (relocated there until the window is quiet; a
run's first leg is its spawn), walk (a step every `step_s` by the clock, whatever the frames), settle (until quiet
again) and stay (still). Frame times in ms; `stamp` is the hottest CPU zone at the start and end in degrees, and AC power.

Columns:
- `walking_fps`: walking frames over walking time. `walk_fps` (older rows) also counted the settling frames over the
  same time: the two are never compared.
- `stay_fps`, `stay_median`: the still picture. `median`, `p90`, `worst`: walk, settle and stay together.
- `step_median`, `step_worst`: from a step until the window is quiet for 3 frames, or the next step; `late_steps`: the
  next step came first.
- `over50`, `over250`: frames over that many ms; `owners`: the frames over 50 ms summed by their top owner.
- `held_*`: how long each frame held the main thread in the walk and the stay. `send_*`: button to wire; `show_*`: MUME's bytes to screen.
- `gpu_ms`, `draws`, `prims`: 0 in a headless run. `kit_ms`, `pipelines`, `rss_mb`, `swap_mb`, `majflt`,
  `main_cpu_s`, `worker_cpu_s`, `io_wait_s`: the run's costs. A throttled run (see `stamp`) is thrown away.
- `requested`, `start`, `end`: the room asked for, the room the leg began in and the room its walk ended in.
  `stay_filling`: stay frames that were still building.

"""
TABLE = "docs/perf/tour-results.md"
KINDS = ("GRAPHICS_BYTES", "TOUR_PLAN", "TOUR_STEP", "TOUR_FAIL", "TOUR_NOTE", "ENV", "START", "PRESET", "STAMP", "TOUR", "TOUR_LAND", "TOUR_WARM", "MODELS_LATE", "RISES_START", "SURFACE_RISE", "DRAW_RISE",
         "PROOF_LEG", "PROOF_UNREACHED", "TOUR_STATE", "PROOF_FAIL", "OTHER_RISE", "SCRIPT")
PLAY_COMPILE = "SHADER phase=play_compile "
SOURCES = ("canvas", "mesh", "surface", "draw", "specialization")


def parse_line(line: str) -> dict[str, str]:
    return dict(re.findall(r"(\w+)=(\S+)", line))


def stamp_words(lines: list[str]) -> str:
    temps, ac = [], "-"
    for line in lines:
        if line.startswith("STAMP "):
            fields = parse_line(line)
            temps.append(fields.get("temp_c", "?"))
            ac = fields.get("ac", ac)
    return "%s ac=%s" % (">".join(temps), ac)


RD_METHODS = ("forward_plus", "mobile")
UNMEASURED = "unmeasured: the compile counter never ran"


def warm_red(found: list[dict[str, str]], release: bool, counted: bool) -> tuple[list[str], list[str]]:
    red: list[str] = []
    said: list[str] = []
    if not any(int(fields.get("running", "0")) for fields in found):
        (red if counted else said).append(UNMEASURED)
    for fields in found:
        draw, surface_long, unheld = (int(fields.get(word, "0")) for word in ("draw", "surface_long", "unheld"))
        if draw:
            red.append("DRAW pipelines compiled in play: %d, the longest frame %s ms" % (draw, fields.get("draw_ms", "?")))
        if release and surface_long:
            red.append("SURFACE pipelines compiled after the warm-up in long frames: %d, the longest frame %s ms"
                       % (surface_long, fields.get("surface_ms", "?")))
        if release and unheld:
            red.append("kinds drawn but not held: %d" % unheld)
    return red, said


COMPILE = re.compile(r"^(SURFACE_RISE|DRAW_RISE) \S+ place=(\S+) (?:cause=(\S+) )?.*? pipelines=(\d+) (?:long=\d+ )?new=\d+ (?:late_kinds=\d+ added_kinds=\d+ )?(.*)$")
KIND_LIST_MOST = 160


def kind_words(text: str) -> str:
    words = []
    for item in text.split("; "):
        material, _, by = item.partition(" by ")
        shader = material.split("#")[0].split("|")[0].rsplit("/", 1)[-1]
        words.append("%s by %s" % (shader, by) if by else shader)
    return "; ".join(words)[:KIND_LIST_MOST]


def compiles_of(lines: list[str]) -> list[dict[str, str]]:
    found = []
    for line in lines:
        match = COMPILE.match(line)
        if match:
            kind, place, cause, count, text = match.groups()
            found.append({"place": place, "pipelines": count, "cause": cause or "draw",
                          "kind": kind_words(text), "type": kind.split("_")[0]})
    return found


BETWEEN = "between_start_and_first_leg"
CANNOT_PROVE = (
    "spells and fight effects (fx_beam, fx_glow, fx_ring, cast_ring, body_shell)",
    "the mouse's hover rim (hover_rim)",
    "the 3D previews of the character, roster and equipment doll windows",
    "stand_in",
    "UI and canvas drawing",
    "the player's figure and equipment",
    "secret ways",
    "moons and stars",
)
TOUR_JSON = Path(__file__).with_name("perf_tour.json")


def place_name(place: str) -> str:
    return place.replace(BETWEEN, "between start and first leg")


def catalogue_of(lines: list[str]) -> list[str]:
    found: dict[tuple[str, str], list] = {}
    for line in lines:
        if not line.startswith(PLAY_COMPILE):
            continue
        head, _, kinds = line.partition(" kinds=")
        fields = parse_line(head)
        sources = " ".join("%s=%s" % (word, fields[word]) for word in SOURCES if int(fields.get(word, "0")))
        names = ";".join(re.sub(r"res://\S*?/", "", kind) for kind in kinds.split(";"))
        if names == "none":
            names = "none arrived" if fields.get("arrived") == "0" else "none of the arrived pieces has a kind"
        rooms = found.setdefault((" ".join(word.split("=")[0] for word in sources.split()), names[:KIND_LIST_MOST * 3]), [{}, []])
        for word in sources.split():
            source, _, count = word.partition("=")
            rooms[0][source] = rooms[0].get(source, 0) + int(count)
        if fields.get("room", "-") not in rooms[1]:
            rooms[1].append(fields.get("room", "-"))
    said = []
    for (_, names), (sums, rooms) in sorted(found.items()):
        counts = " ".join("%s=%d" % item for item in sums.items())
        said.append("%s places=%s%s kinds=%s" % (counts, ",".join(rooms[:6]), " +%d" % (len(rooms) - 6) if len(rooms) > 6 else "", names))
    return said


def asked_tour(path: Path, legs: str = "", every_place: bool = False) -> dict:
    tour = json.loads(path.read_text())
    only = [name for name in legs.split(",") if name]
    unknown = sorted(set(only) - {leg["name"] for leg in tour["legs"]})
    if unknown:
        raise ValueError("unknown legs asked for: %s" % ", ".join(unknown))
    if every_place:
        tour["legs"] = [leg for leg in tour["legs"] if leg.get("proof")]
    else:
        tour["legs"] = [leg for leg in tour["legs"] if (leg["name"] in only if only else not leg.get("extra"))]
    return tour


def proof_legs(path: Path) -> list[str]:
    tour = json.loads(path.read_text())
    return [str(leg["name"]) for leg in tour["legs"] if leg.get("proof")]


def proof(args: argparse.Namespace) -> int:
    lines = Path(args.run).read_text().splitlines()
    warm = [parse_line(line) for line in lines if line.startswith("TOUR_WARM ")]
    legs = [line for line in lines if line.startswith("PROOF_LEG ")]
    red: list[str] = []
    try:
        asked = proof_legs(Path(args.tour))
    except (OSError, ValueError, KeyError) as problem:
        asked = []
        red.append("the tour's proof legs cannot be read (%s): the count of finished legs is unchecked" % problem)
    finished = [parse_line(line).get("leg", "?") for line in legs]
    if asked and sorted(finished) != sorted(asked):
        red.append("%d of %d proof legs finished; missing: %s" % (len(finished), len(asked),
                   ", ".join(name for name in asked if name not in finished) or "none (duplicates in the log)"))
    for line in legs:
        fields = parse_line(line)
        if int(fields.get("steps", "0")) > 0 and int(fields.get("rooms", "2")) < 2:
            red.append("leg %s never left its start room (rooms=%s of %s steps)" % (fields.get("leg", "?"), fields.get("rooms"), fields.get("steps")))
    if any(name not in asked for name in finished):
        red.append("proof legs the tour does not ask for: %s" % ", ".join(name for name in finished if name not in asked))
    for line in lines:
        if line.startswith("PROOF_FAIL "):
            red.append("leg failed: %s" % line.split(" ", 2)[2])
        elif line.startswith("TOUR_STATE ") and (" refused " in line or " did_not_take " in line):
            red.append("state not applied: %s" % line.split(" ", 2)[2])
        elif line.startswith("TOUR ") and (": no room " in line or ": no way " in line):
            red.append("leg not walked: %s" % line.split(" ", 2)[2])
        elif line.startswith("SCRIPT ERROR"):
            red.append("script error in the run: %s" % line)
    if args.mode != "gpu":
        red.append("unmeasured: --mode=gpu, a headless run draws nothing")
    if not warm or not any(int(fields.get("running", "0")) for fields in warm):
        red.append(UNMEASURED)
    if not legs:
        red.append("no proof leg ran")
    if any(parse_line(line).get("ended") == "0" for line in lines if line.startswith("RISES_START ")):
        red.append("the start never ended")
    for fields in warm:
        for word, name in (*((source, "%s pipelines compiled in play" % source.upper()) for source in SOURCES),
                           ("unheld", "kinds drawn but not held")):
            if int(fields.get(word, "0")):
                red.append("%s: %s" % (name, fields[word]))
        if int(fields.get("rise_before", "0")):
            red.append("SURFACE pipelines compiled before the first leg, after the start: %s" % fields["rise_before"])
    catalogue = catalogue_of(lines)
    if catalogue:
        red.append("pipelines compiled after the warm-up: %d kinds of rise, listed as catalogue lines" % len(catalogue))
    held = reached = 0
    for fields in warm:
        held, reached = int(fields.get("proof_held", "0")), int(fields.get("proof_reached", "0"))
    if warm and held == 0:
        red.append("no held kind was counted: nothing is proved")
    if not any(line.startswith("TOUR ") and "leg=total" in line for line in lines):
        red.append("the run ended before its total line (cut at the limit or aborted)")
    late_models = 0
    try:
        late_models = completion(lines)
        tours = timing_rows(lines)
        check_measurements(lines, tours, asked_tour(Path(args.tour), every_place=True))
        if [row["leg"] for row in tours[:-1]] != finished:
            red.append("proof steps disagree with timed legs")
    except (OSError, ValueError, KeyError, TypeError, AttributeError, OverflowError) as problem:
        red.append("invalid proof measurements: %s" % problem)
    listed = compiles_of(lines)
    for each in listed:
        if BETWEEN in each["place"]:
            red.append("%s compiled between the start and the first leg: kind=%s" % (each["type"], each["kind"]))
    print("every-place proof (%s, %s): %d legs" % (args.mode, args.method, len(legs)))
    for each in listed:
        print("  compile %s place=%s kind=%s cause=%s pipelines=%s" % (each["type"], place_name(each["place"]), each["kind"], each["cause"], each["pipelines"]))
    for each in catalogue:
        print("  catalogue %s" % each)
    for line in legs:
        fields = parse_line(line)
        print("  leg %-22s start=%-7s new=%-4s kinds=%s" % (fields.get("leg", "?"), fields.get("start", "?"), fields.get("reached_new", "?"), fields.get("kinds", "")))
    left: dict[str, int] = {}
    for line in lines:
        if line.startswith("PROOF_UNREACHED "):
            shader = parse_line(line).get("shader", "?")
            left[shader] = left.get(shader, 0) + 1
    others: dict[str, list[int]] = {}
    for line in lines:
        if line.startswith("OTHER_RISE "):
            fields = parse_line(line)
            sums = others.setdefault(fields.get("place", "?"), [0, 0, 0])
            for index, word in enumerate(("mesh", "canvas", "specialization")):
                sums[index] += int(fields.get(word, "0"))
    print("held kinds seen visible, with something to draw, in the camera's view at some place: %d of %d; not seen: %d" % (reached, held, held - reached))
    print("  this is the most the tour shows: the GPU's own draw of a piece is not observed")
    for shader, count in sorted(left.items(), key=lambda item: (-item[1], item[0])):
        print("  not seen %s: %d" % (shader, count))
    totals = {}
    for fields in warm:
        for word in ("rise_mesh", "rise_canvas", "rise_specialization"):
            totals[word] = int(fields.get(word, "0"))
    print("pipeline rises since the first leg: %s" % (" ".join("%s=%d" % item for item in totals.items()) or "none counted"))
    for place, sums in sorted(others.items()):
        print("  rise place=%s mesh=%d canvas=%d specialization=%d" % (place_name(place), *sums))
    print("not proven by this tour (no leg draws them):")
    for each in CANNOT_PROVE:
        print("  - %s" % each)
    if late_models:
        print("model files read after Play opened: %d (not red here: the tour jumps beyond the Loading step's list; the table run stays red on it)" % late_models)
    for line in red:
        print("perf_tour.py: %s" % line, file=sys.stderr)
    notes = [line.split(" ", 2)[2] for line in lines if line.startswith("TOUR_NOTE ")]
    for note in notes:
        print("  note: %s" % note)
    if red:
        print("every-place proof: RED")
    else:
        unseen = ", ".join(sorted(left)) or "none"
        print("every-place proof: green for %d of %d held kinds (not seen: %s)" % (reached, held, unseen))
    return 1 if red else 0


def extract(args: argparse.Namespace) -> int:
    kept = [line for line in Path(args.log).read_text(errors="replace").splitlines() if line.split(" ", 1)[0] in KINDS or line.startswith(PLAY_COMPILE)]
    Path(args.out).write_text("".join(line + "\n" for line in kept))
    return 0


def completion(lines: list[str]) -> int:
    totals = [line for line in lines if line.startswith("TOUR ") and parse_line(line).get("leg") == "total"]
    if len(totals) != 1:
        raise ValueError("need exactly one total")
    label = totals[0].split()[1]
    for line in lines:
        if line.startswith(("TOUR ", "TOUR_STEP ", "TOUR_WARM ", "PROOF_LEG ", "STAMP ", "MODELS_LATE ")) and line.split()[1:2] != [label]:
            raise ValueError("mixed run labels")
    models = [line for line in lines if line.startswith("MODELS_LATE ")]
    ends = [line for line in lines if line.startswith("STAMP %s end " % label)]
    if len(models) != 1 or len(ends) != 1 or not lines.index(totals[0]) < lines.index(models[0]) < lines.index(ends[0]):
        raise ValueError("missing or misplaced model-read result or final stamp")
    late = int(parse_line(models[0])["read_after_play"])
    if late < 0:
        raise ValueError("invalid model count")
    return late


def timing_rows(lines: list[str]) -> list[dict[str, str]]:
    return [parse_line(line) for line in lines if line.startswith("TOUR ") and "rooms=" in line]


def check_steps(lines: list[str], legs: list[dict], tours: list[dict[str, str]]) -> None:
    spans = iter(parse_line(line) for line in lines if line.startswith("TOUR_STEP "))
    for leg, row in zip(legs, tours[:-1], strict=True):
        steps = int(row["steps"])
        if steps < 0 or (steps < 1 if "to" in leg else steps != int(leg.get("rooms", 20))):
            raise ValueError("incomplete walk for %s" % row["leg"])
        if steps and (int(row["rooms"]) < 2 or int(row["walk_frames"]) < 1 or float(row["walk_s"]) <= 0):
            raise ValueError("no measured movement for %s" % row["leg"])
        if not steps and (int(row["walk_frames"]) or float(row["walk_s"])):
            raise ValueError("walking samples on still leg %s" % row["leg"])
        previous = -1
        for index in range(steps):
            span = next(spans, None)
            if not span or span["leg"] != row["leg"] or int(span["step"]) != index + 1:
                raise ValueError("missing or misplaced step %d for %s" % (index + 1, row["leg"]))
            frame = int(span["frame"])
            if frame < 0 or frame < previous:
                raise ValueError("invalid step frame for %s" % row["leg"])
            previous = frame
            for phase in ("route", "move", "output"):
                if not 0 <= int(span[phase + "_own_usec"]) <= int(span[phase + "_usec"]):
                    raise ValueError("invalid step timing for %s" % row["leg"])
    if next(spans, None) is not None:
        raise ValueError("extra step evidence")


def check_measurements(lines: list[str], tours: list[dict[str, str]], asked: dict) -> None:
    for line in lines:
        if line.startswith(("TOUR_FAIL ", "PROOF_FAIL ", "SCRIPT ERROR")):
            raise ValueError(line)
    plans = [line.partition(" ")[2] for line in lines if line.startswith("TOUR_PLAN ")]
    if len(plans) != 1:
        raise ValueError("need one TOUR_PLAN to verify the measured legs")
    plan = json.loads(plans[0])
    if plan != asked:
        raise ValueError("the run's plan is not what was asked for (the tour file and --legs)")
    legs = plan["legs"]
    names = [leg["name"] for leg in legs]
    if not names or len(set(names)) != len(names) or "total" in names or [row["leg"] for row in tours] != names + ["total"]:
        raise ValueError("expected legs %s and total, got %s" % (names, [row["leg"] for row in tours]))
    check_steps(lines, legs, tours)
    for leg, row in zip(legs, tours[:-1], strict=True):
        requested = str(leg["start"])
        actual = row["start"]
        matches = requested in (actual, row["local"], row["server"]) and requested != "-" and row["local"].endswith(":" + actual)
        if not actual.isdecimal() or requested != row["requested"] or not matches:
            raise ValueError("leg %s requested %s but started in %s" % (row["leg"], requested, actual))
        defaults = plan.get("proof", {}) if leg.get("proof") else {}
        seconds = float(leg.get("stay_s", defaults.get("stay_s", plan.get("stay_s", 10))))
        stayed = float(row["stay_s"])
        if not (math.isfinite(stayed) and 0 <= seconds <= stayed) or (seconds > 0 and int(row["stay_frames"]) <= 0):
            raise ValueError("leg %s requested %s s but stayed %s s" % (row["leg"], seconds, stayed))
        if "to" in leg:
            target, end = str(leg["to"]), row["end"]
            if not end.isdecimal() or target not in (end, row["local"].removesuffix(actual) + end, row["end_server"]):
                raise ValueError("leg %s should end in %s but ended in %s" % (row["leg"], target, end))
    for row in tours:
        if int(row["settle_frames"]) < 0 or not 0 <= int(row["stay_filling"]) <= int(row["stay_frames"]):
            raise ValueError("invalid settle or filling frame count for %s" % row["leg"])
        for rate, count, time, word in (("walking_fps", "walk_frames", "walk_s", "walking"), ("stay_fps", "stay_frames", "stay_s", "stay")):
            frames, seconds = int(row[count]), float(row[time])
            fps = frames / seconds if seconds > 0 else 0
            if not math.isfinite(seconds) or seconds < 0 or frames < 0 or (frames and not seconds) or not math.isclose(
                    float(row[rate]), fps, rel_tol=0, abs_tol=0.050001):
                raise ValueError("leg %s %s disagrees with %d %s frames in %s s" % (row["leg"], rate, frames, word, seconds))

    for key in ("walk_frames", "steps", "settle_frames", "stay_frames", "stay_filling"):
        if int(tours[-1][key]) != sum(int(row[key]) for row in tours[:-1]):
            raise ValueError("total %s disagrees with legs" % key)
    for key, word in (("walk_s", "walking"), ("stay_s", "stay")):
        if abs(round(float(tours[-1][key]) * 1e6) - sum(round(float(row[key]) * 1e6) for row in tours[:-1])) > len(tours):
            raise ValueError("total %s time disagrees with legs" % word)


def check_run(lines: list[str], tours: list[dict[str, str]], tour: str, legs: str) -> int:
    try:
        late = completion(lines)
        check_measurements(lines, tours, asked_tour(Path(tour), legs))
    except (OSError, ValueError, KeyError, TypeError, AttributeError, OverflowError) as problem:
        print("perf_tour.py: invalid tour measurements: %s" % problem, file=sys.stderr)
        return 1
    if late:
        print("perf_tour.py: read %d model files after Play opened; the Loading step's list misses them (ADR 0404)"
              % late, file=sys.stderr)
        return 1
    return 0


def check(args: argparse.Namespace) -> int:
    lines = Path(args.run).read_text().splitlines()
    return check_run(lines, timing_rows(lines), args.tour, args.legs)


def add(args: argparse.Namespace) -> int:
    lines = Path(args.run).read_text().splitlines()
    tours = timing_rows(lines)
    if check_run(lines, tours, args.tour, args.legs):
        return 1
    label = next(line.split()[1] for line in lines if line.startswith("TOUR "))
    red, said = warm_red([parse_line(line) for line in lines if line.startswith("TOUR_WARM ")], args.caches == "warm",
                         args.mode == "gpu" and args.method in RD_METHODS)
    for line in said:
        print("perf_tour.py: %s %s" % (args.run, line), file=sys.stderr)
    for line in red:
        print("perf_tour.py: %s %s" % (args.run, line), file=sys.stderr)
    if red:
        return 1
    table = Path(args.table)
    table.parent.mkdir(parents=True, exist_ok=True)
    text = table.read_text() if table.exists() else ""
    head = "| " + " | ".join(COLUMNS) + " |\n|" + "---|" * len(COLUMNS) + "\n"
    if "| date |" not in text:
        text = HEADER + head
    else:
        # The header follows COLUMNS (a column added at the end leaves the older rows' last cells empty).
        text = re.sub(r"^\| date \|.*\n\|(?:---\|)+\n", lambda _: head, text, count=1, flags=re.M)
    known = {"date": datetime.date.today().isoformat(), "commit": args.commit, "label": label, "machine": args.machine,
             "mode": args.mode, "preset": args.preset, "caches": args.caches, "stamp": stamp_words(lines),
             "method": args.method, "display": args.display}
    for tour in tours:
        row = [known.get(column, tour.get(column, "")) for column in COLUMNS]
        text += "| " + " | ".join(row) + " |\n"
    table.write_text(text)
    print("perf_tour.py: %d rows to %s" % (len(tours), table))
    return 0


def method_of(row: dict[str, str]) -> str:
    """The renderer a row's run drew with (OLD_METHOD for a row from before the column)."""
    return row.get("method", "") or OLD_METHOD


def rows(table: Path) -> list[dict[str, str]]:
    found = []
    for line in table.read_text().splitlines():
        cells = [cell.strip() for cell in line.strip().strip("|").split("|")]
        if len(cells) <= len(COLUMNS) and cells[0][:2] == "20":
            found.append(dict(zip(COLUMNS, cells + [""] * (len(COLUMNS) - len(cells)), strict=True)))
    return found


def compare(args: argparse.Namespace) -> int:
    every = [row for row in rows(Path(args.table)) if not args.machine or row["machine"] == args.machine]

    def latest(label: str) -> list[dict[str, str]]:
        mine = [row for row in every if row["label"] == label]
        if not mine:
            return []
        last_total = max(index for index, row in enumerate(mine) if row["leg"] == "total")
        start = last_total
        while start > 0 and mine[start - 1]["leg"] != "total" and mine[start - 1]["commit"] == mine[last_total]["commit"]:
            start -= 1
        return mine[start:last_total + 1]

    before, after = latest(args.before), latest(args.after)
    if not before or not after:
        print("perf_tour.py: no rows for %s or %s" % (args.before, args.after), file=sys.stderr)
        return 1
    if method_of(before[-1]) != method_of(after[-1]):
        print("perf_tour.py: %s drew with %s, %s with %s: two renderers are not compared" % (
            args.before, method_of(before[-1]), args.after, method_of(after[-1])), file=sys.stderr)
        return 1
    shown = (before[-1]["display"], after[-1]["display"])
    if shown[0] != shown[1]:
        print("perf_tour.py: %s ran under %s, %s under %s: two displays are not compared" % (
            args.before, shown[0] or "an unrecorded display", args.after, shown[1] or "an unrecorded display"),
            file=sys.stderr)
        return 1
    legs_before = {row["leg"]: row for row in before}
    threshold = max(2 * args.noise, 5.0)
    print("%s -> %s (%s); counts beyond %.0f %%, grey band %.0f-%.0f %%" % (args.before, args.after,
          before[-1]["machine"], threshold, args.noise, threshold))
    for column, lower_better in DECIDING:
        if column in ("walk_fps", "walking_fps"):
            sides = bool(before[-1][column]), bool(after[-1][column])
            if sides != (True, True):
                if column == "walk_fps" and any(sides):
                    print("  walk FPS     not compared: walk_fps counted settling frames, walking_fps does not; measure both sides again")
                continue
        a, b = float(before[-1][column] or 0), float(after[-1][column] or 0)
        change = (b - a) / a * 100.0 if a else 0.0
        agree = sum(1 for row in after if row["leg"] != "total" and row["leg"] in legs_before
                    and (float(row[column] or 0) - float(legs_before[row["leg"]][column] or 0)) * (b - a) > 0)
        legs = sum(1 for row in after if row["leg"] != "total")
        from_zero = a == 0 and b != 0
        better = (b < a) == lower_better
        verdict = ("better" if better else "worse") if (from_zero or abs(change) > threshold) and agree >= max(legs - 1, 1) else \
            "rerun" if from_zero or abs(change) > args.noise else "no matter"
        moved = "from zero" if from_zero else "%+6.1f %%" % change
        print("  %-12s %10.2f -> %10.2f  %s  legs agree %d/%d  %s" % (column, a, b, moved, agree, legs, verdict))
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    three = sub.add_parser("extract")
    three.add_argument("log")
    three.add_argument("out")
    five = sub.add_parser("check")
    one = sub.add_parser("add")
    for each in (five, one):
        each.add_argument("run")
        each.add_argument("--tour", default=str(TOUR_JSON))
        each.add_argument("--legs", default="")
    for name in ["commit", "machine", "mode", "preset", "caches", "method", "display"]:
        one.add_argument("--" + name, required=True)
    one.add_argument("--table", default=TABLE)
    four = sub.add_parser("proof")
    four.add_argument("run")
    four.add_argument("--mode", required=True)
    four.add_argument("--method", required=True)
    four.add_argument("--tour", default=str(TOUR_JSON))
    two = sub.add_parser("compare")
    two.add_argument("before")
    two.add_argument("after")
    two.add_argument("--machine", default="")
    two.add_argument("--noise", type=float, default=5.0)
    two.add_argument("--table", default=TABLE)
    args = parser.parse_args()
    return {"check": check, "add": add, "compare": compare, "extract": extract, "proof": proof}[args.command](args)


if __name__ == "__main__":
    sys.exit(main())
