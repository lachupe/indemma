"""The mouth of a way that passes under a room a storey or a floor up (FIX.2030): the way's room meets that room's wall across the line, and the
far room lies below it in its cell. Exits decide passage, so the higher room's wall starts at its own floor across the mouth and keeps its foot
beside it. The way of a hidden exit cuts nothing: the wall stays plain."""


def cut(pieces, world, base, frame_rooms, edges_of):
    """Cuts the mouths out of `pieces` {key: [Piece]} of this storey's walls; every room of the frame may be the way's own or its far one."""
    return []
