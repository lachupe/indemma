#!/usr/bin/env bash
F=src/shared/world/shaders/rock_parallax.gdshaderinc
tools/verify_capture.sh tools/zz.views "$OUT/asis"
sed -i 's/return share \* (1.0 - smoothstep(0.7, 1.5, /return 0.0 * share * (1.0 - smoothstep(0.7, 1.5, /' $F; git diff --stat; tools/verify_capture.sh tools/zz.views "$OUT/none"; git checkout -q -- $F
sed -i 's/smoothstep(0.7, 1.5, /smoothstep(0.1, 0.35, /' $F; git diff --stat; tools/verify_capture.sh tools/zz.views "$OUT/early"; git checkout -q -- $F
