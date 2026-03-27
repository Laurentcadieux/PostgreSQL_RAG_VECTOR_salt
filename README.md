# PostgreSQL (pgvector) and RAG database — Salt states

This repository holds Salt states for **Ubuntu** minions managed by **`Sherpa_Salt_master`**:

1. **`postgres.vector`** — PostgreSQL from the [PGDG](https://wiki.postgresql.org/wiki/Apt) APT repo plus **`pgvector`** (same major version as PostgreSQL).
2. **`rag_db`** — Application database user, database, `vector` extension, and a starter **`rag`** schema (`documents` + `chunks` with an embedding column).

The RAG state **includes** the vector PostgreSQL state so you can apply only `rag_db` when you want the full stack.

## Repository layout

| Path | Purpose |
|------|---------|
| `salt/top.sls` | Highstate targeting via grain `salt_roles` |
| `salt/postgres/vector/` | PostgreSQL + pgvector packages and service |
| `salt/rag_db/` | RAG DB user, DB, extension, and schema SQL (Jinja) |
| `pillar/` | Pillar examples and `top.sls` (copy to master) |
| `scripts/bootstrap_salt_minion.sh` | Ubuntu: install `salt-minion` and point it at the master |

## Salt master (`Sherpa_Salt_master`)

1. Copy (or GitFS) this repo’s `salt/` tree to `/srv/salt/` on the master.
2. Copy `pillar/` to `/srv/pillar/` and edit `pillar/rag.sls` on the master: set `rag_db.password` and `embedding_dimensions` to match your embedding model. The repo ships placeholders; do **not** commit real passwords back to Git.
3. Run `salt '*' saltutil.refresh_pillar` after pillar changes.

### Targeting (grain `salt_roles`)

`bootstrap_salt_minion.sh` sets a comma-separated grain, for example:

- `postgres-vector` — only PostgreSQL + pgvector.
- `rag-db` — `rag_db` state (which already includes `postgres.vector`).

Example: vector-only minion:

```bash
sudo salt-call grains.setval salt_roles postgres-vector
```

RAG stack:

```bash
sudo salt-call grains.setval salt_roles postgres-vector,rag-db
```

### Accept minion keys

On the master:

```bash
salt-key -L
salt-key -a <minion-id>
```

### Apply states

```bash
salt '<minion-id>' state.apply
# or
salt '<minion-id>' state.apply postgres.vector
salt '<minion-id>' state.apply rag_db
```

## Minion bootstrap (Ubuntu)

On each Ubuntu minion:

```bash
chmod +x scripts/bootstrap_salt_minion.sh
sudo SALT_MASTER=Sherpa_Salt_master SALT_ROLES=postgres-vector,rag-db bash scripts/bootstrap_salt_minion.sh
```

The script installs the [Salt Project DEB repo](https://docs.saltproject.io/salt/install-guide/en/latest/topics/install-by-operating-system/linux-deb.html), installs `salt-minion`, writes `master: Sherpa_Salt_master`, sets `salt_roles`, and restarts the minion.

Ensure the minion can resolve **`Sherpa_Salt_master`** (DNS or `/etc/hosts`).

## Pillar reference

| Key | Meaning |
|-----|---------|
| `postgres.version` | PostgreSQL major version (default `16`). |
| `postgres.pgdg_codename` | Optional override for PGDG repo (e.g. `jammy`) if `oscodename` is wrong. |
| `rag_db.user` / `rag_db.database` | RAG role and database name. |
| `rag_db.password` | Login password for `rag_db.user` (keep in private pillar / Vault). |
| `rag_db.embedding_dimensions` | `vector(n)` size; must match your embedding model (e.g. `1536`). |

## RAG schema

After highstate, tables live under schema **`rag`**:

- **`rag.documents`** — `id`, optional `source_uri`, `title`, `metadata`, `created_at`.
- **`rag.chunks`** — `content`, **`embedding vector(n)`**, FK to `documents`, `chunk_index`, `metadata`.

Add **HNSW** or **IVFFlat** indexes after you have representative data; dimensions must match `embedding_dimensions`.

## Git

Initialize and push:

```bash
git init
git add .
git commit -m "Add Salt states for PostgreSQL pgvector and RAG database"
git remote add origin <your-remote-url>
git push -u origin main
```

Use `pillar/*-local.sls` or `pillar/secrets.sls` (see `.gitignore`) if you prefer secrets outside the main `rag.sls` file.

## Security notes

- Restrict who can read `/srv/pillar/rag.sls` on the master.
- For production, tune `pg_hba.conf`, TLS, firewall, and backups outside these baseline states.
