# DevOps Lab: 7 Days to Die Server

## Goal

Learn the fundamentals of DevOps while having fun, by building and running
a 7 Days to Die dedicated server step by step (4 friends, local network).

## Environment

| Item | Value |
| --- | --- |
| Host machine | Dell G15, Ryzen 5, 32 GB DDR4 (exported OVA to MSI Gaming laptop, Intel i7 8th gen, 24 GB DDR4) |
| Hypervisor | VirtualBox |
| Guest OS | Ubuntu Server 24.04 LTS |
| vCPU / RAM / Disk | 4 / 8 GB / 40 GB |
| Network | Bridged mode, DHCP reservation planned on the router |
| Hostname | 7days-lnx-101 |
| Admin user | wala (sudo) |
| Service user | 7days (no password, no sudo) |
| IP address | 192.168.1.115 |
| Game | 7 Days to Die dedicated server (Steam app ID xxxxx) |

The server is reachable on the local network only (no port forwarding yet).

## Architecture

* `wel`: administrator account, the only one allowed to use `sudo`.
* `7days`: service account that runs the game server (least privilege).
* SteamCMD installs and updates the game.
* A systemd service starts the server at boot and restarts it after a crash.
* The server console is reachable through Telnet on 127.0.0.1:8081.
This port is never opened in the firewall.

## Setup summary

1. Create the VM, install Ubuntu Server with OpenSSH, snapshot.
2. Create the service user: `sudo useradd -m 7days`
3. Install SteamCMD, then download the server (~12 GB):
```
/usr/games/steamcmd +force_install_dir /home/7days/server \
  +login anonymous +app_update 294420 +quit

```


4. Edit `serverconfig.xml` (name, password, 4 players, not listed),
then validate it: `sudo -u 7days xmllint --noout /home/7days/server/serverconfig.xml`
5. Firewall: allow SSH first, then `26900/tcp` and `26900:26903/udp`, then enable.
6. Install the systemd service (see `systemd/7daystodie.service`):
```
sudo systemctl daemon-reload
sudo systemctl enable --now 7daystodie

```


7. Become admin from the server console (`telnet 127.0.0.1 8081`):
`lp` to list players, then `admin add <player id> 0`.

## Test results

* Service restart: OK.
* Full VM reboot: the service starts by itself.
* Resources with 1 player on Navezgane: about 2.4 GB RAM, server FPS around 20.
* First real 2-player gameplay session: completed with no lag.
* VM exported as OVA and transferred to an older MSI gaming laptop (Intel i7 8th gen, 24 GB DDR4).

## Progress

* [x] Create the VM and install Ubuntu Server with SSH
* [x] Dedicated service user
* [x] SteamCMD and 7DTD server installed
* [x] Configuration validated with xmllint
* [x] Firewall (ufw)
* [x] systemd service, tested with a reboot
* [x] Admin rights through the server console
* [X] DHCP reservation on the router
* [x] Export VM as OVA to MSI gaming laptop (i7 8th gen, 24 GB DDR4)
* [ ] Backup script + cron + rotation
* [ ] Fail2ban and SSH keys
* [ ] Update script
* [ ] Ansible
* [ ] Docker
* [ ] Monitoring (Grafana)

## Log: December 6, 2026

**Done**

* World reset while keeping the configuration: stopped the service, archived `Saves`, deleted the save game folder, and restarted (fresh game on day 1).
* Reverted to the original `SandboxCode` (Adventurer) for a vanilla playthrough.
* Wrote two guides for a non-technical user: starting and stopping the server over SSH, and administration with F1 console commands.
* Granted admin rights to a second player using `admin add`.
* First real 2-player gameplay session, with no lag.
* Exported the VirtualBox VM as an OVA and moved it to an older MSI gaming laptop (Intel i7 8th gen, 24 GB DDR4).

**Lessons Learned**

* `su - 7days` fails because the service account has no password. Use `sudo -u 7days` from `wel` instead.
* Wildcard (`*`) expansion happens in the current shell before `sudo`: to inspect a private directory, use `sudo -u 7days sh -c '...'`.
* `find` prints a working-directory error when switching users from a private folder. `cd` into `/` before running the command.
* `systemctl status` opens a pager (`less`): use `--no-pager` or press `q`.
* The `lpi` command does not exist on my version; `lp` works.
* `shutdown` in the console stops the game server: avoid it.
* A Sandbox Code overrides the legacy difficulty options in the config file.

**Next Steps**

* [ ] Automated backups
* [ ] Monitoring
* [ ] Security (SSH keys, fail2ban) before exposing to the internet

## Lessons learned

### Issue 1: Git push rejected (GH007, private email)

**Symptom:** `remote: error: GH007: Your push would publish a private email address.`

**Cause:** "Keep my email addresses private" is enabled on GitHub, but Git used my real email.

**Fix:** use the noreply address and rewrite the commit.

```
git config --global user.email "ID+USERNAME@users.noreply.github.com"
git commit --amend --reset-author --no-edit
git push

```

**Learned:** every commit stores an author email, and `git config` only affects future commits.

### Issue 2: SteamCMD error `0x202`, "Missing configuration"

**Symptom:** `Error! App '294420' state is 0x202 after update job.`, with
`Update state (0x0) unknown, progress: 0.00 (0 / 0)`.

**Cause:** not enough disk space. Ubuntu Server's installer created a 19 GB
LVM volume on a 40 GB disk, and the rest was unallocated.

**Fix:** check with `df -h` and `sudo vgs`, take a snapshot, then extend the volume:

```
sudo lvextend -r -l +100%FREE /dev/ubuntu-vg/ubuntu-lv

```

**Learned:** a cryptic error code can hide a capacity problem. Check the
basics first (disk space, permissions), and the size of a virtual disk is not
always the size of its filesystem.

### Issue 3: `sudo` does not work for the service user

**Symptom:** `sudo: 3 incorrect password attempts` as user `7days`.

**Cause:** by design, `7days` has no password and no sudo rights, so a
compromised game server cannot modify the system.

**Fix:** administration is done as `wel`. To run one command as the service
user: `sudo -u 7days <command>`.

### Issue 4: `xmllint` cannot open the config file

**Symptom:** `failed to load external entity "/home/7days/server/serverconfig.xml"`

**Cause:** home directories are private by default on Ubuntu, so `wel` cannot read `/home/7days`.

**Fix:** `sudo -u 7days xmllint --noout /home/7days/server/serverconfig.xml`.
I did not use `chmod 777`, which would break the least privilege principle.

## Security notes

* `serverconfig.xml` contains the server password and is excluded from Git.
* The Telnet port (8081) and the web dashboard are never exposed.
* Before any port forwarding: strong password, firewall enabled, only the game ports redirected.

## Credits

Installation inspired by [https://pimylifeup.com/7-days-to-die-server-linux/](https://pimylifeup.com/7-days-to-die-server-linux/)
Changes: dedicated service account paths, `TimeoutStartSec`/`TimeoutStopSec`
added to the unit file, typo fixed in the description.
