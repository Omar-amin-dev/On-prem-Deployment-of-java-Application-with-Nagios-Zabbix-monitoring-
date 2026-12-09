#!/bin/bash
#check which user am i 
echo "Running as: $(whoami)" >> /tmp/provision.log
echo "install nginx"

#update and upgrade base os and install niginx
apt update
apt upgrade -y
apt install nginx -y

#Create Nginx conf file with 
tee /etc/nginx/sites-available/vproapp > /dev/null << 'EOF'
upstream vproapp {
    server app01:8080;
}

server {
    listen 80;

    location / {
        proxy_pass http://vproapp;
    }
}
EOF

#Remove default nginx conf
rm -rf /etc/nginx/sites-enabled/default

#Create link to activate website
ln -s /etc/nginx/sites-available/vproapp /etc/nginx/sites-enabled/vproapp

#Restart Nginx
systemctl restart nginx
echo "nginx installed"