class_name SkirtMesh
extends ArrayMesh
## The soil skirt's mesh (SoilSkirt, ARCH.15) with the boxes of its stretches kept on it: one box a stretch between two of
## its points, in the mesh's own frame, which the audit reads instead of the whole mesh's box.

var boxes: Array[AABB] = []
