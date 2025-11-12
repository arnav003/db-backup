# Automated MySQL Backup + AWS S3 (WSL)

This project provides a Bash script to dump MySQL databases (via `mysqldump`), compress the dump, and upload it to AWS S3. It is designed to run inside WSL (Windows Subsystem for Linux) so you can develop and run a Linux-style backup on a Windows machine.

## What I'll help you set up

- Enable WSL (PowerShell commands)
- Install Ubuntu distribution
- Install required packages inside WSL (mysql client, awscli, gzip)
- Configure AWS credentials or profile
- Use the provided `mysql_backup.sh` script

## Files added

- `mysql_backup.sh` — main backup script (make executable)
- `.env.example` — example configuration
- `README.md` — this file
- `logrotate/mysql_backup` — example logrotate configuration

## Quick plan (high level)

1. Install and configure WSL + Ubuntu.
2. Open the Ubuntu shell and install dependencies.
3. Copy `.env.example` to `.env` and edit credentials.
4. Run the script manually and verify S3 upload and logs.
5. Add a cron job or systemd timer to schedule backups.

## 1) Enable WSL and install Ubuntu (PowerShell - run as Administrator)

```powershell
# Enable WSL and set WSL 2 as default
wsl --install -d Ubuntu
# If `wsl --install` is not available on older Windows 10 builds, use:
# dism.exe /online /enable-feature /featurename:Microsoft-Windows-Subsystem-Linux /all /norestart
# dism.exe /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart
# Then download and install a distro from Microsoft Store or run:
# wsl --install -d Ubuntu-20.04
```

After installation, launch Ubuntu from the Start menu and set up your Linux user account.

## 2) Install dependencies inside WSL (Ubuntu/Debian)

Open the installed Ubuntu shell and run:

```bash
sudo apt update; sudo apt upgrade -y
sudo apt install -y mysql-client gzip python3-pip unzip
# Install AWS CLI v2 (recommended) - simplest using apt (may be v1):
sudo apt install -y awscli
# Or install AWS CLI v2 via the official bundle (optional):
# curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
# unzip awscliv2.zip; sudo ./aws/install
```

Verify commands:

```bash
which mysqldump; mysqldump --version
which aws; aws --version
which gzip
```

## 3) Configure AWS credentials

Either run `aws configure` to create the default profile, or set environment variables / use an AWS profile. For `aws configure`:

```bash
aws configure
# enter AWS Access Key, Secret, default region
```

Alternatively, you can set `AWS_PROFILE` in `.env` and create that profile with `aws configure --profile myprofile`.

## 4) Configure the script

Copy `.env.example` to `.env` in the same directory as `mysql_backup.sh` and edit values (DB user/pass, S3 bucket, retention, etc.).

Make script executable:

```bash
chmod +x mysql_backup.sh
```

Run it manually:

```bash
./mysql_backup.sh
```

Check log file (default `/var/log/mysql_backup.log` or fallback to `~/mysql_backup.log`).

## 5) Scheduling

- Cron (if cron is available in your WSL distro): `crontab -e` and add a line like:

```cron
0 2 * * * /home/<user>/db-backup/mysql_backup.sh >> /home/<user>/db-backup/cron.log 2>&1
```

- Systemd timers (some WSL versions support systemd now). I'll provide an example if you want that.

## Security notes

- Prefer IAM roles (EC2) or AWS profiles over storing credentials in plain text.
- The script uses `MYSQL_PWD` only for the child `mysqldump` process; for production consider a `.my.cnf` with restricted permissions or a secret manager.

## Next steps I can do for you

- Walk through enabling WSL on your specific Windows build.
- Customize the script for per-database backups, GPG encryption, or email notifications.
- Add systemd timer and logrotate config and test cron in WSL.

Reply with "start WSL setup" and I'll walk through the exact commands for your machine and then help you run the first backup interactively.