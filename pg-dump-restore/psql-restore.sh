#!/bin/bash

# === PostgreSQL Restore Script ===
# Usage: ./restore_postgres_backup.sh /path/to/backup.sql

# --- Configuration ---
PGHOST="<RESTORE_DB_HOST>"
PGPORT="<RESTORE_DB_PORT>"
PGUSER="<RESTORE_DB_USER>"
PGDATABASE="<RESTORE_DB_NAME>"
BACKUP_FILE="$1"

# --- Check if file is provided ---
if [ -z "$BACKUP_FILE" ]; then
  echo "Usage: $0 /root/backup/latest_dump.sql"
  exit 1
fi

# --- Check if file exists ---
if [ ! -f "$BACKUP_FILE" ]; then
  echo "Error: Backup file not found at '$BACKUP_FILE'"
  exit 1
fi

# --- Run restore command ---
PGPASSWORD="t646cEhohEchAph" psql -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE" -f "$BACKUP_FILE"

# --- Status ---
if [ $? -eq 0 ]; then
  echo "✅ Restore completed successfully."
else
  echo "❌ Restore failed. Please check error messages above."
fi

