#!/bin/bash
# backup.sh: backs up the monitoring hub's settings.
# Run it on office-admin:
#     sudo ./scripts/backup.sh          make one backup now
#     sudo ./scripts/backup.sh daily    same, and turn on a backup every night at 2 a.m.
# Each backup is one .tar.gz file in /var/backups/office.
# Only the 7 newest are kept.

# Stop at the first command that fails
set -e

# only on the monitoring hub
if [ "$(hostname)" != "office-admin" ]; then
    echo "Run this script on office-admin (the monitoring hub)."
    exit 1
fi

# only as root (with sudo)
if [ "$(id -u)" != "0" ]; then
    echo "Run this script with sudo."
    exit 1
fi

DEST=/var/backups/office
FILE=$DEST/office-admin-$(date +%Y-%m-%d-%H%M).tar.gz

echo
echo "==> Step 1/3: make the backup"
mkdir -p $DEST
# only root can open the folder (the backup has the alert email password and the SSH key)
chmod 700 $DEST
# Grafana keeps its dashboards and users in grafana.db.
# Stop Grafana for a moment so the copy is complete.
systemctl stop grafana-server
tar -czf $FILE -C / \
    etc/prometheus \
    etc/grafana \
    var/lib/grafana/grafana.db \
    etc/firewalld \
    etc/ssh/sshd_config.d \
    home/officeadmin/.ssh
systemctl start grafana-server
chmod 600 $FILE
echo "Saved $FILE"

echo
echo "==> Step 2/3: keep only the 7 newest backups"
# ls -t lists the newest first, tail -n +8 keeps line 8 and after (the old ones)
ls -t $DEST/office-admin-*.tar.gz | tail -n +8 | xargs -r rm -v

echo
echo "==> Step 3/3: daily backup"
if [ "$1" = "daily" ]; then
    # copy this script where the timer can always find it
    cp "$0" /usr/local/sbin/office-backup.sh
    chmod 755 /usr/local/sbin/office-backup.sh

    cat > /etc/systemd/system/office-backup.service <<'END'
[Unit]
Description=Office backup (scripts/backup.sh)

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/office-backup.sh
END

    cat > /etc/systemd/system/office-backup.timer <<'END'
[Unit]
Description=Office backup every night at 2 a.m.

[Timer]
OnCalendar=*-*-* 02:00:00
# if the hub was off at 2 a.m., back up when it starts
Persistent=true

[Install]
WantedBy=timers.target
END

    systemctl daemon-reload
    systemctl enable --now office-backup.timer
    systemctl list-timers office-backup.timer
else
    echo "Skipped. Run sudo ./scripts/backup.sh daily to back up every night."
fi

echo
echo "Done. Backups in $DEST:"
ls -lh $DEST
