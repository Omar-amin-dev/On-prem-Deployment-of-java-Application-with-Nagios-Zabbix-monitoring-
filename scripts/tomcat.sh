#!/bin/bash
#check which user am i 
echo "Running as: $(whoami)" >> /tmp/provision.log
echo "install tomcat"
#Update OS with latest patches
#dnf update -y

#Set Repository
dnf install epel-release -y

#Install Dependencies
dnf -y install java-11-openjdk java-11-openjdk-devel
dnf install git wget -y
dnf install maven -y
cd /tmp/

#Download and Tomcat Package
wget https://archive.apache.org/dist/tomcat/tomcat-9/v9.0.75/bin/apache-tomcat-9.0.75.tar.gz
tar xzvf apache-tomcat-9.0.75.tar.gz
#Add tomcat user
useradd --home-dir /usr/local/tomcat --shell /sbin/nologin tomcat

#Copy data to tomcat home dir
cp -r /tmp/apache-tomcat-9.0.75/* /usr/local/tomcat/

#Make tomcat user owner of tomcat home dir
chown -R tomcat.tomcat /usr/local/tomcat

#Create tomcat service file and Update the file with below content
tee /etc/systemd/system/tomcat.service > /dev/null << 'EOF'
[Unit]
Description=Tomcat
After=network.target

[Service]
User=tomcat
WorkingDirectory=/usr/local/tomcat
Environment=JRE_HOME=/usr/lib/jvm/jre
Environment=JAVA_HOME=/usr/lib/jvm/jre
Environment=CATALINA_HOME=/usr/local/tomcat
Environment=CATALINA_BASE=/usr/local/tomcat
ExecStart=/usr/local/tomcat/bin/catalina.sh run
ExecStop=/usr/local/tomcat/bin/shutdown.sh
SyslogIdentifier=tomcat-%i

[Install]
WantedBy=multi-user.target
EOF
#Reload systemd files
systemctl daemon-reload

#Start & Enable service
systemctl start tomcat
systemctl enable tomcat 

#####deploy code
#download source code 
git clone -b main https://github.com/hkhcoder/vprofile-project.git

#Update configuration
cd /tmp/vprofile-project
tee src/main/resources/application.properties > /dev/null << 'EOF'
#JDBC Configutation for Database Connection
jdbc.driverClassName=com.mysql.jdbc.Driver
jdbc.url=jdbc:mysql://db01:3306/accounts?useUnicode=true&characterEncoding=UTF-8&zeroDateTimeBehavior=convertToNull
jdbc.username=admin
jdbc.password=admin123

#Memcached Configuration For Active and StandBy Host
#For Active Host
memcached.active.host=mc01
memcached.active.port=11211
#For StandBy Host
memcached.standBy.host=127.0.0.1
memcached.standBy.port=11211

#RabbitMq Configuration
rabbitmq.address=rmq01
rabbitmq.port=5672
rabbitmq.username=test
rabbitmq.password=test

#Elasticsearch Configuration
elasticsearch.host=192.168.1.85
elasticsearch.port=9300
elasticsearch.cluster=vprofile
elasticsearch.node=vprofilenode
EOF

#Build code
mvn install

#Deploy artifact
systemctl stop tomcat
rm -rf /usr/local/tomcat/webapps/ROOT*
cp target/vprofile-v2.war /usr/local/tomcat/webapps/ROOT.war
systemctl start tomcat
chown tomcat.tomcat /usr/local/tomcat/webapps -R
systemctl restart tomcat

#remove unwanted packeges 
dnf remove maven -y
dnf remove $(rpm -qa |grep "java-17") -y
alternatives --set java /usr/lib/jvm/java-11-openjdk-*/bin/java
systemctl restart tomcat