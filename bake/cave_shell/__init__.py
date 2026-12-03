"""The cave shell (FEAT.212, proof of concept on branch poc/cave-shell-v2): a cave as one hollow in solid rock.

A separate step after the sides. It reads the finished bake (edges.json.gz) and changes no other step's file.

  rooms.py    what the bake knows of a place: which rooms the shell owns, the ways between them, the touching rooms with no way
  field.py    one distance field a storey: negative in the hollow, positive in the rock
  outline.py  the field's zero line as closed loops
  checks.py   the rules any correct shell holds (walking lines inside, a rock rib where no exit is, rooms at their places)
"""


def in_bake(out, map_path, say=print, started=None):
    """The release bake's step (tools/world_bake.py, after the planes stage): bake/cave_shell/step.py in_bake(). Imported here, not at the package's
    top, so that the shell's modules count from the planes stage (bake/code_stages.py), and an edit of them rebakes no earlier stage."""
    from bake.cave_shell import step
    step.in_bake(out, map_path, say, started)


def start(out, map_path):
    """The step started ahead in its own process (bake/cave_shell/step.py start()): in_bake(..., started) waits for it, stop() ends it."""
    from bake.cave_shell import step
    return step.start(out, map_path)


def stop(started):
    from bake.cave_shell import step
    step.stop(started)
