#!/bin/bash
#Update OS with latest patches , Set EPEL Repository and 
echo "Install RabbitMQ"
#dnf update -y
dnf install epel-release -y
dnf install wget -y
cd tmp
dnf -y install centos-release-rabbitmq-38
dnf --enablerepo=centos-rabbitmq-38 -y install rabbitmq-server
systemctl enable --now rabbitmq-server
#Setup access to user test and make it admin
sh -c 'echo "[{rabbit, [{loopback_users, []}]}]." > /etc/rabbitmq/rabbitmq.config'
rabbitmqctl add_user test test
rabbitmqctl set_user_tags test administrator
systemctl restart rabbitmq-server
echo "RabbitMQ installed"