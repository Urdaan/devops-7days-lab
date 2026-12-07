# DevOps Lab: 7 Days to Die Server

> *The machine spirit of this server is appeased through documented rites,
> tested backups and the strict avoidance of `chmod 777`. Praise the Omnissiah.*

## Goal

Learn the fundamentals of DevOps while having fun, by building and running
a 7 Days to Die dedicated server step by step (up to 4 players, local network).

## Environment

| Item | Value |
| --- | --- |
| Host machine | MSI gaming laptop, Intel i7 (8th gen), 24 GB DDR4 (VM built on a Dell G15, Ryzen 5, 32 GB, then exported as OVA) |
| Hypervisor | VirtualBox |
| Guest OS | Ubuntu Server 24.04 LTS (kernel 6.8.0-155-generic) |
| vCPU / RAM / Disk | 4 / 16 GB / 40 GB (38 GB filesystem after LVM extension) |
| Network | Bridged mode, DHCP reservation on the router |
| Hostname | sdtd-lnx-101 |
| Admin user | wel (sudo) |
| Service user | 7days (no password, no sudo) |
| IP address | 192.168.1.115 |
| Game | 7 Days to Die dedicated server (Steam app ID 294420) |

The server is reachable on the local network only (no port forwarding yet).

## Architecture

* `wel`: administrator account, the only one allowed to use `sudo`.
* `7days`: service account that owns and runs the game server (least privilege).
* SteamCMD installs and updates the game.
* A systemd service manages the game server and restarts it after a crash.
  Automatic start at boot is **disabled**: the server is started by hand
  (`sudo systemctl start 7daystodie`) when we want to play.
* The server console is reachable through Telnet on `127.0.0.1:8081`.
  This port is never opened in the firewall.
* A cron job in the `7days` crontab takes backups while the game is running.

## The Machine Cult (glossary)

Linux administration is a lot like the work of the Adeptus Mechanicus:
appease the machine spirit, perform the rites in the right order, and write
everything down. For fun, here is the lab translated from Linux to
Warhammer 40,000, with the real term always next to the joke.

| In the lab | In the Imperium |
| --- | --- |
| `wel` (admin, `sudo`) | The Tech-Priest |
| `7days` (service account, no password, no sudo) | A servitor: useful, obedient, and deliberately not trusted with decisions |
| systemd unit file | A sacred rite |
| `sudo systemctl start 7daystodie` | The Rite of Awakening |
| `backup.sh` + cron | The Rite of Preservation (scheduled, naturally) |
| Restore test (`diff` says identical) | The Rite of Verification: an untested backup is only a hope |
| `ufw` firewall | The Gellar field: keeps the warp (the internet) out |
| Opening the server to the internet | Opening a warp portal: not before the Gellar field is tested |
| Netdata (monitoring) | The auspex scanner |
| Blood moon horde | A xenos swarm |
| `git commit` | Chronicling the deed |
| Lessons learned | The Codex |
| `apt upgrade` + reboot | Updating the litanies and reawakening the machine spirit |

## Repository layout

```
devops-7days-lab/
├── README.md
├── scripts/
│   └── backup.sh            # reference copy of the backup script
├── systemd/
│   └── 7daystodie.service   # systemd unit file
└── docs/                    # notes per step (to come)
```

## Setup summary

1. Create the VM, install Ubuntu Server with OpenSSH, take a snapshot.
2. Create the service user:

   ```
   sudo useradd -m 7days
   ```

3. Install SteamCMD, then download the server (about 12 GB). The disk needs
   at least 15 GB free, see Issue 2 below:

   ```
   /usr/games/steamcmd +force_install_dir /home/7days/server \
     +login anonymous +app_update 294420 +quit
   ```

4. Edit `serverconfig.xml` (name, password, 4 players, not listed), then
   validate it:

   ```
   sudo -u 7days xmllint --noout /home/7days/server/serverconfig.xml
   ```

5. Firewall: allow SSH first, then `26900/tcp` and `26900:26903/udp`, then enable.
6. Install the systemd service (see `systemd/7daystodie.service`):

   ```
   sudo systemctl daemon-reload
   sudo systemctl start 7daystodie
   ```

   Autostart at boot is optional (`sudo systemctl enable 7daystodie`). It is
   disabled in this lab so the server only runs when we play.
7. Become admin from the server console (`telnet 127.0.0.1 8081`):
   `lp` to list players, then `admin add <player id> 0`.

## Backups

* Script: `scripts/backup.sh` (on the VM: `/home/7days/scripts/backup.sh`).
* If the game server is running, it sends `saveworld` through Telnet first.
  Then it compresses the `Saves` folder with `tar` into a dated archive and
  keeps only the 20 most recent ones (rotation).
* Schedule (crontab of the `7days` user). It runs every 30 minutes, **only if
  the game server is active**, so a stopped server never fills the rotation
  with identical archives:

  ```
  */30 * * * * systemctl is-active --quiet 7daystodie && /home/7days/scripts/backup.sh >> /home/7days/backups/backup.log 2>&1
  ```

* Measurements at game day 8, 2 players, Navezgane: 39 MB raw, 15 MB
  compressed. With 20 archives that is about 300 MB.
* **Restore test passed:** extracted an archive into a temporary folder, then
  `diff -r` between the live save and the extracted copy reported no difference.
* Known limit: archives sit on the same disk as the game. Next step is a copy
  outside the VM (3-2-1 rule).
* Still to verify: the first scheduled run during the next play session.

To restore for real: stop the service, replace `Saves` with the content of
the archive, start the service.

## Test results

* Service restart: OK.
* Full VM reboot: the service started by itself (when autostart was enabled).
* Resources with 1 player on Navezgane: about 2.4 GB RAM, server FPS around 20.
* First real 2-player gameplay session (an afternoon): no lag.
* VM exported as OVA and moved to an older MSI gaming laptop.
* Backup archive created, listed and restored identically.

## Progress

* [x] Create the VM and install Ubuntu Server with SSH
* [x] Dedicated service user
* [x] SteamCMD and 7DTD server installed
* [x] Configuration validated with xmllint
* [x] Firewall (ufw)
* [x] systemd service, tested with a reboot
* [x] Admin rights through the server console
* [x] DHCP reservation on the router
* [x] Export VM as OVA to the MSI gaming laptop
* [x] System updates and reboot onto the new kernel
* [x] Game autostart disabled (manual start)
* [x] Backup script + cron + rotation
* [x] Backup restore test
* [ ] Copy backups outside the VM
* [ ] Update script (replace `ExecStartPre` in the service)
* [ ] Monitoring (Netdata first, then Prometheus + Grafana)
* [ ] Security audit (`ss -tulpn`), SSH keys, fail2ban, unattended-upgrades
* [ ] Limited account for a non-technical user (sudoers)
* [ ] Open to the internet, or use a VPN such as Tailscale
* [ ] Ansible
* [ ] Docker

## Roadmap: before exposing the server to the internet

1. Check the ISP does not use CGNAT (it would make port forwarding impossible).
2. SSH keys, then disable password login (test the key in a second session first).
3. fail2ban.
4. Strong, unique server password.
5. Limited account for the non-technical user.
6. Forward only the game ports. Never SSH (22), Telnet (8081) or the web dashboard (8080).
7. Alternative that exposes nothing: a VPN (Tailscale or WireGuard).

## Log: December 7, 2026

**Done**

* `apt update && apt upgrade`. The output reported a pending kernel upgrade
  (running 6.8.0-151, installed 6.8.0-155). Stopped the game service, took a
  VirtualBox snapshot, rebooted, and confirmed `uname -r` shows 6.8.0-155.
* Disabled the automatic start of the game server at boot.
* Wrote and tested `backup.sh`, then restored an archive to prove it works.
* Scheduled the backup with cron, guarded by `systemctl is-active`.
* Measured the real size of a save (39 MB raw, 15 MB compressed).

**Lessons learned**

* A kernel update only takes effect after a reboot. `uname -r` shows the
  running kernel. Stop the game service cleanly before rebooting.
* `needrestart` restarts services that use updated libraries and defers the
  risky ones (`systemd-logind`, `ModemManager`) until the reboot.
* `sudo su - 7days` works from `wel` because sudo grants it, unlike `su - 7days`.
* Gate a cron job with the state of the service, so it does not produce
  useless backups when the server is stopped.
* A backup you have never restored is only an assumption: always test.
* Measure before estimating: the real data gave a sizing far more useful than
  a guess.

## Log: December 6, 2026

**Done**

* World reset while keeping the configuration: stopped the service, archived
  `Saves`, deleted the save game folder, and restarted (fresh game on day 1).
* Reverted to the original `SandboxCode` (Adventurer) for a vanilla playthrough.
* Wrote two guides for a non-technical user: starting and stopping the server
  over SSH, and administration with F1 console commands.
* Granted admin rights to a second player using `admin add`.
* First real 2-player gameplay session, with no lag.
* Exported the VirtualBox VM as an OVA and moved it to an older MSI gaming
  laptop (Intel i7 8th gen, 24 GB DDR4).

**Lessons learned**

* `su - 7days` fails because the service account has no password. Use
  `sudo -u 7days` from `wel` instead.
* Wildcard (`*`) expansion happens in the current shell before `sudo`: to
  inspect a private directory, use `sudo -u 7days sh -c '...'`.
* `find` prints a working-directory error when switching users from a private
  folder. `cd /` before running the command.
* `systemctl status` opens a pager (`less`): use `--no-pager` or press `q`.
* The `lpi` command does not exist on my version; `lp` works.
* `shutdown` in the game console stops the game server: avoid it.
* A Sandbox Code overrides the legacy difficulty options in the config file.

## Lessons learned: issues

### Issue 1: Git push rejected (GH007, private email)

**Symptom:** `remote: error: GH007: Your push would publish a private email address.`

**Cause:** "Keep my email addresses private" is enabled on GitHub, but Git
used my real email.

**Fix:** use the noreply address and rewrite the commit.

```
git config --global user.email "ID+USERNAME@users.noreply.github.com"
git commit --amend --reset-author --no-edit
git push
```

**Learned:** every commit stores an author email, and `git config` only
affects future commits.

### Issue 2: SteamCMD error `0x202`, "Missing configuration"

**Symptom:** `Error! App '294420' state is 0x202 after update job.`, with
`Update state (0x0) unknown, progress: 0.00 (0 / 0)`.

**Cause:** not enough disk space. Ubuntu Server's installer created a 19 GB
LVM volume on a 40 GB disk, and the rest was unallocated.

**Fix:** check with `df -h` and `sudo vgs`, take a snapshot, then extend the
volume:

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

**Cause:** home directories are private by default on Ubuntu, so `wel` cannot
read `/home/7days`.

**Fix:** `sudo -u 7days xmllint --noout /home/7days/server/serverconfig.xml`.
I did not use `chmod 777`, which would break the least privilege principle.

### Issue 5: `ls` fails on a wildcard in a private folder

**Symptom:** `ls: cannot access '/home/7days/*.tar.gz': Permission denied`

**Cause:** the shell of `wel` expands `*` before `sudo` runs, and `wel` cannot
read `/home/7days`.

**Fix:** let the service user expand it: `sudo -u 7days sh -c 'ls -lh /home/7days/*.tar.gz'`.

## Security notes

* `serverconfig.xml` contains the server password and is excluded from Git
  (see `.gitignore`).
* The Telnet port (8081) and the web dashboard (8080) are never exposed.
* Before any port forwarding: strong password, firewall enabled, only the game
  ports redirected.
* The Sandbox Code is not a secret and can be published.

## Credits

Installation inspired by https://pimylifeup.com/7-days-to-die-server-linux/
Changes: dedicated service account paths, `TimeoutStartSec`/`TimeoutStopSec`
added to the unit file, typo fixed in the description.

Warhammer 40,000 is a trademark of Games Workshop. The references in this
README are affectionate fan jokes, not affiliated with or endorsed by them.