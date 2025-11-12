#!/usr/bin/env bash
cd /mnt/d/Projects/db-backup || exit 1
chmod +x mysql_backup.sh
echo '--- Running mysql_backup.sh (output below) ---'
./mysql_backup.sh 2>&1 | tee /tmp/mysql_backup_run_output.log
echo '--- script exit code: '$?
