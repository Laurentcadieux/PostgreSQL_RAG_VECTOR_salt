# Copy this tree to the Salt master as /srv/salt/ (or gitfs root).
#
# Targeting uses grain `salt_roles` (comma-separated string), set by bootstrap or:
#   sudo salt-call grains.setval salt_roles postgres-vector,rag-db
#
# - postgres-vector  → only PostgreSQL + pgvector packages
# - rag-db             → includes postgres.vector + RAG DB (see rag_db/init.sls)

base:
  'G@salt_roles:*postgres-vector*':
    - match: compound
    - postgres.vector
  'G@salt_roles:*rag-db*':
    - match: compound
    - rag_db
