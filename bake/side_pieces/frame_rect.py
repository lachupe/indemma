from bake.inputs.rect_points import rect_of


def lattice_rect(row):
    west, south, width, height = rect_of({"rect": row}, own=False)
    x, y = west + 0.5, south + 0.5
    return x, y, x + width, y + height
