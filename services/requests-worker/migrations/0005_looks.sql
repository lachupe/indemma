CREATE TABLE looks (
  name       TEXT PRIMARY KEY,
  avatar     TEXT NOT NULL,
  install_id TEXT NOT NULL REFERENCES installs(install_id)
);
CREATE INDEX looks_install ON looks (install_id);
