#!/bin/bash
# ============================================================
# Nagios NRPE Agent - Ubuntu 22.04
# Runs on: web01 (192.168.56.11)
# Allows Nagios server (192.168.56.21) to run remote checks
# ============================================================

set -e
echo ">>> [Nagios NRPE Agent Ubuntu] Installing on $(hostname)..."

NAGIOS_SERVER="192.168.56.21"

# ── 1. Install NRPE and plugins via apt ──────────────────────
apt-get update -q
apt-get install -y nagios-nrpe-server nagios-plugins

# ── 2. Configure allowed hosts ───────────────────────────────
sed -i "s/allowed_hosts=127.0.0.1/allowed_hosts=127.0.0.1,${NAGIOS_SERVER}/" \
  /etc/nagios/nrpe.cfg

# ── 3. Add check commands ────────────────────────────────────
cat >> /etc/nagios/nrpe.cfg <<'NRPECFG'

# Custom check commands
command[check_load]=/usr/lib/nagios/plugins/check_load -w 15,10,5 -c 30,25,20
command[check_disk]=/usr/lib/nagios/plugins/check_disk -w 20% -c 10% -p /
command[check_mem]=/usr/lib/nagios/plugins/check_mem -w 20 -c 10
command[check_zombie_procs]=/usr/lib/nagios/plugins/check_procs -w 5 -c 10 -s Z
command[check_total_procs]=/usr/lib/nagios/plugins/check_procs -w 150 -c 200
NRPECFG

# ── 4. Restart NRPE ──────────────────────────────────────────
systemctl enable --now nagios-nrpe-server

echo ">>> [Nagios NRPE Agent Ubuntu] Done on $(hostname)"
