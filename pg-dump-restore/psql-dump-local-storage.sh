#!/bin/bash

#Remote User
REMOTE_USER="<LOCAL_STORAGE_USER>"
REMOTE_HOST="<LOCAL_STORAGE_HOST>"
REMOTE_DIR="<LOCAL_STORAGE_DIR>"

# PostgreSQL credentials
PG_HOST="localhost"
PG_PORT="54323"
PG_USER="postgres"
PG_DB="postgres"
PG_PASS_FILE="/root/backupscript/pg-password"

# Backup directory structure
BACKUP_DIR="/root/backup"
#REMOTE_SERVER="$REMOTE_USER@$REMOTE_HOST:$REMOTE_DIR/mis-reports-db/$YEAR/$MONTH/$DAY"

# Microsoft Teams webhook URL
TEAMS_WEBHOOK_URL="<PAST MS-TEAMS WEBHOOK URL>"

# Get current date
YEAR=$(date +'%Y')
MONTH=$(date +'%m')
DAY=$(date +'%d')
TIMESTAMP=$(date +"%H-%M-%S")

# Create backup directory structure
#LOCAL_BACKUP_PATH="${BACKUP_DIR}/${YEAR}/${MONTH}/${DAY}"
mkdir -p "${BACKUP_DIR}"

# Set PGPASSWORD from file
export PGPASSWORD=$(cat ${PG_PASS_FILE})

# Dump the PostgreSQL database
echo "Creating PostgreSQLDB dump..."
DUMP_FILE="mis_db_backup_$(date +%F)_${TIMESTAMP}.sql"
DUMP_FILE_PATH="${BACKUP_DIR}/${DUMP_FILE}"
LATEST_DUMP="${BACKUP_DIR}/latest_dump.sql"
pg_dump --host=${PG_HOST} --port=${PG_PORT} --username=${PG_USER} --dbname=${PG_DB} --format=plain --file=${DUMP_FILE_PATH}
pg_dump --host=${PG_HOST} --port=${PG_PORT} --username=${PG_USER} --dbname=${PG_DB} --format=plain --file=${LATEST_DUMP}

# Copy the dump file to the remote server
echo "Copying SQL file to remote server..."
REMOTE_BACKUP_PATH="$REMOTE_DIR/mis-reports-db/$YEAR/$MONTH/$DAY"
ssh "$REMOTE_USER@$REMOTE_HOST" "mkdir -p $REMOTE_BACKUP_PATH"
scp $DUMP_FILE_PATH $REMOTE_USER@$REMOTE_HOST:$REMOTE_BACKUP_PATH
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
   "title": "MIS ReportsDB Backup Status",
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
           "value": "'"$DUMP_FILE"'"
       }]
   }]
}' "$TEAMS_WEBHOOK_URL"


# Clean up
echo "Cleaning up..."
rm -rf $BACKUP_DIR
rm $DUMP_FILE

echo "Backup and transfer completed."
