"""The timing lines of world_bake.py's stages (FEAT.207 job 0, FEAT.223): bake/common.py durations_line() for a call or a block, so the
bake's own file holds one line where it times a part. Every line is "  clock <title>: part 1.2s, total ..." as the other stages print."""
import time

from bake.common import Clock, cpu_seconds, durations_line

Laps = Clock         # a stage's parts lapped in order, with their cores (bake/common.py Clock): world_bake.py's fine field


def timed(log, title, part, function, *arguments):
    """function(*arguments), with one clock line `title` of its single `part` logged; returns its result."""
    began, cpu = time.monotonic(), cpu_seconds()
    result = function(*arguments)
    log(durations_line(title, {part: round(time.monotonic() - began, 1)}, cpu={part: cpu_seconds() - cpu}))
    return result


class Parts:
    """The parts of a stage, each timed by `with parts.part(name):` (a name timed twice adds up); line(title) is the one summary line."""

    def __init__(self):
        self.seconds = {}
        self.cpu = {}

    def part(self, name):
        return _Part(self, name)

    def line(self, title):
        return durations_line(title, self.seconds, cpu=self.cpu)


class _Part:
    def __init__(self, parts, name):
        self.parts, self.name = parts, name

    def __enter__(self):
        self.began, self.cpu = time.monotonic(), cpu_seconds()

    def __exit__(self, *failure):
        self.parts.seconds[self.name] = round(self.parts.seconds.get(self.name, 0.0) + time.monotonic() - self.began, 1)
        self.parts.cpu[self.name] = self.parts.cpu.get(self.name, 0.0) + cpu_seconds() - self.cpu


CPU_AT = {}         # mark name -> cpu_seconds() when the context's mark() was taken in this process (stage_marks stay (name, time): snapshots pickle them)


def note_mark(name):
    CPU_AT[name] = cpu_seconds()


def stages_line(stage_marks, title="of the bake's stages"):
    """`title` (default "of the bake's stages"): each stage's seconds from the marks [(name, monotonic time)] the context kept (the first is the
    start), with the cores where both marks were taken in this process (note_mark)."""
    seconds = {name: round(at - before, 1) for (name, at), (_, before) in zip(stage_marks[1:], stage_marks)}
    cpu = {name: CPU_AT[name] - CPU_AT[before] for (name, _), (before, _) in zip(stage_marks[1:], stage_marks) if name in CPU_AT and before in CPU_AT}
    return durations_line(title, seconds, cpu=cpu)


def cover_map(out, map_path, say, field_step=None):
    """The cover map (bake/cover_stage.py, FEAT.290) on the final land's rooms; imported here, so its code is the planes stage's alone."""
    from bake import cover_stage
    cover_stage.run(out, map_path, say=say, field_step=field_step)


def after_planes(parts, lean, paint, side_pieces, cover=None, ways=None):
    """The last parts of the planes stage, each timed in `parts`: paint (None where there is nothing to paint), the cover map (bake/cover_stage.py,
    FEAT.290; None: none) and side_pieces, whose checks stop
    the bake. `ways` (None: none): the way records taken in and their ways down checked on the final plates (bake/way_records.py take_in(), FIX.795), after the paint
    and before the cover map. `lean` (release stage 1, FEAT.223 J3) runs neither: ledge_input.gd reads the land alone, and stage 2 restarts from the land snapshot
    and does both on its own world. Returns the names of the parts run."""
    ran = []
    if lean:
        return ran
    for name, call in (("paint_after_planes", paint), ("vertical_ways", ways), ("cover_stage", cover), ("side_pieces.after_planes", side_pieces)):
        if call is not None:
            with parts.part(name):
                call()
            ran.append(name)
    return ran
