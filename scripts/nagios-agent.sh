#!/bin/bash
# ============================================================
# Nagios NRPE Agent - CentOS Stream 9
# Runs on: db01, mc01, rmq01, app01
# Allows Nagios server (192.168.56.21) to run remote checks
# ============================================================

set -e
echo ">>> [Nagios NRPE Agent] Installing on $(hostname)..."

NRPE_VER="4.1.0"
PLUGINS_VER="2.4.6"
NAGIOS_SERVER="192.168.56.21"

# ── 1. Install dependencies ─────────────────────────────────
dnf install -y gcc openssl-devel make wget epel-release -q

# ── 2. Download and compile NRPE ────────────────────────────
cd /tmp
wget -q "https://github.com/NagiosEnterprises/nrpe/releases/download/nrpe-${NRPE_VER}/nrpe-${NRPE_VER}.tar.gz"
tar xzf nrpe-${NRPE_VER}.tar.gz
cd nrpe-${NRPE_VER}

./configure --enable-command-args > /dev/null
make all > /dev/null
make install-groups-users > /dev/null
make install > /dev/null
make install-config > /dev/null
make install-init > /dev/null

# ── 3. Install Nagios plugins ────────────────────────────────
cd /tmp
wget -q "https://github.com/nagios-plugins/nagios-plugins/releases/download/release-${PLUGINS_VER}/nagios-plugins-${PLUGINS_VER}.tar.gz"
tar xzf nagios-plugins-${PLUGINS_VER}.tar.gz
cd nagios-plugins-${PLUGINS_VER}

./configure --with-nagios-user=nagios --with-nagios-group=nagios > /dev/null
make > /dev/null
make install > /dev/null

# ── 4. Configure NRPE ────────────────────────────────────────
sed -i "s/allowed_hosts=127.0.0.1,::1/allowed_hosts=127.0.0.1,::1,${NAGIOS_SERVER}/" \
  /usr/local/nagios/etc/nrpe.cfg

# ── 5. Add check commands to nrpe.cfg ────────────────────────
cat >> /usr/local/nagios/etc/nrpe.cfg <<'NRPECFG'

# Custom check commands
command[check_load]=/usr/local/nagios/libexec/check_load -w 15,10,5 -c 30,25,20
command[check_disk]=/usr/local/nagios/libexec/check_disk -w 20% -c 10% -p /
command[check_mem]=/usr/local/nagios/libexec/check_mem -w 20 -c 10
command[check_zombie_procs]=/usr/local/nagios/libexec/check_procs -w 5 -c 10 -s Z
command[check_total_procs]=/usr/local/nagios/libexec/check_procs -w 150 -c 200
NRPECFG

# ── 6. Firewall ──────────────────────────────────────────────
# firewall-cmd --permanent --add-port=5666/tcp 2>/dev/null || true
# firewall-cmd --reload 2>/dev/null || true

# ── 7. Start NRPE ────────────────────────────────────────────
systemctl enable --now nrpe

echo ">>> [Nagios NRPE Agent] Done on $(hostname) → accepting from ${NAGIOS_SERVER}"
