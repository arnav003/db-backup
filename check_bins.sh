#!/usr/bin/env bash
set -e
cd /mnt/d/Projects/db-backup || exit 1
for cmd in mysqldump gzip aws; do
  if command -v "$cmd" >/dev/null 2>&1; then
    echo "$cmd: $(command -v $cmd)"
  else
    echo "$cmd: NOT FOUND"
  fi
done
