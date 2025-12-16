#!/bin/bash

# Variables
MONGO_HOST="localhost"
MONGO_PORT="27017"

MONGO_DB_1="DB-1"
MONGO_DB_2="DB-2"
MONGO_DB_3="DB-3"

DUMP_DIR="/root/dump"
ZIP_FILE="happi_backup_$(date +%F)_$(date +"%H-%M-%S").zip"
LATEST_DUMP="latest_dump.zip"

TEAMS_WEBHOOK_URL="<PAST MS-TEAMS WEBHOOK URL>"

S3_BUCKET="<PAST S3 BUCKET URL >"


# Date variables
YEAR=$(date +"%Y")
MONTH=$(date +"%m")
DAY=$(date +"%d")

S3_OBJECT_PREFIX="happi-prod-db/$YEAR/$MONTH/$DAY"
S3_FOLDER_PATH="$S3_BUCKET/$S3_OBJECT_PREFIX"

# Create empty file marker
#EMPTY_FILE="/tmp/empty_marker.txt"
#touch "$EMPTY_FILE"

# Create MongoDB dump
echo "Creating MongoDB dump..."
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB --out $DUMP_DIR
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB_TMT --out $DUMP_DIR
mongodump --host $MONGO_HOST --port $MONGO_PORT --db $MONGO_DB_INS --out $DUMP_DIR

# Compress dump into a ZIP file
echo "Compressing dump into a ZIP file..."
zip -r $ZIP_FILE $DUMP_DIR
zip -r $LATEST_DUMP $DUMP_DIR

# Create "folder" by uploading a zero-byte marker object
#echo "Creating folder object in S3..."
# echo "" | s3cmd put - "$S3_FOLDER_PATH/" --no-progress
#s3cmd put "$EMPTY_MARKER" "$S3_FULL_PATH/_folder_marker" --no-progress

# Upload to S3 using s3cmd
echo "Uploading ZIP files to S3..."
s3cmd put "$ZIP_FILE" "$S3_FOLDER_PATH/"
s3cmd put "$LATEST_DUMP" "$S3_FOLDER_PATH/"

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

