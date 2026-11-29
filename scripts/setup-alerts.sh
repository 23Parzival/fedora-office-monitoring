#!/bin/bash
# setup-alerts.sh: email alerts for the office monitoring hub.
# Run it on office-admin, after MONITORING_SETUP.docx Steps 38 to 49:
#     sudo ./scripts/setup-alerts.sh
# It installs Alertmanager, adds 4 alert rules to Prometheus,
# asks for the email settings and sends a test alert.

# Stop at the first command that fails
set -e

# only on the monitoring hub
if [ "$(hostname)" != "office-admin" ]; then
    echo "Run this script on office-admin (the monitoring hub)."
    exit 1
fi

echo
echo "==> Step 1/6: install Alertmanager"
dnf install -y alertmanager

echo
echo "==> Step 2/6: write the alert rules"
mkdir -p /etc/prometheus/rules
cat > /etc/prometheus/rules/office-alerts.yml <<'END'
groups:
  - name: office-health
    rules:
      - alert: MachineDown
        expr: up{job="office-nodes"} == 0
        for: 2m
        annotations:
          summary: '{{ $labels.machine }} is down'

      - alert: DiskAlmostFull
        expr: node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"} < 0.10
        for: 10m
        annotations:
          summary: '{{ $labels.machine }}: less than 10% disk space left'

      - alert: HighCPU
        expr: 1 - avg by (machine) (rate(node_cpu_seconds_total{mode="idle"}[5m])) > 0.90
        for: 10m
        annotations:
          summary: '{{ $labels.machine }}: CPU above 90%'

      - alert: HighMemory
        expr: 1 - node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes > 0.90
        for: 10m
        annotations:
          summary: '{{ $labels.machine }}: memory above 90%'
END
promtool check rules /etc/prometheus/rules/office-alerts.yml

echo
echo "==> Step 3/6: tell Prometheus about the rules and Alertmanager"
cp /etc/prometheus/prometheus.yml /etc/prometheus/prometheus.yml.bak
cat > /etc/prometheus/prometheus.yml <<'END'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

alerting:
  alertmanagers:
    - static_configs:
        - targets: ['localhost:9093']

rule_files:
  - /etc/prometheus/rules/office-alerts.yml

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets: ['localhost:9090']

  - job_name: office-nodes
    static_configs:
      - targets: ['10.0.60.3:9100']
        labels:
          machine: office-admin
      - targets: ['10.0.60.11:9100']
        labels:
          machine: client-fedora
      - targets: ['10.0.60.12:9100']
        labels:
          machine: client-debian
END
promtool check config /etc/prometheus/prometheus.yml

echo
echo "==> Step 4/6: email settings"
read -p "Owner's email address (receives the alerts): " TO
read -p "Gmail address that sends the alerts: " FROM
read -s -p "App password for $FROM (hidden): " PASS
echo
# Google shows app passwords in groups of 4 letters
# remove the spaces
PASS=$(echo "$PASS" | tr -d ' ')

cat > /etc/prometheus/alertmanager.yml <<END
global:
  smtp_smarthost: 'smtp.gmail.com:587'
  smtp_from: '$FROM'
  smtp_auth_username: '$FROM'
  smtp_auth_password: '$PASS'
  smtp_require_tls: true

route:
  receiver: owner-email

receivers:
  - name: owner-email
    email_configs:
      - to: '$TO'
        send_resolved: true
END

# Only root and the prometheus group may read the file since it has the password
chown root:prometheus /etc/prometheus/alertmanager.yml
chmod 640 /etc/prometheus/alertmanager.yml
amtool check-config /etc/prometheus/alertmanager.yml

echo
echo "==> Step 5/6: start Alertmanager and restart Prometheus"
systemctl enable --now prometheus-alertmanager
systemctl restart prometheus-alertmanager
systemctl restart prometheus
sleep 10
systemctl is-active prometheus-alertmanager prometheus

echo
echo "==> Step 6/6: send a test alert"
amtool alert add alertname=TestAlert machine=office-admin --alertmanager.url=http://localhost:9093

echo
echo "Done. A test email should arrive within a minute,"
echo "and a RESOLVED email about 5 minutes later."
echo "Alert rules:   http://localhost:9090/alerts"
echo "Alertmanager:  http://localhost:9093"
