#!/bin/bash
# ============================================================
# Zabbix Server Setup - CentOS Stream 9
# IP: 192.168.56.20
# Web UI: http://192.168.56.20/zabbix
# Default login: Admin / zabbix
# ============================================================

set -e
echo ">>> [Zabbix Server] Starting installation..."

# ── 1. System update ────────────────────────────────────────
dnf update -y -q

# ── 2. Install Zabbix repo (RHEL 9 repo works for CentOS Stream 9) ──
rpm -Uvh https://repo.zabbix.com/zabbix/7.0/rhel/9/x86_64/zabbix-release-7.0-4.el9.noarch.rpm 2>/dev/null || true
dnf clean all
dnf makecache

# ── 3. Install Zabbix server, frontend, agent, MySQL ────────
dnf install -y \
  zabbix-server-mysql \
  zabbix-web-mysql \
  zabbix-apache-conf \
  zabbix-sql-scripts \
  zabbix-selinux-policy \
  zabbix-agent \
  mysql-server \
  httpd

# ── 4. Start MySQL ──────────────────────────────────────────
systemctl enable --now mysqld

# ── 5. Create Zabbix database and user ──────────────────────
echo ">>> [Zabbix Server] Creating database..."
mysql -uroot <<SQLEOF
CREATE DATABASE IF NOT EXISTS zabbix CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER IF NOT EXISTS 'zabbix'@'localhost' IDENTIFIED BY 'zabbix_pass';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
SQLEOF

# ── 6. Import Zabbix schema ─────────────────────────────────
echo ">>> [Zabbix Server] Importing schema (this takes ~1 min)..."
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | mysql -uzabbix -pzabbix_pass zabbix

# Disable log_bin_trust after import
mysql -uroot -e "SET GLOBAL log_bin_trust_function_creators = 0;"

# ── 7. Configure Zabbix server ──────────────────────────────
sed -i 's/# DBPassword=/DBPassword=zabbix_pass/' /etc/zabbix/zabbix_server.conf
sed -i 's/DBPassword=$/DBPassword=zabbix_pass/' /etc/zabbix/zabbix_server.conf

# ── 8. Configure Zabbix agent to monitor itself ─────────────
sed -i 's/Server=127.0.0.1/Server=192.168.56.20/' /etc/zabbix/zabbix_agentd.conf
sed -i 's/ServerActive=127.0.0.1/ServerActive=192.168.56.20/' /etc/zabbix/zabbix_agentd.conf
sed -i 's/Hostname=Zabbix server/Hostname=zabbix01/' /etc/zabbix/zabbix_agentd.conf

# ── 9. Set PHP timezone ─────────────────────────────────────
sed -i 's/# php_value date.timezone Europe\/Riga/php_value date.timezone Africa\/Cairo/' \
  /etc/httpd/conf.d/zabbix.conf

# ── 10. SELinux: allow Zabbix to connect to DB ──────────────
setsebool -P httpd_can_connect_zabbix 1 2>/dev/null || true
setsebool -P zabbix_can_network 1 2>/dev/null || true

# ── 11. Firewall ─────────────────────────────────────────────
# firewall-cmd --permanent --add-service=http 2>/dev/null || true
# firewall-cmd --permanent --add-port=10051/tcp 2>/dev/null || true
# firewall-cmd --reload 2>/dev/null || true

# ── 12. Start services ───────────────────────────────────────
systemctl enable --now zabbix-server zabbix-agent httpd php-fpm

echo ""
echo "============================================================"
echo " Zabbix Server is READY"
echo " Web UI  : http://192.168.56.20/zabbix"
echo " Username: Admin"
echo " Password: zabbix"
echo " DB Pass : zabbix_pass"
echo "============================================================"
