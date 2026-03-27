{# RAG database: app user, DB, pgvector extension, optional schema. Requires postgres.vector (included). #}
{% set r = pillar.get('rag_db', {}) %}
{% set dbuser = r.get('user', 'rag_user') %}
{% set dbname = r.get('database', 'rag') %}
{% set dbpass = r.get('password', 'changeme') %}
{% set esc_pass = dbpass | replace("'", "''") %}

include:
  - postgres.vector

rag_db_role:
  cmd.run:
    - name: sudo -u postgres psql -v ON_ERROR_STOP=1 -d postgres -c "CREATE ROLE \"{{ dbuser }}\" LOGIN PASSWORD '{{ esc_pass }}';"
    - unless: sudo -u postgres psql -d postgres -tAc "SELECT 1 FROM pg_roles WHERE rolname='{{ dbuser }}'" | grep -q 1
    - require:
      - service: postgresql_service

rag_db_create:
  cmd.run:
    - name: sudo -u postgres psql -v ON_ERROR_STOP=1 -d postgres -c "CREATE DATABASE \"{{ dbname }}\" OWNER \"{{ dbuser }}\";"
    - unless: sudo -u postgres psql -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='{{ dbname }}'" | grep -q 1
    - require:
      - cmd: rag_db_role

rag_db_vector_ext:
  cmd.run:
    - name: sudo -u postgres psql -v ON_ERROR_STOP=1 -d "{{ dbname }}" -c "CREATE EXTENSION IF NOT EXISTS vector;"
    - unless: sudo -u postgres psql -d "{{ dbname }}" -tAc "SELECT 1 FROM pg_extension WHERE extname='vector'" | grep -q 1
    - require:
      - cmd: rag_db_create

rag_schema_sql:
  file.managed:
    - name: /var/lib/postgresql/rag_schema_applied.sql
    - source: salt://rag_db/files/rag_schema.sql.jinja
    - template: jinja
    - user: postgres
    - group: postgres
    - mode: '0600'
    - require:
      - cmd: rag_db_vector_ext

rag_schema_apply:
  cmd.run:
    - name: sudo -u postgres psql -v ON_ERROR_STOP=1 -d "{{ dbname }}" -f /var/lib/postgresql/rag_schema_applied.sql
    - require:
      - file: rag_schema_sql
