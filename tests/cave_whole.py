"""What stands open or in the way in a storey's rock, for the tests: the exact edge check holds the plain rock, sight lines the carved."""
from bake.cave_shell import carved, carved_mesh, mesh, step, ways
from bake.cave_shell.field import StoreyField

WHOLE = [0, 0, [], []]


def within(f, room):
    """Whether a room's middle lies in what is kept of the field: a hidden way's patch is cut to its box."""
    if f.cut_box is None:
        return True
    (x, y), (x0, y0, x1, y1) = room.centre, f.cut_box
    return x0 < x < x1 and y0 < y < y1


def broken(f, place, storey=0, seated=False):
    """[open edges, folds, [(room, rays)] seen out through carved rock, [the places where it stands across a way]]; `seated`: the ways are."""
    if not seated:
        ways.seat({storey: f}, place)
        f = StoreyField(place, storey)
    plain = step.plain_parts(f, place, storey)
    parts = carved.carve(f, plain)
    return [*(len(edges) for edges in mesh.loose_edges(f, plain)), [row for row in carved_mesh.leaks(f, plain, parts) if row[1] > step.LEAKS_MOST and within(f, place.rooms[row[0]])],
            carved_mesh.blocked(f, plain, parts)]
