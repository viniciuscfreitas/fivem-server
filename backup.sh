#!/bin/bash

# Configuration
BACKUP_DIR="./server-data-backup"
DATE=$(date +%Y-%m-%d_%H-%M-%S)
DB_CONTAINER="fivem_db"

mkdir -p "$BACKUP_DIR"

echo "[$(date)] Starting backup..."

# 1. Database Backup
echo "[$(date)] Backing up database..."
# Uses the environment variables ALREADY present inside the container
docker exec "$DB_CONTAINER" sh -c 'mysqldump -u root -p"$MARIADB_ROOT_PASSWORD" "$MARIADB_DATABASE"' > "$BACKUP_DIR/db_$DATE.sql"

if [ $? -eq 0 ]; then
    echo "[$(date)] Database backup successful."
else
    echo "[$(date)] Database backup FAILED!"
fi

# 2. Server Data Backup (excluding cache and logs)
echo "[$(date)] Backing up server-data..."
tar -czf "$BACKUP_DIR/data_$DATE.tar.gz" \
    --exclude='cache' \
    --exclude='*.log' \
    --exclude='node_modules' \
    ./server-data

if [ $? -eq 0 ]; then
    echo "[$(date)] Server data backup successful."
else
    echo "[$(date)] Server data backup FAILED!"
fi

# 3. Cleanup old backups (keep 7 days)
echo "[$(date)] Cleaning up old backups..."
find "$BACKUP_DIR" -type f -mtime +7 -name '*.gz' -delete
find "$BACKUP_DIR" -type f -mtime +7 -name '*.sql' -delete

echo "[$(date)] Backup complete."
