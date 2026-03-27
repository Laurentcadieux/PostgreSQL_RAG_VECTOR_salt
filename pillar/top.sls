# Copy to /srv/pillar/ on Sherpa_Salt_master.
# `rag` pillar is only merged for minions that have grain salt_roles containing rag-db.

base:
  '*':
    - postgres
  'G@salt_roles:*rag-db*':
    - match: compound
    - rag
