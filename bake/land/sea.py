"""The world's sea apart from its lakes (FEAT.54, BAKE.16): the bake's own sea mask, made from the classes it wrote.

The bake's classes have one water class for the sea and the lakes (blue 255; rivers 200), so the world's shader could not tell the
Gulf from Lake Evendim. The mask is 255 on the sea's water (the water texels, blue 230 and over, joined four ways to the edge of
the world's box through water alone: rivers are not crossed) and 0 everywhere else, lakes included.

It is a stage of the bake, never a file a person reruns: the planes stage makes it from this bake's classes.bin before its tiles
(planes_faces_stage.write_sea_mask) and again when the tiles are done, and writes sea_mask.bin with sea_mask.json's
`classes_sha256` (the client checks it at load: WorldSurface.sea_mask_current). A bake reads no sea mask a bake left."""
import collections

from bake.shared import land_codecs  # noqa: E402

WATER = land_codecs.WATER_SEA_READ


def sea_mask(classes, width, height):
    """255 on the water texels joined to the box's edge through water, 0 elsewhere."""
    water = bytearray(1 if classes[i * 4 + 2] >= WATER else 0 for i in range(width * height))
    mask = bytearray(width * height)
    queue = collections.deque()
    for x in range(width):
        for y in (0, height - 1):
            queue.append(y * width + x)
    for y in range(height):
        for x in (0, width - 1):
            queue.append(y * width + x)
    while queue:
        i = queue.popleft()
        if not water[i] or mask[i]:
            continue
        mask[i] = 255
        y, x = divmod(i, width)
        if x > 0:
            queue.append(i - 1)
        if x < width - 1:
            queue.append(i + 1)
        if y > 0:
            queue.append(i - width)
        if y < height - 1:
            queue.append(i + width)
    return mask
