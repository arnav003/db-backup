#!/usr/bin/env bash
set -e
sudo apt update -y
sudo apt install -y curl unzip
cd /tmp
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -o awscliv2.zip
sudo ./aws/install -i /usr/local/aws-cli -b /usr/local/bin || sudo ./aws/install
aws --version || true
