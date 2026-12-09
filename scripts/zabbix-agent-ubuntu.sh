#!/bin/bash
# ============================================================
# Zabbix Agent - Ubuntu 22.04 (Jammy)
# Runs on: web01 (192.168.56.11)
# Reports to Zabbix Server: 192.168.56.20
# ============================================================

set -e
echo ">>> [Zabbix Agent Ubuntu] Installing on $(hostname)..."

ZABBIX_SERVER="192.168.56.20"
HOSTNAME=$(hostname)

# ── 1. Add Zabbix repo ──────────────────────────────────────
wget -q https://repo.zabbix.com/zabbix/7.0/ubuntu/pool/main/z/zabbix-release/zabbix-release_7.0-1+ubuntu22.04_all.deb
dpkg -i zabbix-release_7.0-1+ubuntu22.04_all.deb
apt-get update -q

# ── 2. Install agent ────────────────────────────────────────
apt-get install -y zabbix-agent

# ── 3. Configure agent ──────────────────────────────────────
sed -i "s/Server=127.0.0.1/Server=${ZABBIX_SERVER}/" /etc/zabbix/zabbix_agentd.conf
sed -i "s/ServerActive=127.0.0.1/ServerActive=${ZABBIX_SERVER}/" /etc/zabbix/zabbix_agentd.conf
sed -i "s/Hostname=Zabbix server/Hostname=${HOSTNAME}/" /etc/zabbix/zabbix_agentd.conf

# ── 4. Start agent ──────────────────────────────────────────
systemctl enable --now zabbix-agent

echo ">>> [Zabbix Agent Ubuntu] Done on $(hostname) → reporting to ${ZABBIX_SERVER}"
