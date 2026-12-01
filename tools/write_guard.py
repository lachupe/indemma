"""The one guard of the tools that write a model or a texture from another (skills review 2, 2026-12-01): the output is
never the input unless the caller says --in-place. A generated model is often a paid source that cannot be made again
(keep/); a tool that writes over it in place loses it. Skills indemma-fix-models and indemma-blender promise "every tool
writes a new file and refuses to write over its input": this module is what keeps that promise, for every
tools/blender script with --input and --output (tests/test_write_guard.py forbids one without it) and for
tools/meshy/recolour_glb_texture.py and tools/meshy_kit/drop_floaters.py.

    import write_guard
    args = write_guard.parse(parser, argv)            # argparse: adds --in-place, refuses --output == --input
    args = write_guard.pairs(argv)                    # the `--key value` scripts: a dict, the same refusal
    write_guard.refuse(source, target, in_place)      # any other pair of paths

Plain Python (no bpy), so Blender's Python and the system's both import it: a Blender script puts tools/ on sys.path.
"""
import os
import sys

IN_PLACE = "--in-place"
HELP = "allow the output to be the input file (only on a copy; never on a kept or paid source)"


def same(source, target):
    """Whether two paths name one file: the same real path, or the same inode when both exist."""
    if not source or not target:
        return False
    if os.path.realpath(source) == os.path.realpath(target):
        return True
    try:
        return os.path.samefile(source, target)
    except OSError:
        return False


def refuse(source, target, in_place=False, tool=None):
    """SystemExit (code 2) when `target` is `source` and `in_place` is not given."""
    if in_place or not same(source, target):
        return
    tool = tool or os.path.basename(sys._getframe(1).f_globals.get("__file__", "") or "tool")
    sys.exit("%s: refuses to write over its input %s: give a new output file (or %s, on a copy only)"
             % (tool, source, IN_PLACE))


def parse(parser, argv=None, source="input", target="output"):
    """parser.parse_args(argv) with --in-place added, refusing args.<target> == args.<source>."""
    parser.add_argument(IN_PLACE, action="store_true", help=HELP)
    args = parser.parse_args(argv)
    tool = os.path.basename(sys._getframe(1).f_globals.get("__file__", "") or parser.prog)
    refuse(getattr(args, source, None), getattr(args, target, None), args.in_place, tool)
    return args


def pairs(argv):
    """The `--key value ...` form some Blender scripts read as a dict; --in-place stands alone. The same refusal."""
    in_place = IN_PLACE in argv
    rest = [a for a in argv if a != IN_PLACE]
    args = dict(zip(rest[0::2], rest[1::2]))
    tool = os.path.basename(sys._getframe(1).f_globals.get("__file__", "") or "tool")
    refuse(args.get("--input"), args.get("--output"), in_place, tool)
    return args
