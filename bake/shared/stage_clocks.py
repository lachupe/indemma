"""The timing lines of world_bake.py's stages (FEAT.207 job 0, FEAT.223): bake/shared/common.py durations_line() for a call or a block, so the
bake's own file holds one line where it times a part. Every line is "  clock <title>: part 1.2s, total ..." as the other stages print."""
import os
import time

from bake.shared.common import Clock, cpu_seconds, durations_line

Laps = Clock


def process_age():
    """The seconds since this process was started, its interpreter's start and its imports among them; 0.0 where /proc does not say."""
    try:
        with open("/proc/self/stat") as handle:
            began = int(handle.read().rsplit(")", 1)[1].split()[19]) / os.sysconf("SC_CLK_TCK")
        with open("/proc/uptime") as handle:
            return max(0.0, float(handle.read().split()[0]) - began)
    except (OSError, ValueError, IndexError):
        return 0.0


def begun(title):
    """The clock line of a process that begins its work now: the seconds before it."""
    return durations_line(title, {"process and imports": round(process_age(), 1)}, cpu={"process and imports": cpu_seconds()})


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


def after_planes(parts, paint, cover, sides):
    """The last parts of a baseline's world bake, each timed in `parts`: the paint (None where there is nothing to paint), the cover map
    (bake/surface/cover_stage.py, FEAT.290) and the side pieces with the cave shell, whose checks stop the bake. The release runs them as steps
    of their own."""
    for name, call in (("paint_after_planes", paint), ("cover_stage", cover), ("side_pieces.after_planes", sides)):
        if call is not None:
            with parts.part(name):
                call()
