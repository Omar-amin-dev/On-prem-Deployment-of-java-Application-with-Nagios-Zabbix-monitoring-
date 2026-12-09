#!/bin/bash
# ============================================================
# Zabbix Agent 7.0 - CentOS Stream 9
# Runs on: db01, mc01, rmq01, app01
# Reports to Zabbix Server: 192.168.56.20
# ============================================================

set -e
echo ">>> [Zabbix Agent] Installing on $(hostname)..."

HOSTNAME=$(hostname)
ZABBIX_SERVER="192.168.56.20"

# ── 1. Remove any existing Zabbix/EPEL repos to avoid conflicts ──
dnf remove -y epel-release epel-next-release 2>/dev/null || true
rpm -e zabbix-release 2>/dev/null || true
dnf remove -y zabbix zabbix-agent zabbix-selinux 2>/dev/null || true

# ── 2. Add official Zabbix 7.0 repo (RHEL 9) ───────────────
rpm -Uvh https://repo.zabbix.com/zabbix/7.0/rhel/9/x86_64/zabbix-release-7.0-4.el9.noarch.rpm
dnf clean all
dnf makecache

# ── 3. Install Zabbix agent 7.0 ─────────────────────────────
dnf install -y zabbix-agent

# ── 4. Verify correct version installed ─────────────────────
echo ">>> Installed version: $(zabbix_agentd --version | head -1)"

# ── 5. Configure agent ──────────────────────────────────────
sed -i "s/Server=127.0.0.1/Server=${ZABBIX_SERVER}/" /etc/zabbix/zabbix_agentd.conf
sed -i "s/ServerActive=127.0.0.1/ServerActive=${ZABBIX_SERVER}/" /etc/zabbix/zabbix_agentd.conf
sed -i "s/Hostname=Zabbix server/Hostname=${HOSTNAME}/" /etc/zabbix/zabbix_agentd.conf

# ── 6. Firewall ──────────────────────────────────────────────
# firewall-cmd --permanent --add-port=10050/tcp 2>/dev/null || true
# firewall-cmd --reload 2>/dev/null || true

# ── 7. Start agent ──────────────────────────────────────────
systemctl enable --now zabbix-agent

echo ">>> [Zabbix Agent] Done on $(hostname) → reporting to ${ZABBIX_SERVER}"