#!/bin/bash
# ============================================================
# Nagios Core Server Setup - CentOS Stream 9
# IP: 192.168.56.21
# Web UI: http://192.168.56.21/nagios
# Login: nagiosadmin / nagios123
# ============================================================

set -e
echo ">>> [Nagios Server] Starting installation..."

NAGIOS_VER="4.4.14"
PLUGINS_VER="2.4.6"
NRPE_VER="4.1.0"
NAGIOS_PASS="nagios123"

# ── 1. Install dependencies ─────────────────────────────────
dnf update -y -q
dnf install -y \
  gcc glibc glibc-common perl httpd php wget gd gd-devel \
  openssl-devel net-snmp net-snmp-utils epel-release \
  unzip make gettext autoconf net-snmp-perl

# ── 2. Create nagios user/group ─────────────────────────────
id -u nagios &>/dev/null || useradd -m -s /bin/bash nagios
getent group nagcmd &>/dev/null || groupadd nagcmd
usermod -aG nagcmd nagios
usermod -aG nagcmd apache

# ── 3. Download and compile Nagios Core ─────────────────────
echo ">>> [Nagios] Downloading Nagios Core ${NAGIOS_VER}..."
cd /tmp
wget -q "https://github.com/NagiosEnterprises/nagioscore/releases/download/nagios-${NAGIOS_VER}/nagios-${NAGIOS_VER}.tar.gz"
tar xzf nagios-${NAGIOS_VER}.tar.gz
cd nagios-${NAGIOS_VER}

./configure --with-command-group=nagcmd --with-httpd-conf=/etc/httpd/conf.d > /dev/null
make all > /dev/null
make install > /dev/null
make install-commandmode > /dev/null
make install-init > /dev/null
make install-config > /dev/null
make install-webconf > /dev/null

# ── 4. Set nagiosadmin password ─────────────────────────────
htpasswd -cb /usr/local/nagios/etc/htpasswd.users nagiosadmin ${NAGIOS_PASS}

# ── 5. Download and install Nagios Plugins ──────────────────
echo ">>> [Nagios] Installing plugins..."
cd /tmp
wget -q "https://github.com/nagios-plugins/nagios-plugins/releases/download/release-${PLUGINS_VER}/nagios-plugins-${PLUGINS_VER}.tar.gz"
tar xzf nagios-plugins-${PLUGINS_VER}.tar.gz
cd nagios-plugins-${PLUGINS_VER}

./configure --with-nagios-user=nagios --with-nagios-group=nagios --with-openssl > /dev/null
make > /dev/null
make install > /dev/null

# ── 6. Download and install NRPE plugin ─────────────────────
echo ">>> [Nagios] Installing NRPE..."
cd /tmp
wget -q "https://github.com/NagiosEnterprises/nrpe/releases/download/nrpe-${NRPE_VER}/nrpe-${NRPE_VER}.tar.gz"
tar xzf nrpe-${NRPE_VER}.tar.gz
cd nrpe-${NRPE_VER}

./configure --enable-command-args --with-nagios-user=nagios --with-nagios-group=nagios --with-ssl=/usr/bin/openssl --with-ssl-lib=/usr/lib > /dev/null
make all > /dev/null
make install-plugin > /dev/null  # installs check_nrpe only (server-side plugin)

# ── 7. Create hosts config for all VMs ──────────────────────
echo ">>> [Nagios] Creating host definitions..."
cat > /usr/local/nagios/etc/objects/vagrant_hosts.cfg <<'NAGCFG'
# ── Nagios Host Templates ────────────────────────────────────

define host {
  use                  linux-server
  host_name            web01
  alias                Nginx Web Server
  address              192.168.56.11
  max_check_attempts   3
  check_period         24x7
  notification_interval 30
  notification_period  24x7
}

define host {
  use                  linux-server
  host_name            app01
  alias                Tomcat App Server
  address              192.168.56.12
  max_check_attempts   3
  check_period         24x7
  notification_interval 30
  notification_period  24x7
}

define host {
  use                  linux-server
  host_name            rmq01
  alias                RabbitMQ Server
  address              192.168.56.13
  max_check_attempts   3
  check_period         24x7
  notification_interval 30
  notification_period  24x7
}

define host {
  use                  linux-server
  host_name            mc01
  alias                Memcached Server
  address              192.168.56.14
  max_check_attempts   3
  check_period         24x7
  notification_interval 30
  notification_period  24x7
}

define host {
  use                  linux-server
  host_name            db01
  alias                MySQL Database Server
  address              192.168.56.15
  max_check_attempts   3
  check_period         24x7
  notification_interval 30
  notification_period  24x7
}

# ── Service Checks ────────────────────────────────────────────

# Ping all hosts
define service {
  use                  generic-service
  host_name            web01,app01,rmq01,mc01,db01
  service_description  PING
  check_command        check_ping!100.0,20%!500.0,60%
}

# HTTP check on Nginx (web01)
define service {
  use                  generic-service
  host_name            web01
  service_description  HTTP
  check_command        check_http
}

# HTTP check on Tomcat (app01) port 8080
define service {
  use                  generic-service
  host_name            app01
  service_description  Tomcat HTTP
  check_command        check_http!-p 8080
}

# RabbitMQ management port 15672
define service {
  use                  generic-service
  host_name            rmq01
  service_description  RabbitMQ Management
  check_command        check_tcp!15672
}

# Memcached port 11211
define service {
  use                  generic-service
  host_name            mc01
  service_description  Memcached Port
  check_command        check_tcp!11211
}

# MySQL port 3306
define service {
  use                  generic-service
  host_name            db01
  service_description  MySQL Port
  check_command        check_tcp!3306
}

# NRPE checks (CPU/Memory/Disk) - requires nrpe-agent on each VM
define service {
  use                  generic-service
  host_name            web01,app01,rmq01,mc01,db01
  service_description  CPU Load
  check_command        check_nrpe!check_load
}

define service {
  use                  generic-service
  host_name            web01,app01,rmq01,mc01,db01
  service_description  Disk Usage
  check_command        check_nrpe!check_disk
}

define service {
  use                  generic-service
  host_name            web01,app01,rmq01,mc01,db01
  service_description  Memory Usage
  check_command        check_nrpe!check_mem
}

NAGCFG

# ── 8. Register config file in nagios.cfg ───────────────────
echo "cfg_file=/usr/local/nagios/etc/objects/vagrant_hosts.cfg" \
  >> /usr/local/nagios/etc/nagios.cfg

# ── 9. Add check_nrpe command definition ────────────────────
cat >> /usr/local/nagios/etc/objects/commands.cfg <<'CMDCFG'

# NRPE command
define command {
  command_name  check_nrpe
  command_line  $USER1$/check_nrpe -H $HOSTADDRESS$ -c $ARG1$
}
CMDCFG

# ── 10. Verify config ────────────────────────────────────────
/usr/local/nagios/bin/nagios -v /usr/local/nagios/etc/nagios.cfg

# ── 11. SELinux & firewall ───────────────────────────────────
setsebool -P httpd_can_network_connect 1 2>/dev/null || true
# firewall-cmd --permanent --add-service=http 2>/dev/null || true
# firewall-cmd --permanent --add-port=5666/tcp 2>/dev/null || true
# firewall-cmd --reload 2>/dev/null || true

# ── 12. Start services ───────────────────────────────────────
systemctl enable --now httpd nagios

echo ""
echo "============================================================"
echo " Nagios Server is READY"
echo " Web UI  : http://192.168.56.21/nagios"
echo " Username: nagiosadmin"
echo " Password: nagios123"
echo "============================================================"