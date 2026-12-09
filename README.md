# Vagrant On-Prem Deployment of a Java Application with Nagios & Zabbix Monitoring

![Vagrant](https://img.shields.io/badge/Vagrant-1868F2?logo=vagrant&logoColor=white)
![VirtualBox](https://img.shields.io/badge/VirtualBox-21416B?logo=virtualbox&logoColor=white)
![Nagios](https://img.shields.io/badge/Nagios-Core_4.4.14-red)
![Zabbix](https://img.shields.io/badge/Zabbix-monitoring-D40000?logo=zabbix&logoColor=white)
![Tomcat](https://img.shields.io/badge/Tomcat-F8DC75?logo=apachetomcat&logoColor=black)

A fully automated, multi-VM, on-premises deployment of a Java web application (the open-source **vProfile** sample app) built with **Vagrant**, monitored by two industry-standard tools: **Nagios Core** and **Zabbix**.

## Table of Contents
1. [Project Overview & Screenshots](#1-project-overview--screenshots)
2. [Tech Stack](#2-tech-stack)
3. [Project Workflow](#3-project-workflow)
4. [Deployment Steps](#4-deployment-steps)
5. [Troubleshooting](#5-troubleshooting)
6. [Authors](#6-authors)

---

## 1. Project Overview & Screenshots

### Objectives
- Build a realistic multi-tier production-style stack **on-premises** using Infrastructure as Code (one `Vagrantfile`, repeatable with `vagrant up`).
- Separate every tier into its own VM: web, application, database, cache and message broker.
- Monitor the whole stack with **two tools side by side** (Nagios and Zabbix) to compare plugin-based checks with agent-based monitoring.
- Practice the work of both **application support** (health checks, service availability, troubleshooting) and **DevOps** (automation, reproducibility, observability).

### The environment

| VM | Role | Service | IP address |
|----|------|---------|-----------|
| `web01` | Web / reverse proxy | Nginx | 192.168.56.11 |
| `app01` | Application server | Tomcat (vProfile) | 192.168.56.12 |
| `rmq01` | Message broker | RabbitMQ | 192.168.56.13 |
| `mc01` | Cache | Memcached | 192.168.56.14 |
| `db01` | Database | MariaDB (MySQL) | 192.168.56.15 |
| Nagios server | Monitoring | Nagios Core 4.4.14 | 192.168.56.21 |
| Zabbix server | Monitoring | Zabbix server + web UI | local VM |

### Screenshots

**1. Application running through the full stack** (browser → Nginx → Tomcat → backend services)

![vProfile application](images/vprofile-app.jpg)

**2. Nagios Core dashboard**: 6 hosts up, 33 services OK, 0 problems. Checks cover CPU load, disk, memory and ping on every VM, plus service checks: Tomcat HTTP, MySQL port 3306, Memcached port 11211, RabbitMQ management port 15672 and Nginx HTTP.

![Nagios service status](images/nagios-dashboard.jpg)

**3. Zabbix hosts view**: all five application VMs and the Zabbix server enabled, with the *Linux by Zabbix agent* template applied and agent availability (ZBX) green.

![Zabbix hosts](images/zabbix-hosts.jpg)

---

## 2. Tech Stack

| Category | Tools |
|----------|-------|
| Infrastructure as Code | Vagrant (plugins: `vagrant-hostmanager`, `vagrant-vbguest`) |
| Virtualization | Oracle VirtualBox (host-only network `192.168.56.0/24`) |
| Operating systems | CentOS Stream 9, Ubuntu 22.04 (Jammy) |
| Application | Java / Spring MVC (vProfile), built with Maven, running on Apache Tomcat |
| Web tier | Nginx (reverse proxy) |
| Data & messaging | MariaDB (MySQL-compatible), Memcached, RabbitMQ |
| Monitoring | Nagios Core 4.4.14, Zabbix (server, web UI, agents) |
| Provisioning | Bash provisioning scripts run by Vagrant |
| Host machine | Windows, PowerShell |

---

## 3. Project Workflow

### Architecture and workflow

```mermaid
flowchart LR
    U["User<br/>Browser"] -->|HTTP| W["web01<br/>Nginx<br/>192.168.56.11"]

    subgraph STACK["vProfile stack on VirtualBox + Vagrant (192.168.56.0/24)"]
        W -->|proxy| A["app01<br/>Tomcat - vProfile<br/>192.168.56.12"]
        A --> D[("db01<br/>MariaDB<br/>192.168.56.15")]
        A --> M["mc01<br/>Memcached<br/>192.168.56.14"]
        A --> R["rmq01<br/>RabbitMQ<br/>192.168.56.13"]
    end

    N["Nagios Core 4.4.14<br/>192.168.56.21"] -. host and service checks .-> W & A & D & M & R
    Z["Zabbix Server<br/>agents on all VMs"] -. metrics via agents .-> W & A & D & M & R
```

**Request flow:** the user's browser reaches **Nginx** on `web01`, which proxies to **Tomcat** on `app01`. The application then uses **MariaDB** (`db01`) for data, **Memcached** (`mc01`) for caching and **RabbitMQ** (`rmq01`) for messaging.

**Monitoring flow:** **Nagios** runs host and service checks against all five VMs, while **Zabbix** collects metrics through agents installed on each VM.

---

## 4. Deployment Steps

### Prerequisites
- Windows, Linux or macOS host with enough free RAM for 5 VMs plus the monitoring server(s)
- [VirtualBox](https://www.virtualbox.org/), [Vagrant](https://www.vagrantup.com/) and [Git](https://git-scm.com/)

### Step 1: Install the Vagrant plugins
```bash
vagrant plugin install vagrant-hostmanager
vagrant plugin install vagrant-vbguest
```

### Step 2: Clone the repository
```bash
git clone <your-repo-url>
cd <your-repo-folder>
```

### Step 3: Bring up the application stack
```bash
vagrant up
vagrant status          # all five VMs should show "running"
```
Vagrant creates the VMs, assigns the static IPs and runs the provisioning scripts for MariaDB, Memcached, RabbitMQ, Tomcat and Nginx.

### Step 4: Verify the application
Open `http://192.168.56.11` in a browser and log in with the demo account. You should see the vProfile user pages.

### Step 5: Set up Nagios Core (monitoring server `192.168.56.21`)
```bash
sudo dnf install -y epel-release
sudo dnf install -y nagios nagios-plugins-all httpd

# Web UI login
sudo htpasswd -c /etc/nagios/passwd nagiosadmin
```
Define the hosts and services in a new file, for example `/etc/nagios/objects/vprofile.cfg`, and include it from `/etc/nagios/nagios.cfg` with `cfg_file=/etc/nagios/objects/vprofile.cfg`.

Example host and service definitions:
```cfg
define host {
    use         linux-server
    host_name   db01
    address     192.168.56.15
}

define service {
    use                  generic-service
    host_name            db01
    service_description  MySQL Port
    check_command        check_tcp!3306
}
```
Repeat for the other VMs with the matching checks: Tomcat HTTP on `app01`, Memcached port `11211` on `mc01`, RabbitMQ management port `15672` on `rmq01`, HTTP on `web01`, and `ping`, `CPU Load`, `Disk Usage` and `Memory Usage` on every host.

> CPU, disk and memory need a remote check method on each VM (for example NRPE). Use the one that fits your setup.

Validate, then start the services:
```bash
sudo nagios -v /etc/nagios/nagios.cfg
sudo systemctl enable --now nagios httpd
```
Open `http://192.168.56.21/nagios/` and log in as `nagiosadmin`.

### Step 6: Set up Zabbix
On the Zabbix server VM:
```bash
# Install the official Zabbix repository for your OS and Zabbix version first, then:
sudo dnf install -y zabbix-server-mysql zabbix-web-mysql zabbix-apache-conf zabbix-sql-scripts zabbix-agent
```
1. Create the Zabbix database and user, then import the schema that ships in `zabbix-sql-scripts`.
2. Set `DBPassword` in `/etc/zabbix/zabbix_server.conf`.
3. Start the services:
   ```bash
   sudo systemctl enable --now zabbix-server zabbix-agent httpd
   ```
4. Finish the setup wizard in the browser.

On each application VM (`web01`, `app01`, `rmq01`, `mc01`, `db01`):
```bash
sudo dnf install -y zabbix-agent        # use apt on Ubuntu
sudo sed -i 's/^Server=.*/Server=<ZABBIX_SERVER_IP>/' /etc/zabbix/zabbix_agentd.conf
sudo sed -i "s/^Hostname=.*/Hostname=$(hostname -s)/" /etc/zabbix/zabbix_agentd.conf
sudo systemctl enable --now zabbix-agent
```
In the Zabbix UI go to **Data collection → Hosts → Create host** and add each VM with:
- Interface: the VM's IP address, port `10050`
- Template: **Linux by Zabbix agent**

After a minute the **ZBX** availability icon turns green.

### Step 7: Tear down
```bash
vagrant halt        # stop the VMs
vagrant destroy -f  # delete the VMs
```

---

## 5. Troubleshooting

| # | Problem | Cause | Solution |
|---|---------|-------|----------|
| 1 | `vagrant up` stalls at *Waiting for machine to boot* when using a bridged adapter | The VM never gets a DHCP lease on the chosen bridge interface | Use a host-only `private_network` with a static IP, or pick the correct bridge interface in the Vagrantfile |
| 2 | Guest Additions version mismatch warnings or failed shared folders | VirtualBox Guest Additions in the box differ from the host VirtualBox version | Install `vagrant-vbguest`, then run `vagrant vbguest --do install <vm>` and `vagrant reload <vm>` |
| 3 | VMs cannot reach each other by hostname | Hosts file entries are missing | Install `vagrant-hostmanager` and run `vagrant hostmanager` |
| 4 | Zabbix install fails with conflicting package versions (Zabbix 6 vs 7) | The EPEL repository also ships Zabbix packages | Add `excludepkgs=zabbix*` to `/etc/yum.repos.d/epel.repo`, run `sudo dnf clean all`, then install from the official Zabbix repo |
| 5 | A service starts but is unreachable or fails on CentOS | SELinux is blocking it | Read the denial with `sudo ausearch -m avc -ts recent`, then fix it with the right SELinux boolean or file context (for example `restorecon -Rv <path>`). Do not disable SELinux |
| 6 | Nagios will not start or reload | Syntax error in the object configuration | Run `sudo nagios -v /etc/nagios/nagios.cfg`; it prints the file and line of the error. Common causes are an undefined host, command or template, or a missing `cfg_file` entry |
| 7 | A Nagios check shows `UNKNOWN` or `CRITICAL` | Missing plugin, wrong port or a blocked firewall | Run the plugin by hand from the Nagios server, for example `/usr/lib64/nagios/plugins/check_tcp -H 192.168.56.15 -p 3306`, and install `nagios-plugins-all` if the plugin is missing |
| 8 | Zabbix host shows the **ZBX** icon in red or grey | Agent not running, wrong `Server=` value or port 10050 blocked | Check `systemctl status zabbix-agent`, confirm `Server=` in the agent config, and open the port: `sudo firewall-cmd --add-port=10050/tcp --permanent && sudo firewall-cmd --reload` |
| 9 | Provisioning scripts fail on a second `vagrant provision` | Scripts are not idempotent | Guard each step, for example `CREATE DATABASE IF NOT EXISTS`, `\|\| true` after `git clone`, and check for existing packages before installing |

---

## 6. Authors

| Name | Role | Contribution |
|------|------|--------------|
| **Omar Mohamed Amin Youssef** | DevOps and Application Support Engineer | Designed and built the Vagrant environment, deployed the application stack, set up Nagios and Zabbix monitoring, and wrote the documentation |

Contact: omarmohamedamin0793@gmail.com

**Acknowledgments:** the application used here is the open-source **vProfile** sample project by HKH Infotech.
