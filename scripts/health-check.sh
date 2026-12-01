#!/bin/bash
# health-check.sh: a one-screen health report for the three office machines.
# Run it on office-admin, as officeadmin (no sudo):
#     ./scripts/health-check.sh
# The clients are checked over SSH with the admin's key

# only on the monitoring hub
if [ "$(hostname)" != "office-admin" ]; then
    echo "Run this script on office-admin (the monitoring hub)."
    exit 1
fi

# not as root: root has no SSH key for the clients
if [ "$(id -u)" = "0" ]; then
    echo "Run this script without sudo."
    exit 1
fi

# The checks, run on each machine
CHECKS=$(cat <<'END'
echo "Name:      $(hostname)"
echo "Up for:    $(uptime -p)"
df -h / | awk 'NR==2 { w = ""; if ($5+0 >= 90) w = "  <-- WARNING"; print "Disk /:    " $5 " used, " $4 " free" w }'
free -h | awk '/^Mem:/ { print "Memory:    " $3 " used of " $2 }'
FAILED=$(systemctl --failed --no-legend | wc -l)
if [ "$FAILED" -gt 0 ]; then
    echo "Failed:    $FAILED service(s)  <-- WARNING"
    systemctl --failed --no-legend
else
    echo "Failed:    none"
fi
for s in $SERVICES; do
    STATE=$(systemctl is-active $s)
    if [ "$STATE" = "active" ]; then
        echo "  $s: active"
    else
        echo "  $s: $STATE  <-- WARNING"
    fi
done
END
)

HUB_SERVICES="prometheus grafana-server prometheus-alertmanager prometheus-node-exporter firewalld"
CLIENT_SERVICES="prometheus-node-exporter firewalld"
PROBLEMS=0

echo
echo "==> office-admin (10.0.60.3, this machine)"
SERVICES="$HUB_SERVICES" bash -c "$CHECKS"

for ip in 10.0.60.11 10.0.60.12; do
    echo
    echo "==> $ip"
    # BatchMode: never ask for a password
    if ! ssh -o BatchMode=yes -o ConnectTimeout=5 officeadmin@$ip "SERVICES='$CLIENT_SERVICES'; $CHECKS"; then
        echo "SSH:       no answer  <-- WARNING"
        PROBLEMS=$((PROBLEMS + 1))
    fi
    # the same request Prometheus makes every 15 seconds
    if curl -s -o /dev/null -m 5 http://$ip:9100/metrics; then
        echo "Port 9100: answers the hub"
    else
        echo "Port 9100: no answer  <-- WARNING"
        PROBLEMS=$((PROBLEMS + 1))
    fi
done

echo
if [ "$PROBLEMS" -eq 0 ]; then
    echo "Done: both clients answered. Look for WARNING above for anything else."
else
    echo "Done: $PROBLEMS problem(s) reaching the clients. See WARNING above."
fi
