Vagrant.configure("2") do |config|
  config.hostmanager.enabled = true
  config.hostmanager.manage_host = true

  ### DB vm ####
  config.vm.define "db01" do |db01|
    db01.vm.box = "eurolinux-vagrant/centos-stream-9"
    db01.vm.box_version = "9.0.43"
    db01.vm.hostname = "db01"
    db01.vm.network "private_network", ip: "192.168.56.15"
    db01.vm.provider "virtualbox" do |vb|
      vb.memory = "2048"
    end
    db01.vbguest.auto_update = false
    db01.vm.provision "shell", path: "scripts/MYSQL.sh", privileged: true
    db01.vm.provision "shell", path: "scripts/zabbix-agent.sh", privileged: true
    db01.vm.provision "shell", path: "scripts/nagios-agent.sh", privileged: true
  end

  ### Memcache vm ####
  config.vm.define "mc01" do |mc01|
    mc01.vm.box = "eurolinux-vagrant/centos-stream-9"
    mc01.vm.box_version = "9.0.43"
    mc01.vm.hostname = "mc01"
    mc01.vm.network "private_network", ip: "192.168.56.14"
    mc01.vm.provider "virtualbox" do |vb|
      vb.memory = "1024"
    end
    mc01.vbguest.auto_update = false
    mc01.vm.provision "shell", path: "scripts/memcached.sh", privileged: true
    mc01.vm.provision "shell", path: "scripts/zabbix-agent.sh", privileged: true
    mc01.vm.provision "shell", path: "scripts/nagios-agent.sh", privileged: true
  end

  ### RabbitMQ vm ####
  config.vm.define "rmq01" do |rmq01|
    rmq01.vm.box = "eurolinux-vagrant/centos-stream-9"
    rmq01.vm.box_version = "9.0.43"
    rmq01.vm.hostname = "rmq01"
    rmq01.vm.network "private_network", ip: "192.168.56.13"
    rmq01.vm.provider "virtualbox" do |vb|
      vb.memory = "1024"
    end
    rmq01.vbguest.auto_update = false
    rmq01.vm.provision "shell", path: "scripts/rabbitmq.sh", privileged: true
    rmq01.vm.provision "shell", path: "scripts/zabbix-agent.sh", privileged: true
    rmq01.vm.provision "shell", path: "scripts/nagios-agent.sh", privileged: true
  end

  ### Tomcat vm ###
  config.vm.define "app01" do |app01|
    app01.vm.box = "eurolinux-vagrant/centos-stream-9"
    app01.vm.box_version = "9.0.43"
    app01.vm.hostname = "app01"
    app01.vm.network "private_network", ip: "192.168.56.12"
    app01.vm.provider "virtualbox" do |vb|
      vb.memory = "6144"
    end
    app01.vbguest.auto_update = false
    app01.vm.provision "shell", path: "scripts/tomcat.sh", privileged: true
    app01.vm.provision "shell", path: "scripts/zabbix-agent.sh", privileged: true
    app01.vm.provision "shell", path: "scripts/nagios-agent.sh", privileged: true
  end

  ### Nginx VM ###
  config.vm.define "web01" do |web01|
    web01.vm.box = "ubuntu/jammy64"
    web01.vm.hostname = "web01"
    web01.vm.network "private_network", ip: "192.168.56.11"
    web01.vm.provider "virtualbox" do |vb|
      vb.gui = true
      vb.memory = "1024"
    end
    web01.vbguest.auto_update = false
    web01.vm.provision "shell", path: "scripts/nginx.sh", privileged: true
    web01.vm.provision "shell", path: "scripts/zabbix-agent-ubuntu.sh", privileged: true
    web01.vm.provision "shell", path: "scripts/nagios-agent-ubuntu.sh", privileged: true
  end

  ### Zabbix Server VM ###
  config.vm.define "zabbix01" do |zabbix01|
    zabbix01.vm.box = "eurolinux-vagrant/centos-stream-9"
    zabbix01.vm.box_version = "9.0.43"
    zabbix01.vm.hostname = "zabbix01"
    zabbix01.vm.network "private_network", ip: "192.168.56.20"
    zabbix01.vm.provider "virtualbox" do |vb|
      vb.memory = "2048"
      vb.cpus = 2
    end
    zabbix01.vbguest.auto_update = false
    zabbix01.vm.provision "shell", path: "scripts/zabbix-server.sh", privileged: true
  end

  ### Nagios Server VM ###
  config.vm.define "nagios01" do |nagios01|
    nagios01.vm.box = "eurolinux-vagrant/centos-stream-9"
    nagios01.vm.box_version = "9.0.43"
    nagios01.vm.hostname = "nagios01"
    nagios01.vm.network "private_network", ip: "192.168.56.21"
    nagios01.vm.provider "virtualbox" do |vb|
      vb.memory = "2048"
      vb.cpus = 2
    end
    nagios01.vbguest.auto_update = false
    nagios01.vm.provision "shell", path: "scripts/nagios-server.sh", privileged: true
  end

end
