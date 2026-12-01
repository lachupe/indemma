-- FEAT.363: a map request may carry one picture of the player's 3D view, kept in R2 (binding PICTURES) as
-- pictures/<id>.webp. The column is the picture's size in bytes, 0 while none is uploaded; export shows it so that
-- tools/finds.py pull knows which pictures to fetch. The picture is deleted with its record (POST /v1/admin/done).
-- Apply with `wrangler d1 migrations apply mume3d-finds --remote`.

ALTER TABLE records ADD COLUMN picture INTEGER NOT NULL DEFAULT 0;
