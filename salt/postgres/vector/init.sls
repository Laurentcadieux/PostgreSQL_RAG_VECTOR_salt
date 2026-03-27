{# PostgreSQL + pgvector on Ubuntu (PGDG repo). Vector extension is installed cluster-wide; per-DB CREATE EXTENSION is in rag_db. #}
{% from 'postgres/vector/map.jinja' import pgdg with context %}

postgresql_pgdg_keyring:
  cmd.run:
    - name: |
        install -d -m 0755 /etc/apt/keyrings
        curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /etc/apt/keyrings/postgresql.gpg
    - creates: /etc/apt/keyrings/postgresql.gpg

postgresql_pgdg_repo:
  pkgrepo.managed:
    - name: deb [signed-by=/etc/apt/keyrings/postgresql.gpg] http://apt.postgresql.org/pub/repos/apt {{ pgdg.codename }}-pgdg main
    - file: /etc/apt/sources.list.d/pgdg.list
    - require:
      - cmd: postgresql_pgdg_keyring

postgresql_vector_packages:
  pkg.installed:
    - pkgs:
{% for pkg in pgdg.pkgs %}
      - {{ pkg }}
{% endfor %}
    - refresh: true
    - require:
      - pkgrepo: postgresql_pgdg_repo

postgresql_service:
  service.running:
    - name: {{ pgdg.service }}
    - enable: true
    - require:
      - pkg: postgresql_vector_packages
