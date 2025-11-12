#!/usr/bin/env bash
# MySQL Backup Script for Linux System and System Programming course
# Creates a mysqldump (all DBs or specified) -> gzip -> uploads to S3
# Author: (auto-generated)

set -euo pipefail
IFS=$'\n\t'

# Load configuration from .env if present
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if [ -f "$SCRIPT_DIR/.env" ]; then
  # shellcheck disable=SC1091
  source "$SCRIPT_DIR/.env"
fi

# Defaults (can be overridden by env or .env file)
MYSQL_HOST=${MYSQL_HOST:-127.0.0.1}
MYSQL_PORT=${MYSQL_PORT:-3306}
MYSQL_USER=${MYSQL_USER:-root}
MYSQL_PASS=${MYSQL_PASS:-}
DB_NAME=${DB_NAME:-}
BACKUP_DIR=${BACKUP_DIR:-/tmp/mysql_backups}
RETENTION_DAYS=${RETENTION_DAYS:-7}
S3_BUCKET=${S3_BUCKET:-}
AWS_PROFILE=${AWS_PROFILE:-}
AWS_REGION=${AWS_REGION:-}
LOG_FILE=${LOG_FILE:-/var/log/mysql_backup.log}

# If LOG_FILE isn't writable, fallback to user home
if [ ! -w "$(dirname "$LOG_FILE")" ] && [ ! -w "$LOG_FILE" ]; then
  LOG_FILE="$HOME/mysql_backup.log"
fi

mkdir -p "$BACKUP_DIR"
mkdir -p "$(dirname "$LOG_FILE")" || true

timestamp() { date +"%Y-%m-%d %H:%M:%S"; }
log() { echo "[$(timestamp)] $*" | tee -a "$LOG_FILE"; }

# Ensure required binaries exist
require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    log "ERROR: required command not found: $1"
    exit 2
  fi
}

require_cmd mysqldump
require_cmd gzip
require_cmd aws

# Build filename
HOSTNAME=$(hostname -s)
TS=$(date +"%Y%m%d_%H%M%S")
if [ -n "$DB_NAME" ]; then
  BASE_NAME="${DB_NAME}_${HOSTNAME}_$TS.sql"
else
  BASE_NAME="all_databases_${HOSTNAME}_$TS.sql"
fi
BACKUP_PATH="$BACKUP_DIR/$BASE_NAME"
BACKUP_PATH_GZ="$BACKUP_PATH.gz"

log "Starting backup. Destination: $BACKUP_PATH_GZ"

# Run mysqldump securely using MYSQL_PWD environment variable for the child process only
export MYSQL_PWD="$MYSQL_PASS"

if [ -n "$DB_NAME" ]; then
  mysqldump -h"$MYSQL_HOST" -P"$MYSQL_PORT" -u"$MYSQL_USER" --single-transaction --quick --lock-tables=false "$DB_NAME" > "$BACKUP_PATH"
else
  mysqldump -h"$MYSQL_HOST" -P"$MYSQL_PORT" -u"$MYSQL_USER" --single-transaction --quick --lock-tables=false --all-databases > "$BACKUP_PATH"
fi
DUMP_EXIT=$?
unset MYSQL_PWD

if [ $DUMP_EXIT -ne 0 ]; then
  log "ERROR: mysqldump failed with exit code $DUMP_EXIT"
  rm -f "$BACKUP_PATH"
  exit 3
fi

# Compress
gzip -9 "$BACKUP_PATH"
if [ $? -ne 0 ]; then
  log "ERROR: gzip failed"
  rm -f "$BACKUP_PATH" "$BACKUP_PATH_GZ"
  exit 4
fi

log "Backup created: $BACKUP_PATH_GZ (size: $(du -h "$BACKUP_PATH_GZ" | cut -f1))"

# Upload to S3 with retries
if [ -z "$S3_BUCKET" ]; then
  log "No S3 bucket configured (S3_BUCKET). Skipping upload."
else
  S3_PATH="${S3_BUCKET%/}/$(basename "$BACKUP_PATH_GZ")"
  MAX_RETRIES=3
  RETRY_DELAY=5
  attempt=1
  upload_ok=0

  # Build aws args
  AWS_ARGS=()
  if [ -n "${AWS_PROFILE:-}" ]; then
    AWS_ARGS+=(--profile "$AWS_PROFILE")
  fi
  if [ -n "${AWS_REGION:-}" ]; then
    AWS_ARGS+=(--region "$AWS_REGION")
  fi

  while [ $attempt -le $MAX_RETRIES ]; do
    log "Uploading to S3 (attempt $attempt/$MAX_RETRIES): $S3_PATH"
    if aws "${AWS_ARGS[@]}" s3 cp "$BACKUP_PATH_GZ" "$S3_PATH"; then
      upload_ok=1
      log "Upload succeeded: $S3_PATH"
      break
    else
      log "Upload attempt $attempt failed. Retrying in ${RETRY_DELAY}s..."
      sleep "$RETRY_DELAY"
      attempt=$((attempt + 1))
      RETRY_DELAY=$((RETRY_DELAY * 2))
    fi
  done

  if [ $upload_ok -ne 1 ]; then
    log "ERROR: upload to S3 failed after $MAX_RETRIES attempts"
  else
    if [ "${REMOVE_LOCAL_AFTER_UPLOAD:-false}" = "true" ]; then
      log "Removing local backup after successful upload: $BACKUP_PATH_GZ"
      rm -f "$BACKUP_PATH_GZ" || log "WARN: failed to remove $BACKUP_PATH_GZ"
    fi
  fi
fi

# Cleanup old local backups
if [ -n "$RETENTION_DAYS" ] && [ "$RETENTION_DAYS" -gt 0 ]; then
  log "Cleaning up local backups older than $RETENTION_DAYS days in $BACKUP_DIR"
  find "$BACKUP_DIR" -type f -name "*.sql.gz" -mtime +$RETENTION_DAYS -print -delete || true
fi

log "Backup process completed."
exit 0
