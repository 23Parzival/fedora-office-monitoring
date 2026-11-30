# fedora-office-monitoring

A small office of three to five employees has no dedicated IT staff and no way of knowing when something goes wrong with its computers until someone can't work. Our solution turns a single Fedora Workstation into the office's administration and monitoring hub.

| File | What it is |
|------|-----------|
| [`INSTALL.docx`](INSTALL.docx) | Step-by-step setup guide, with a screenshot of every installer screen: the Fedora Workstation admin/monitoring hub, the Fedora Server client and the Debian client |
| [`MONITORING_SETUP.docx`](MONITORING_SETUP.docx) | Continues INSTALL.docx: Prometheus, node_exporter and Grafana on the hub, node_exporter on both clients, with a screenshot of every step |
| [`SECURITY.docx`](SECURITY.docx) | Continues MONITORING_SETUP.docx: SSH with the admin's key only and stricter firewalls on all three machines, with a screenshot of every step |

Docmentation we used: 

- Alerting rules, covering the alert:, expr:, for: and annotations: fields: https://prometheus.io/docs/prometheus/latest/configuration/alerting_rules/
- PromQL, the language used in expr: (for example up{job="office-nodes"} == 0 and rate(...)): https://prometheus.io/docs/prometheus/latest/querying/basics/
- Templates in annotations, for {{ $labels.machine }}: https://prometheus.io/docs/prometheus/latest/configuration/template_reference/
- What each node_exporter metric means (node_filesystem_avail_bytes, node_cpu_seconds_total and so on): https://github.com/prometheus/node_exporter

- Prometheus configuration, covering global, alerting, rule_files, scrape_configs, static_configs and labels: https://prometheus.io/docs/prometheus/latest/configuration/-configuration/

- Alertmanager configuration, covering the smtp_* settings, route, receivers and email_configs: https://prometheus.io/docs/alerting/latest/configuration/
- What Alertmanager does (grouping, silences, resolved emails): https://prometheus.io/docs/alerting/latest/alertmanager/

- Google's help page for app passwords: https://support.google.com/accounts/answer/185833

- Bash heredocs (<<'END'), in the Bash manual: https://www.gnu.org/software/bash/manual/bash.html#Here-Documents
- YAML syntax, the format of all three files: https://yaml.org/spec/1.2.2/ + youtube videos since its quite long

Security (SECURITY.docx):

- sshd_config options, for PermitRootLogin, PasswordAuthentication and KbdInteractiveAuthentication, and the Include line that reads sshd_config.d: https://man.openbsd.org/sshd_config
- sshd -t and sshd -T (check the config, print the settings in use): https://man.openbsd.org/sshd
- ssh-keygen, used to make the admin's ed25519 key: https://man.openbsd.org/ssh-keygen
- ssh-copy-id, used to put the key on both clients: https://manpages.debian.org/trixie/openssh-client/ssh-copy-id.1.en.html
- SSH on Debian, where the service is called ssh and not sshd: https://wiki.debian.org/SSH

- firewalld on Fedora (zones, services, --permanent and --reload): https://docs.fedoraproject.org/en-US/quick-docs/firewalld/
- What zones are and how the default zone works (FedoraWorkstation vs public): https://firewalld.org/documentation/zone/
- firewall-cmd options (--set-default-zone, --remove-service, --list-all): https://firewalld.org/documentation/man-pages/firewall-cmd.html
- Rich rules, for allowing one port from one address only: https://firewalld.org/documentation/man-pages/firewalld.richlanguage.html
