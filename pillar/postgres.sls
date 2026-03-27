# Non-secret defaults. Override in pillar or per-minion as needed.

postgres:
  version: 16
  # pgdg_codename: jammy   # uncomment if grains oscodename is wrong (e.g. some containers)
