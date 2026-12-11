


def room_land(surface, box, texels, width):
    """A room's texels in the coarse land `surface` (a list, read as it stands when called) and their mean: texels_of(room),
    land_at(room)."""
    def texels_of(room):
        i0, j0 = (room["x"] - box["west"]) * texels, (box["north"] - room["y"]) * texels
        return [(j0 + dj) * width + i0 + di for dj in range(texels) for di in range(texels)]

    def land_at(room):
        return sum(surface[index] for index in texels_of(room)) / (texels * texels)

    return texels_of, land_at
