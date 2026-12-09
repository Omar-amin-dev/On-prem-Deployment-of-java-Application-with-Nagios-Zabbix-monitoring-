#!/bin/bash
#check which user am i 
echo "Running as: $(whoami)" >> /tmp/provision.log
echo " install memcached"

#update and install dependencies
#dnf update -y
dnf install epel-release -y
dnf install memcached -y

#start and enable and check status the service
systemctl start memcached
systemctl enable memcached
systemctl status memcached

#allow external connections
sed -i 's/127.0.0.1/0.0.0.0/g' /etc/sysconfig/memcached

#restart service after enable memcached service
systemctl restart memcached
echo "memcached installed"