#!/bin/bash

# Variables
MONGO_HOST="localhost"
MONGO_PORT="27017"

MONGO_DB_1="DB-1"
MONGO_DB_2="DB-2"
MONGO_DB_3="DB-3"

DUMP_DIR="/root/dump"
ZIP_FILE="mongodb_backup_$(date +%F)_$(date +"%H-%M-%S").zip"

REMOTE_USER="<LOCAL_STORAGE_USER>"
REMOTE_HOST="<LOCAL_STORAGE_HOST>"
REMOTE_DIR="<LOCAL_STORAGE_DIR>"
TEAMS_WEBHOOK_URL="<PAST MS-TEAMS WEBHOOK URL>"
LATEST_DUMP="latest_dump.zip"

# Date variables
YEAR=$(date +"%Y")
MONTH=$(date +"%m")
DAY=$(date +"%d")

# Create remote directories
REMOTE_BACKUP_PATH="$REMOTE_DIR/$YEAR/$MONTH/$DAY/"
mkdir -p "happi-main-db/$REMOTE_BACKUP_PATH"

# Create MongoDB dump
echo "Creating MongoDB dump..."
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB --out $DUMP_DIR
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB_TMT --out $DUMP_DIR
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB_INS --out $DUMP_DIR

# Compress dump into a ZIP file
echo "Compressing dump into a ZIP file..."
zip -r $ZIP_FILE $DUMP_DIR
zip -r $LATEST_DUMP $DUMP_DIR

# Copy ZIP file to another server
echo "Copying ZIP file to remote server..."
REMOTE_BACKUP_PATH="$REMOTE_DIR/happi-prod-db/$YEAR/$MONTH/$DAY"
ssh "$REMOTE_USER@$REMOTE_HOST" "mkdir -p $REMOTE_BACKUP_PATH"
scp $ZIP_FILE $REMOTE_USER@$REMOTE_HOST:$REMOTE_BACKUP_PATH
scp $LATEST_DUMP $REMOTE_USER@$REMOTE_HOST:$REMOTE_BACKUP_PATH

# Check if the copy was successful
if [ $? -eq 0 ]; then
    STATUS="Success"
    MESSAGE="Backup and transfer completed successfully."
else
    STATUS="Failed"
    MESSAGE="Backup and/or transfer failed."
fi

# Send a Teams notification
curl -H 'Content-Type: application/json' -d '{
    "@type": "MessageCard",
    "@context": "http://schema.org/extensions",
    "summary": "Backup Status",
    "themeColor": "0076D7",
    "title": "Happi ProductionDB Backup Status",
    "text": "'"$MESSAGE"'",
    "sections": [{
        "facts": [{
            "name": "Status",
            "value": "'"$STATUS"'"
        }, {
            "name": "Date",
            "value": "'"$(date)"'"
        }, {
            "name": "Backup File",
            "value": "'"$ZIP_FILE.zip"'"
        }]
    }]
}' "$TEAMS_WEBHOOK_URL"


# Clean up
echo "Cleaning up..."
rm -rf $DUMP_DIR
rm -rf $ZIP_FILE
rm -rf $LATEST_DUMP

echo "Backup and transfer completed."

