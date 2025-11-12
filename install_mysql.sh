#!/usr/bin/env bash
set -e
sudo apt update -y
# Try the default meta-package first, fall back to mysql-client
if sudo apt install -y default-mysql-client gzip; then
  echo "installed default-mysql-client and gzip"
else
  echo "default-mysql-client not available, trying mysql-client"
  sudo apt install -y mysql-client gzip
fi
