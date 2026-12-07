#!/bin/bash
# Sauvegarde de la partie 7 Days to Die
set -euo pipefail

SAVES_DIR="/home/7days/.local/share/7DaysToDie"
BACKUP_DIR="/home/7days/backups"
KEEP=20
STAMP=$(date +%F_%H-%M)
ARCHIVE="$BACKUP_DIR/saves-$STAMP.tar.gz"

mkdir -p "$BACKUP_DIR"

# Si le serveur tourne, on lui demande d'enregistrer la partie d'abord
if systemctl is-active --quiet 7daystodie; then
  (echo "saveworld"; sleep 3) | telnet 127.0.0.1 8081 > /dev/null 2>&1 || true
  sleep 5
fi

tar czf "$ARCHIVE" -C "$SAVES_DIR" Saves
echo "Archive creee : $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"

# Rotation : on garde seulement les $KEEP archives les plus recentes
ls -1t "$BACKUP_DIR"/saves-*.tar.gz | tail -n +$((KEEP + 1)) | xargs -r rm --