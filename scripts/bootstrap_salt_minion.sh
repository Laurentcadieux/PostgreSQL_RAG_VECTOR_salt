#!/usr/bin/env bash
#
# Install Salt minion (onedir) on Ubuntu, point at the Salt master, and set grains for this repo's top.sls.
# Run on Ubuntu minions as root: sudo bash bootstrap_salt_minion.sh
#
# Environment (optional):
#   SALT_MASTER   default: Sherpa_Salt_master
#   SALT_ROLES    default: postgres-vector,rag-db  (comma-separated, no spaces)
#   MINION_ID     default: hostname -f
#
set -euo pipefail

SALT_MASTER="${SALT_MASTER:-Sherpa_Salt_master}"
SALT_ROLES="${SALT_ROLES:-postgres-vector,rag-db}"
MINION_ID="${MINION_ID:-$(hostname -f)}"

export DEBIAN_FRONTEND=noninteractive

if [[ "${EUID:-0}" -ne 0 ]]; then
  echo "Run as root (sudo)." >&2
  exit 1
fi

echo "[1/5] Installing Salt Project APT repository..."
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.broadcom.com/artifactory/api/security/keypair/SaltProjectKey/public \
  | gpg --dearmor -o /etc/apt/keyrings/salt-archive-keyring.pgp
curl -fsSL https://github.com/saltstack/salt-install-guide/releases/latest/download/salt.sources \
  -o /etc/apt/sources.list.d/salt.sources

apt-get update -y
apt-get install -y salt-minion

echo "[2/5] Configuring minion master -> ${SALT_MASTER}"
install -d -m 0755 /etc/salt/minion.d
cat > /etc/salt/minion.d/master.conf <<EOF
master: ${SALT_MASTER}
EOF

cat > /etc/salt/minion.d/id.conf <<EOF
id: ${MINION_ID}
EOF

cat > /etc/salt/minion.d/grains.conf <<EOF
grains:
  salt_roles: ${SALT_ROLES}
EOF

echo "[3/5] Enabling salt-minion..."
systemctl enable salt-minion
systemctl restart salt-minion

echo "[4/5] Minion fingerprint (verify on master if needed):"
salt-call --local key.finger || true

echo "[5/5] Done."
echo ""
echo "On ${SALT_MASTER}, accept this minion key, then run highstate, for example:"
echo "  salt-key -L"
echo "  salt-key -a ${MINION_ID}"
echo "  salt '${MINION_ID}' state.apply"
echo ""
echo "Ensure DNS or /etc/hosts resolves '${SALT_MASTER}' from this host."
