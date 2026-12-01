# fedora-office-monitoring

A small office of three to five employees has no dedicated IT staff and no way of knowing when something goes wrong with its computers until someone can't work. Our solution turns a single Fedora Workstation into the office's administration and monitoring hub.

The hub watches every machine and emails the owner when one goes down, is almost out of disk space, or stays above 90% CPU or memory. The owner sees graphs of all three machines in Grafana. Only the admin can log in remotely (SSH with a key), each firewall only lets in what the office needs, the hub backs up its own settings every night, and each person has their own standard account.


## Machines

All three run as VirtualBox VMs on one NAT Network (`OfficeNet2`, `10.0.60.0/24`).

| Machine | OS | Address | Role |
|---|---|---|---|
| office-admin | Fedora Workstation 45 | 10.0.60.3 | The hub: Prometheus, Alertmanager, Grafana, node_exporter, our scripts |
| client-fedora | Fedora Server 45 | 10.0.60.11 | Employee computer, node_exporter |
| client-debian | Debian 13 | 10.0.60.12 | Employee computer, node_exporter |

## Guides

Each one has a screenshot of every step, so the whole setup can be rebuilt from a blank Windows machine.

| Guide | What it sets up |
|---|---|
| [`1_INSTALL.docx`](Guides/1_INSTALL.docx) | VirtualBox, the network and the three VMs, with a screenshot of every installer screen |
| [`2_MONITORING_SETUP.docx`](Guides/2_MONITORING_SETUP.docx) | Prometheus, node_exporter and Grafana on the hub, node_exporter on both clients, and email alerts with `setup-alerts.sh` |
| [`3_SECURITY.docx`](Guides/3_SECURITY.docx) | SSH with the admin's key only and no root, and stricter firewalls on all three machines |
| [`4_BACKUP.docx`](Guides/4_BACKUP.docx) | `backup.sh`: a nightly backup of the hub's settings with a systemd timer, keeping the 7 newest, and how to restore a file |
| [`5_HEALTH_CHECK.docx`](Guides/5_HEALTH_CHECK.docx) | `health-check.sh`: disk, memory, failed services, the office's services, SSH and node_exporter on all three machines, with WARNING on problems |
| [`6_ACCOUNTS.docx`](Guides/6_ACCOUNTS.docx) | A standard owner account on the hub and one employee account per client: no sudo, private home folders |

[`COMPARISONS.docx`](COMPARISONS.docx) lists every choice we made, the alternatives we compared, and the differences between Fedora and Debian we ran into.

## Scripts

All three run on office-admin, from the repository folder.

| Script | Run it with | What it does |
|---|---|---|
| [`scripts/setup-alerts.sh`](scripts/setup-alerts.sh) | `sudo ./scripts/setup-alerts.sh` | Installs Alertmanager, adds 4 alert rules (machine down, disk, CPU, memory), asks for the email settings and sends a test alert |
| [`scripts/backup.sh`](scripts/backup.sh) | `sudo ./scripts/backup.sh` (add `daily` to back up every night) | Saves the hub's settings in one `.tar.gz` in `/var/backups/office` and keeps the 7 newest |
| [`scripts/health-check.sh`](scripts/health-check.sh) | `./scripts/health-check.sh` (no sudo) | Checks all three machines over SSH and prints one short report |



## Documentation we used

Monitoring and alerts (2_MONITORING_SETUP.docx, setup-alerts.sh):

- Alerting rules, covering the `alert:`, `expr:`, `for:` and `annotations:` fields: https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/
- PromQL, the language used in `expr:` (for example `up{job="office-nodes"} == 0` and `rate(...)`): https://prometheus.io/docs/prometheus/latest/querying/basics/
- Templates in annotations, for `{{ $labels.machine }}`: https://prometheus.io/docs/prometheus/latest/configuration/template_reference/
- What each node_exporter metric means (`node_filesystem_avail_bytes`, `node_cpu_seconds_total` and so on): https://github.com/prometheus/node_exporter
- Prometheus configuration, covering `global`, `alerting`, `rule_files`, `scrape_configs`, `static_configs` and `labels`: https://prometheus.io/docs/prometheus/latest/configuration/configuration/
- Alertmanager configuration, covering the `smtp_*` settings, `route`, `receivers` and `email_configs`: https://prometheus.io/docs/alerting/latest/configuration/
- What Alertmanager does (grouping, silences, resolved emails): https://prometheus.io/docs/alerting/latest/alertmanager/
- Google's help page for app passwords: https://support.google.com/accounts/answer/185833
- Bash heredocs (`<<'END'`), in the Bash manual: https://www.gnu.org/software/bash/manual/bash.html#Here-Documents
- YAML syntax, the format of all three files: https://yaml.org/spec/1.2.2/ (plus YouTube videos, since the spec is quite long)

Security (3_SECURITY.docx):

- `sshd_config` options, for `PermitRootLogin`, `PasswordAuthentication` and `KbdInteractiveAuthentication`, and the `Include` line that reads `sshd_config.d`: https://man.openbsd.org/sshd_config
- `sshd -t` and `sshd -T` (check the config, print the settings in use): https://man.openbsd.org/sshd
- `ssh-keygen`, used to make the admin's ed25519 key: https://man.openbsd.org/ssh-keygen
- `ssh-copy-id`, used to put the key on both clients: https://manpages.debian.org/trixie/openssh-client/ssh-copy-id.1.en.html
- SSH on Debian, where the service is called `ssh` and not `sshd`: https://wiki.debian.org/SSH
- firewalld on Fedora (zones, services, `--permanent` and `--reload`): https://docs.fedoraproject.org/en-US/quick-docs/firewalld/
- What zones are and how the default zone works (FedoraWorkstation vs public): https://firewalld.org/documentation/zone/
- `firewall-cmd` options (`--set-default-zone`, `--remove-service`, `--list-all`): https://firewalld.org/documentation/man-pages/firewall-cmd.html
- Rich rules, for allowing one port from one address only: https://firewalld.org/documentation/man-pages/firewalld.richlanguage.html

Backup (4_BACKUP.docx, backup.sh):

- What Grafana needs backed up (`grafana.ini` and `grafana.db`): https://grafana.com/docs/grafana/latest/administration/back-up-grafana/
- systemd timers, covering `OnCalendar=`, `Persistent=` and `list-timers`: https://man7.org/linux/man-pages/man5/systemd.timer.5.html
- The `OnCalendar=` format (`*-*-* 02:00:00`): https://man7.org/linux/man-pages/man7/systemd.time.7.html
- Service files, for `Type=oneshot` and `ExecStart=`: https://man7.org/linux/man-pages/man5/systemd.service.5.html
- `systemctl` on Fedora (`start`, `enable --now`, `status`, `daemon-reload`): https://docs.fedoraproject.org/en-US/quick-docs/understanding-and-administering-systemd/

Health check (5_HEALTH_CHECK.docx, health-check.sh):

- `systemctl`, for `is-active`, `--failed`, `disable --now` and `reset-failed`: https://man7.org/linux/man-pages/man1/systemctl.1.html
- `journalctl`, for `-u` and `-b` (why a service failed): https://man7.org/linux/man-pages/man1/journalctl.1.html
- `ssh`, for running a command on another machine and `-t`: https://man7.org/linux/man-pages/man1/ssh.1.html
- ssh options `BatchMode` and `ConnectTimeout`: https://man.openbsd.org/ssh_config
- `awk`, used to pick columns out of `df` and `free`: https://www.gnu.org/software/gawk/manual/gawk.html
- `curl` options `-s`, `-o` and `-m`: https://curl.se/docs/manpage.html
- Command substitution, for `$(...)`: https://www.gnu.org/software/bash/manual/bash.html#Command-Substitution

Accounts (6_ACCOUNTS.docx):


- `useradd`, for `-m`, `-s` and `-c`: https://man7.org/linux/man-pages/man8/useradd.8.html

- `sudo -l -U`, to list what a user may run: https://man7.org/linux/man-pages/man8/sudo.8.html
