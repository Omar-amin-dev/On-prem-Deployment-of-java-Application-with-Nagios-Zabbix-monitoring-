#!/bin/bash
#check which user am i 
echo "Running as: $(whoami)" >> /tmp/provision.log
echo "Installing MySQL/MariaDB..."

# Update OS with latest patches
#dnf update -y

# Set Repository
dnf install epel-release -y

# Install MariaDB and Git
dnf install git mariadb-server -y

# Start and enable mariadb
systemctl start mariadb
systemctl enable mariadb

# Set root password first (fresh install has no password)
mysqladmin -u root password 'admin123'

# Secure MariaDB (replaces mysql_secure_installation)
mysql -u root -padmin123 << 'EOF'
DELETE FROM mysql.user WHERE User='';
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';
FLUSH PRIVILEGES;
EOF

# Create application database and user
mysql -u root -padmin123 << 'EOF'
CREATE DATABASE IF NOT EXISTS accounts;
GRANT ALL PRIVILEGES ON accounts.* TO 'admin'@'%' IDENTIFIED BY 'admin123';
FLUSH PRIVILEGES;
EOF

# Clone project and import schema
git clone -b main https://github.com/hkhcoder/vprofile-project.git /tmp/vprofile-project || true
cd /tmp/vprofile-project
mysql -u root -padmin123 accounts < src/main/resources/db_backup.sql

# Restart mariadb
systemctl restart mariadb

echo "MariaDB setup complete"