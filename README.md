# devops-minecraft-lab
Learning DevOps by building a Minecraft server
# DevOps Lab: Minecraft Server

## Goal
Learn the fundamentals of DevOps while having fun, by building and
running a Minecraft server step by step.

## Environment

| Item | Value |
|---|---|
| Host machine | Dell G15, Ryzen 5 5600U, 32 GB DDR4 |
| Hypervisor | VirtualBox |
| Guest OS | Ubuntu Server 24.04 LTS (upgrade to 26.04 planned later) |
| vCPU | 4 |
| RAM | 8 GB |
| Disk | 40 GB |
| Network | Bridged mode (local network) |
| Hostname | minecraft-lnx-101 |
| User | wel |
| IP address | 192.168.1.115 (DHCP) |

## Step 1: Create the Ubuntu server in VirtualBox

- Downloaded Ubuntu Server 24.04 LTS. I'm starting with this version and
  will practice upgrading to 26.04 later.
- Created the VM with the specs above.
- Network adapter set to bridged mode so the VM is reachable from my LAN.
- OpenSSH server enabled during installation, so I can work from my own
  terminal instead of the VirtualBox window.

## Network

- Current IP: `192.168.1.115`, assigned by the router's DHCP.
- TODO: create a DHCP reservation on the router (MAC address → 192.168.1.115)
  so the IP never changes.

## Progress

- [x] Create the VM
- [x] Install Ubuntu Server with SSH
- [x] DHCP reservation on the router
- [ ] Install Java and Paper, first launch
- [ ] systemd service
- [ ] Backup script + cron
- [ ] Firewall (ufw) and fail2ban
- [ ] Ansible
- [ ] Docker
- [ ] Monitoring (Grafana)

## Lessons learned
(Add a few lines after each step: what worked, what broke, how I fixed it.)