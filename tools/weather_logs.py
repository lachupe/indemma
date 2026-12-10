#!/usr/bin/env python3
"""What MUME's weather looks like in the powwow logs: the figures behind the archived weather.md (git tag docs-archive-2026-10-21; now docs/current/water-sky-weather.md, "Weather").

    python3 tools/weather_logs.py --logs <powwow>/logs --map $(tools/store_paths.py map)

Reads the timed recordings (`.mov`, powwow's `line` / `prompt` / `sleep <ms>` records) once
and the text transcripts (`.txt`) once, and prints every figure the archived weather.md quotes:
where weather changes (moving or standing still, inside an MMapper area or across a border),
how often each state occurs on each terrain, which prompt change each weather line goes with,
how the fog's direction relates to the way walked, the sun, moon and Darkness timings, the
light symbols by day and by night, and how often each weather line appears.

The prompt is read as the player who recorded these logs had it set up -- light, terrain,
weather and fog symbols first (`*+~- CRW>`) -- and room displays are recognised by their
`Exits:` line. Both are that player's settings, and the logs (mostly 2005-2012) also hold
lines their own client added. They are a sample of one configuration, not a description of
what MUME sends today.
"""

import argparse
import collections
import os
import re
import statistics
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.shared import mapxml  # noqa: E402
import vocab_directions as ways  # noqa: E402

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
TAG = re.compile(r"</?[a-z_]+(?:\s[^<>]*)?/?>")
LEADING_PROMPTS = re.compile(r"^(?:[^<>]{0,70}?>\s*)+")
PROMPT = re.compile(r"^([*!o)])([\[#.f(<%~WU+:=O])([~'\"*]?)([-=]?)[ >]")

WEATHER = {"": "clear", "~": "cloudy", "'": "rain", '"': "storm", "*": "snow"}
FOG = {"": "none", "-": "light", "=": "dense"}
TERRAIN = {"[": "indoors", "#": "city", ".": "field", "f": "forest", "(": "hills",
           "<": "mountains", "%": "shallows", "~": "water", "W": "rapids", "U": "underwater",
           "+": "road", ":": "brush", "=": "tunnel", "O": "cavern"}
OUTDOORS = set("#.f(<%~W+:")
DIRECTIONS = {"n": "north", "s": "south", "e": "east", "w": "west", "no": "north",
              "so": "south", "ea": "east", "we": "west", "nor": "north", "sou": "south",
              "eas": "east", "wes": "west", "north": "north", "south": "south",
              "east": "east", "west": "west"}
OPPOSITE = ways.opposite(4)

# The lines whose position -- after a room display or not -- says whether the weather changed
# where the player stood, or the player walked into different weather.
CHANGE_LINES = {
    "You begin to see some clouds.": "clouds on",
    "The clouds begin to disappear.": "clouds off",
    "The clouds suddenly disappear.": "clouds off, suddenly",
    "It starts to rain.": "rain on",
    "It suddenly starts to rain.": "rain on, suddenly",
    "The rain has stopped.": "rain off",
    "The rain suddenly stops.": "rain off, suddenly",
    "It starts to snow.": "snow on",
    "It suddenly starts to snow.": "snow on, suddenly",
    "The snow has stopped.": "snow off",
    "The snow suddenly stops.": "snow off, suddenly",
    "Lightning starts to show in the sky.": "lightning on",
    "The lightning has stopped.": "lightning off",
    "The fog disappears.": "fog off",
}
FOG_FROM = re.compile(r"^You see some fog coming from the (north|south|east|west)\.$")
# The sky's own events, for their timings.
SKY_EVENTS = [
    ("sunrise", re.compile(r"^The sun rises in the east\.$")),
    ("day", re.compile(r"^The day has begun\.")),
    ("sunset", re.compile(r"^The sun slowly disappears in the west\.$")),
    ("night", re.compile(r"^The night has begun\.")),
    ("moonrise", re.compile(r"^The moon rises in the east\.$")),
    ("moonset", re.compile(r"^The moon disappears in the west\.$")),
    ("darkness", re.compile(r"^Arda seems to wither as an evil power begins to grow\.\.\.$")),
    ("shroud", re.compile(r"^Shrouds of dark clouds roll in above you, blotting out the skies\.$")),
    ("darkness ends", re.compile(r"^The evil power begins to regress\.\.\.$")),
]
TIMINGS = [("sunrise", "day"), ("sunset", "night"), ("day", "day"), ("day", "night"),
           ("night", "day"), ("moonrise", "moonset"), ("darkness", "darkness ends"),
           ("shroud", "shroud")]

# Lines counted over the transcripts, as the appendix of the archived weather.md lists them.
CATALOGUE = {
    "sky": list(CHANGE_LINES) + ["The weather becomes stormy.", "The weather suddenly becomes stormy.",
                                 "It is raining.", "It is snowing."],
    "magic": ["Lightning starts to show in the sky. Quite strange!",
              "The weather suddenly becomes extremely stormy. How very strange!",
              "Suddenly, the sky clears. The storm has blown away.",
              "The sky cracks and booms, and rain falls on you.",
              "The sky cracks and booms, and snow falls on you."],
    "fog": ["You see some fog coming from the %s." % d for d in ("north", "south", "east", "west")]
           + ["The fog begins to be very dense.", "You just see a dense fog around you..."],
    "snow": ["There is some snow on the ground.", "There is a lot of snow on the ground.",
             "The snow is so deep that it is almost impossible to move.",
             "You don't see any more snow here.",
             "Opening your way through the deep snow quickly depletes your strength."],
    "frost": ["The ground is slightly frosty.", "The ground is frosty.", "The ground is very frosty.",
              "The ground is frozen solid.", "The ground no longer feels frosty."],
    "ice": ["There is a thin film of ice on the water.", "There is some ice on the water.",
            "Thick ice covers the water.", "The water is frozen solid.",
            "There is no longer any ice here."],
    "sun and moon": ["The sun rises in the east.", "The day has begun.",
                     "The sun slowly disappears in the west.", "The night has begun.",
                     "Light gradually filters in, proclaiming a new sunrise outside.",
                     "The deepening gloom announces another sunset outside.",
                     "The moon rises in the east.", "The moon disappears in the west.",
                     "You blink and feel weaker under the cruel light of the sun."],
    "darkness": ["Arda seems to wither as an evil power begins to grow...",
                 "Shrouds of dark clouds roll in above you, blotting out the skies.",
                 "The evil power begins to regress..."],
}


def clean(text):
    text = ANSI.sub("", text).replace("\r", "")
    text = TAG.sub("", text)
    return text.replace("&gt;", ">").replace("&lt;", "<").replace("&amp;", "&")


def parse_mov(path):
    """(milliseconds since the start, "line" or "prompt", text) for one powwow movie."""
    elapsed = 0
    records = []
    with open(path, "rb") as movie:
        for raw in movie:
            record = raw.decode("latin-1").rstrip("\n")
            if record.startswith("sleep "):
                try:
                    elapsed += int(record[6:].strip())
                except ValueError:
                    pass
            elif record.startswith("line "):
                records.append((elapsed, "line", clean(record[5:])))
            elif record.startswith("prompt "):
                records.append((elapsed, "prompt", clean(record[7:])))
    return records


def parse_prompt(text):
    """(light, terrain, weather, fog) from a prompt such as `*+~- CRW>`, or None."""
    match = PROMPT.match(text.strip())
    if not match:
        return None
    light, terrain, weather, fog = match.groups()
    return light, TERRAIN[terrain], WEATHER[weather], FOG[fog]


def files(root, suffixes):
    for folder, _, names in os.walk(root):
        for name in names:
            if name.endswith(suffixes):
                yield os.path.join(folder, name)


def areas_by_name(map_path):
    """Room names that belong to one MMapper area (95% of the rooms so named), and that area."""
    counts = collections.defaultdict(collections.Counter)
    for room in mapxml.rooms_of(map_path):
        counts[room.name][room.area or "?"] += 1
    unique = {}
    for name, by_area in counts.items():
        area, n = by_area.most_common(1)[0]
        if area != "?" and n / sum(by_area.values()) >= 0.95:
            unique[name] = area
    return unique


class Movies:
    """Everything read from the timed recordings, in one pass."""

    def __init__(self, room_areas):
        self.room_areas = room_areas
        self.change_lines = collections.defaultdict(collections.Counter)  # line -> after_room/idle
        self.with_prompts = collections.defaultdict(collections.Counter)  # line -> (before, after)
        self.moves = 0
        self.move_changes = collections.Counter()
        self.idle_changes = collections.Counter()
        self.idle_outdoor_seconds = 0.0
        self.idle_outdoor_changes = 0
        self.terrain = collections.defaultdict(lambda: {"weather": collections.Counter(),
                                                        "fog": collections.Counter(),
                                                        "light": collections.Counter()})
        self.light_by_phase = collections.defaultdict(collections.Counter)
        self.fog_direction = collections.Counter()
        self.borders = collections.Counter()
        self.changes_inside = collections.Counter()
        self.timings = collections.defaultdict(list)
        self.files = 0

    def read(self, path):
        """One recording. Each figure keeps the definition the archived weather.md was written from:
        a move is a room display with an `Exits:` line; "straight after a room display" is an
        `Exits:` line within the last four records with no prompt since; standing still is two
        prompts with neither an `Exits:` line nor a dense-fog display between them."""
        self.files += 1
        records = parse_mov(path)
        last_exits = last_prompt = -99
        previous = previous_time = None
        entered = fogged = False
        pending = []
        phase, dark = None, False
        last_direction = None
        recent = []
        room = None
        last_entry = None
        events = []
        for index, (time, kind, text) in enumerate(records):
            if kind == "prompt":
                last_prompt = index
                state = parse_prompt(text)
                if state is None:
                    continue
                self.count_prompt(state, phase, dark)
                if previous is not None:
                    self.compare(previous, previous_time, state, time, entered, fogged, pending)
                if entered and room is not None:
                    entry = (room, state[1], f"{state[2]}/{state[3]}")
                    if last_entry is not None:
                        self.border(last_entry, entry)
                    last_entry = entry
                    room = None
                previous, previous_time = state, time
                entered = fogged = False
                pending = []
                continue
            typed = re.match(r"^(?:[^<>]{0,70}>\s*)?([a-z]{1,5})$", text.strip())
            if typed and typed.group(1) in DIRECTIONS:
                last_direction = DIRECTIONS[typed.group(1)]
            line = LEADING_PROMPTS.sub("", text).strip()
            recent = (recent + [line])[-25:]
            if line.startswith("Exits:"):
                entered = True
                last_exits = index
                room = next((r for r in reversed(recent[:-1]) if r in self.room_areas), "?")
                continue
            if line.startswith("You just see a dense fog"):
                fogged = True
            after_room = index - last_exits <= 4 and last_prompt < last_exits
            if line in CHANGE_LINES:
                self.change_lines[line]["after room" if after_room else "standing"] += 1
                pending.append(line)
            fog = FOG_FROM.match(line)
            if fog:
                self.change_lines["You see some fog coming from the …"]["after room" if after_room else "standing"] += 1
                pending.append("You see some fog coming from the …")
                if after_room and last_direction:
                    way = fog.group(1)
                    self.fog_direction["the way walked" if way == last_direction
                                       else "the way come" if way == OPPOSITE[last_direction]
                                       else "to the side"] += 1
            for name, pattern in SKY_EVENTS:
                if pattern.match(line):
                    events.append((time, name))
                    if name in ("sunrise", "day"):
                        phase = "day"
                    elif name in ("sunset", "night"):
                        phase = "night"
                    elif name in ("darkness", "shroud"):
                        dark = True
                    elif name == "darkness ends":
                        dark = False
                    break
        self.time_events(events)

    def count_prompt(self, state, phase, dark):
        light, terrain, weather, fog = state
        cell = self.terrain[terrain]
        cell["weather"][weather] += 1
        cell["fog"][fog] += 1
        cell["light"][light] += 1
        if terrain_is_outdoors(terrain) and phase:
            self.light_by_phase[phase + (" under the Darkness" if dark else "")][light] += 1

    def compare(self, previous, previous_time, state, time, entered, fogged, pending):
        before, after = f"{previous[2]}/{previous[3]}", f"{state[2]}/{state[3]}"
        changed = before != after
        for line in pending:
            self.with_prompts[line][(before, after)] += 1
        if entered:
            self.moves += 1
            if changed:
                self.move_changes[(before, after)] += 1
        elif changed:
            self.idle_changes[(before, after)] += 1
        if not entered and not fogged and terrain_is_outdoors(state[1]) and previous[1] == state[1]:
            seconds = (time - previous_time) / 1000.0
            if seconds < 600:
                self.idle_outdoor_seconds += seconds
                if changed:
                    self.idle_outdoor_changes += 1

    def border(self, before, after):
        """A move between two known outdoor rooms: inside one MMapper area, or across a border."""
        (room_a, terrain_a, weather_a), (room_b, terrain_b, weather_b) = before, after
        if "?" in (room_a, room_b) or room_a == room_b:
            return
        if not (terrain_is_outdoors(terrain_a) and terrain_is_outdoors(terrain_b)):
            return
        border = self.room_areas[room_a] != self.room_areas[room_b]
        changed = weather_a != weather_b
        self.borders[("border" if border else "inside", changed)] += 1
        if changed and not border:
            self.changes_inside[self.room_areas[room_b]] += 1

    def time_events(self, events):
        for first, then in TIMINGS:
            for index, (time, name) in enumerate(events):
                if name != first:
                    continue
                for later, other in events[index + 1:]:
                    if other == then:
                        if later > time:
                            self.timings[(first, then)].append((later - time) / 1000.0)
                        break
                    if first != then and other == first:
                        break


def terrain_is_outdoors(terrain):
    return terrain in {TERRAIN[c] for c in OUTDOORS}


def share(part, whole):
    return 100.0 * part / whole if whole else 0.0


def report(movies, catalogue_counts, out=sys.stdout):
    write = lambda text="": print(text, file=out)
    write(f"# MUME weather in the logs ({movies.files} timed recordings)\n")

    write("## Weather belongs to a place\n")
    changes = sum(movies.move_changes.values())
    write(f"- moves: {movies.moves:,}; the weather or fog changed on {changes:,} "
          f"({share(changes, movies.moves):.1f}%)")
    inside = movies.borders[("inside", True)] + movies.borders[("inside", False)]
    border = movies.borders[("border", True)] + movies.borders[("border", False)]
    write(f"- moves inside an MMapper area: {inside:,}, changed on "
          f"{share(movies.borders[('inside', True)], inside):.2f}%")
    write(f"- moves across an area border: {border:,}, changed on "
          f"{share(movies.borders[('border', True)], border):.2f}%")
    total = movies.borders[("inside", True)] + movies.borders[("border", True)]
    write(f"- share of changes at a border: {share(movies.borders[('border', True)], total):.1f}%")
    write("- areas with the most changes inside them: " + ", ".join(
        f"{area} {n}" for area, n in movies.changes_inside.most_common(5)))
    after = sum(c["after room"] for c in movies.change_lines.values())
    every = sum(sum(c.values()) for c in movies.change_lines.values())
    write(f"- change lines printed straight after a room display: {after:,} of {every:,} "
          f"({share(after, every):.0f}%)")
    for line, counts in sorted(movies.change_lines.items(), key=lambda kv: -sum(kv[1].values())):
        n = sum(counts.values())
        write(f"    {share(counts['after room'], n):5.1f}%  of {n:5d}  {line}")
    hours = movies.idle_outdoor_seconds / 3600
    minutes = (movies.idle_outdoor_seconds / 60) / max(1, movies.idle_outdoor_changes)
    write(f"- standing still outdoors: {hours:.1f} hours, {movies.idle_outdoor_changes:,} changes, "
          f"one every {minutes:.1f} minutes\n")

    write("## How often, and where (share of prompts)\n")
    for terrain, cell in sorted(movies.terrain.items(), key=lambda kv: -sum(kv[1]["weather"].values())):
        n = sum(cell["weather"].values())
        weather = " ".join(f"{k} {share(v, n):.1f}" for k, v in cell["weather"].most_common())
        fog = " ".join(f"{k} {share(v, n):.1f}" for k, v in cell["fog"].most_common())
        write(f"- {terrain:10s} {n:7d}  weather: {weather} | fog: {fog}")
    write()

    write("## The prompt change each line goes with\n")
    for line, pairs in sorted(movies.with_prompts.items(), key=lambda kv: -sum(kv[1].values())):
        top = ", ".join(f"{b} → {a} ×{n}" for (b, a), n in pairs.most_common(3))
        write(f"- {line}  {top}")
    write()

    write("## Fog's direction against the way walked\n")
    n = sum(movies.fog_direction.values())
    write("- " + ", ".join(f"{k} {v} ({share(v, n):.0f}%)" for k, v in movies.fog_direction.most_common())
          + f" of {n}\n")

    write("## Sun, moon and Darkness timings (seconds)\n")
    for (first, then), values in movies.timings.items():
        if not values:
            continue
        ordered = sorted(values)
        write(f"- {first} → {then}: n {len(ordered)}, shortest {ordered[0]:.1f}, "
              f"median {statistics.median(ordered):.1f}, 90th percentile {ordered[9 * len(ordered) // 10]:.1f}")
    write()

    write("## Light symbols outdoors, by the last sun event\n")
    for phase, lights in sorted(movies.light_by_phase.items()):
        n = sum(lights.values())
        write(f"- {phase:28s} " + " ".join(f"{k} {share(v, n):.1f}%" for k, v in lights.most_common()))
    write()

    write("## Weather lines over the transcripts\n")
    for group, lines in CATALOGUE.items():
        write(f"### {group}")
        for line in lines:
            count, in_files = catalogue_counts.get(line, (0, 0))
            write(f"- {count:6d} in {in_files:4d} transcripts  {line}")
    write()


def count_transcripts(root):
    wanted = {line for lines in CATALOGUE.values() for line in lines}
    counts = collections.Counter()
    seen_in = collections.defaultdict(set)
    for path in files(root, (".txt", ".TXT", ".log")):
        try:
            data = open(path, "rb").read().decode("latin-1")
        except OSError:
            continue
        for raw in clean(data).split("\n"):
            line = LEADING_PROMPTS.sub("", raw).strip()
            if line in wanted:
                counts[line] += 1
                seen_in[line].add(path)
    return {line: (counts[line], len(seen_in[line])) for line in wanted}


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--logs", default=os.path.join(store_paths.beside_checkout(), "powwow", "logs"), help="powwow logs folder")
    parser.add_argument("--map", default=store_paths.map_path(),
                        help="an MMapper XML map, for the area of each room name")
    args = parser.parse_args(argv)
    movies = Movies(areas_by_name(args.map) if os.path.exists(args.map) else {})
    for path in sorted(files(args.logs, (".mov",))):
        movies.read(path)
    report(movies, count_transcripts(args.logs))


if __name__ == "__main__":
    main()
