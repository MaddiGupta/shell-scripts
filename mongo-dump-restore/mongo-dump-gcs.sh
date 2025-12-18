#!/bin/bash

# MongoDB Dump stored in Google cloud storeage

# ==== Configurations ====
BACKUP_ROOT="/root/db-backup"
BUCKET_NAME="<PAST GOOGLE CLOUD STORAGE BUCKET NAME>"
MONGO_URI_1="mongodb://<DB_USERNAME>:<DB_PASSWORD>@<DB_HOST_NAME>:<DB_PORT>/<DB_NAME_1>"
MONGO_URI_2="mongodb://<DB_USERNAME>:<DB_PASSWORD>@<DB_HOST_NAME>:<DB_PORT>/<DB_NAME_2>"

# ==== Date Variables ====
DATE=$(date +%F)
TIME=$(date +%H-%M-%S)
YEAR=$(date +%Y)
MONTH=$(date +%m)
DAY=$(date +%d)

# ==== Create backup directory ====
BACKUP_DIR="${BACKUP_ROOT}/${DATE}-${TIME}"
mkdir -p "$BACKUP_DIR"

# ==== Run MongoDB Dumps ====
echo "$(date): Starting MongoDB backups..."

mongodump --uri "$MONGO_URI_1" --out "${BACKUP_DIR}/<DB_NAME_1>"
mongodump --uri "$MONGO_URI_2" --out "${BACKUP_DIR}/<DB_NAME_2>"

echo "$(date): Backup complete. Creating ZIP..."

# ==== Create ZIP file with date + timestamp ====
ZIP_FILE="${BACKUP_ROOT}/db-backup-${DATE}_${TIME}.zip"
cd "$BACKUP_ROOT"
zip -r "$ZIP_FILE" "$DATE-${TIME}"

# ==== Upload to GCS ====
DEST_PATH="gs://${BUCKET_NAME}/${YEAR}/${MONTH}/${DAY}/"

echo "$(date): Uploading $ZIP_FILE to $DEST_PATH"
gsutil cp "$ZIP_FILE" "$DEST_PATH"

# ==== Check success and cleanup ====
if [ $? -eq 0 ]; then
    echo "$(date): Upload success. Removing local backup files..."
#    rm -rf "$BACKUP_DIR"
#    rm -f "$ZIP_FILE"
else
    echo "$(date): Upload failed. Local files retained."
fi
#
echo "$(date): Backup process completed."
