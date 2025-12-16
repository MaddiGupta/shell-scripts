#!/bin/bash

# ---------------------------------------------
# SupaBase PostgreSQL Backup Script
# ---------------------------------------------

# Configuration
DB_URI="<Past Supabase PostgreSQL DB Connection String>"
BACKUP_DIR="/root/pg_backups"
BUCKET_NAME="db-backup"

# Get date components
YEAR=$(date +'%Y')
MONTH=$(date +'%m')
DAY=$(date +'%d')
DATE_FULL=$(date +'%d-%m-%Y_%H-%M-%S')

FULL_BACKUP_FILE="$BACKUP_DIR/db_full_backup_${DATE_FULL}.sql"
DATA_ONLY_BACKUP_FILE="$BACKUP_DIR/db_data_only_${DATE_FULL}.sql"
SCHEMA_ONLY_BACKUP_FILE="$BACKUP_DIR/db_schema_only_${DATE_FULL}.sql"
LOG_FILE="/root/pmj-db-backup/logs/backup_log.txt"

S3_PATH_FULL="s3://${BUCKET_NAME}/${YEAR}/${MONTH}/${DAY}/db_full_backup_${DATE_FULL}.sql"
S3_PATH_DATA="s3://${BUCKET_NAME}/${YEAR}/${MONTH}/${DAY}/db_data_only_${DATE_FULL}.sql"
S3_PATH_SCHEMA="s3://${BUCKET_NAME}/${YEAR}/${MONTH}/${DAY}/db_schema_only_${DATE_FULL}.sql"

# Create backup directory if not exists
mkdir -p "$BACKUP_DIR"

echo "[$(date)] Starting PostgreSQL backup..." | tee -a "$LOG_FILE"

# === 1?? FULL BACKUP ===
echo "[$(date)] Starting full backup..." | tee -a "$LOG_FILE"
pg_dump -b -v -f "$FULL_BACKUP_FILE" "$DB_URI" >> "$LOG_FILE" 2>&1
if [ $? -eq 0 ]; then
  echo "[$(date)] Full backup completed: $FULL_BACKUP_FILE" | tee -a "$LOG_FILE"
else
  echo "[$(date)] ? Full backup FAILED!" | tee -a "$LOG_FILE"
  exit 1
fi

# === 2?? DATA-ONLY BACKUP ===
echo "[$(date)] Starting data-only backup..." | tee -a "$LOG_FILE"
pg_dump --data-only --disable-triggers -v -f "$DATA_ONLY_BACKUP_FILE" "$DB_URI" >> "$LOG_FILE" 2>&1
if [ $? -eq 0 ]; then
  echo "[$(date)] Data-only backup completed: $DATA_ONLY_BACKUP_FILE" | tee -a "$LOG_FILE"
else
  echo "[$(date)] ? Data-only backup FAILED!" | tee -a "$LOG_FILE"
  exit 1
fi

# === 2?? SCHEMA-ONLY BACKUP ===
echo "[$(date)] Starting schema-only backup..." | tee -a "$LOG_FILE"
pg_dump --schema-only -v -f "$SCHEMA_ONLY_BACKUP_FILE" "$DB_URI" >> "$LOG_FILE" 2>&1
if [ $? -eq 0 ]; then
  echo "[$(date)] Shema-only backup completed: $SCHEMA_ONLY_BACKUP_FILE" | tee -a "$LOG_FILE"
else
  echo "[$(date)] ? Schema-only backup FAILED!" | tee -a "$LOG_FILE"
  exit 1
fi

# === 3?? UPLOAD TO S3 ===
echo "[$(date)] Uploading backups to S3..." | tee -a "$LOG_FILE"
aws s3 cp "$FULL_BACKUP_FILE" "$S3_PATH_FULL" --storage-class STANDARD_IA >> "$LOG_FILE" 2>&1
aws s3 cp "$DATA_ONLY_BACKUP_FILE" "$S3_PATH_DATA" --storage-class STANDARD_IA >> "$LOG_FILE" 2>&1
aws s3 cp "$SCHEMA_ONLY_BACKUP_FILE" "$S3_PATH_SCHEMA" --storage-class STANDARD_IA >> "$LOG_FILE" 2>&1

if [ $? -eq 0 ]; then
  echo "[$(date)] ? Uploads successful to S3 paths:" | tee -a "$LOG_FILE"
  echo "    $S3_PATH_FULL" | tee -a "$LOG_FILE"
  echo "    $S3_PATH_DATA" | tee -a "$LOG_FILE"
  echo "    $S3_PATH_SCHEMA" | tee -a "$LOG_FILE"
else
  echo "[$(date)] ? Upload to S3 failed!" | tee -a "$LOG_FILE"
  exit 1
fi

# Clean up
echo "Cleaning up..."
rm -rf $BACKUP_DIR
#rm $DUMP_FILE

echo "Backup and transfer completed."

# (Optional) Delete old backups older than 7 days
# find "$BACKUP_DIR" -type f -name "*.sql" -mtime +7 -exec rm -f {} \;

# echo "[$(date)] Cleanup complete." | tee -a "$LOG_FILE"
# echo "[$(date)] Backup process finished." | tee -a "$LOG_FILE"

