# CloudByte Server Handbook

## 1. Server overview

The CloudByte server is a Vagrant-based Linux environment running Amazon Linux 2023. It is used to practise Linux server administration, user and group management, permissions, backup automation, user onboarding, and deployment preparation for AWS EC2.

| Item | Details |
| :--- | :--- |
| Hostname | `cloudbyte` |
| Operating system | Amazon Linux 2023 |
| Kernel | `6.1.155-176.282.amzn2023.x86_64` |
| Environment | Vagrant virtual machine |
| Shared project directory | `/vagrant` |
| Shared data directory | `/shared` |
| Backup directory | `/shared/backups` |
| Log directory | `/logs` |
| Project scripts | `/vagrant/scripts/` |

The `/vagrant` directory connects the project files on the host computer to the virtual machine. This allows scripts and documentation to be edited on the host and executed inside Vagrant.

**Why this matters:** The Vagrant environment provides a consistent Linux server for practising and testing administration tasks before deploying to a real AWS EC2 instance.

## 2. Users and groups

The following table documents the departments, their members, group names, and access levels.

| **Department** | **Members**                  | **Group**     | **Access level**                                                            |
| :------------- | :--------------------------- | :------------ | :-------------------------------------------------------------------------- |
| Engineering    | alice, bob, carol, dave      | `engineering` | Read/write to `/shared/engineering`                                         |
| Marketing      | emma, frank, grace           | `marketing`   | Read/write to `/shared/marketing`                                           |
| Operations     | henry, iris, jack, kate, leo | `operations`  | Read/write to `/shared/operations`                                          |
| Admins         | kate, leo                    | `admins`      | Write to the company-wide folders (`/shared/company-docs`, `/logs/reports`) |

The team groups separate department access. Kate and Leo are members of both the Operations and Admins groups.

**Why this matters:** Group-based access makes it possible to manage permissions for entire departments instead of configuring access for every user individually.

## 3. Server layout

The following directory structure contains the shared team folders, company-wide documents, backups, dropbox, and logs.

```text
/shared/
├── engineering/       root:engineering   2770
├── marketing/         root:marketing     2770
├── operations/        root:operations    2770
├── company-docs/      root:admins        775
├── backups/           root:admins        2770
└── dropbox/           root:admins        1773

/logs/                 root:admins        2775
└── reports/           root:admins        775
```

| Directory | Owner:Group | Mode | Purpose |
| :--- | :--- | :--- | :--- |
| `/shared` | root:root | 755 | Main shared directory |
| `/shared/engineering` | root:engineering | 2770 | Engineering team files |
| `/shared/marketing` | root:marketing | 2770 | Marketing team files |
| `/shared/operations` | root:operations | 2770 | Operations team files |
| `/shared/company-docs` | root:admins | 775 | Company-wide documentation |
| `/shared/backups` | root:admins | 2770 | Backup archives |
| `/shared/dropbox` | root:admins | 1773 | Shared dropbox with sticky bit |
| `/logs` | root:admins | 2775 | Server log directory |
| `/logs/reports` | root:admins | 775 | Administrative reports |

The setgid bit (`2`) on the team directories ensures that new files inherit the directory's group. The sticky bit (`1`) on `/shared/dropbox` restricts who can delete or rename files in that directory.

**Note:** The current modes `775` and `2775` also grant read and execute permissions to users outside the owning group. The actual permissions therefore do not restrict these directories exclusively to Admins.

**Why this matters:** A clearly defined directory structure and permission model help protect shared files and keep team data organised.

## 4. Scripts inventory

The project contains four main scripts and five verification scripts.

### Main scripts

| Script | Purpose | Execution / trigger |
| :--- | :--- | :--- |
| `scripts/onboard-user.sh` | Creates users, sets a temporary password, adds users to a team group, and forces a password change at first login. Supports CSV input and dry-run mode. | Manual, with `sudo` |
| `scripts/backup-shared.sh` | Creates a date-stamped compressed archive of `/shared`, excluding `/shared/backups` itself. | Daily cron job at 02:00 or manual |
| `scripts/cleanup-backups.sh` | Deletes backup archives older than seven days. Supports `--preview` to show files without deleting them. | Weekly cron job on Sunday at 03:00 or manual |
| `scripts/deploy-to-ec2.sh` | Transfers the scripts, data directory, and EC2 verifier to the configured AWS EC2 host using SSH and SCP. Supports `--dry-run`. | Manual, when deploying to EC2 |

### Verification scripts

| Script | What it checks |
| :--- | :--- |
| `verify-foundations.sh` | Checks the department groups, user memberships, directory ownership and permissions, and the server setup log. |
| `verify-permissions.sh` | Checks team directory permissions, group inheritance, dropbox ownership and sticky bit, file extensions, and the presence of the word `ERROR` in a file under `/shared`. |
| `verify-onboarding.sh` | Checks the onboarding script, CSV input, root protection, help output, dry-run behaviour, user creation, group membership, and idempotency. |
| `verify-backup.sh` | Checks backup directories, backup and cleanup scripts, archive contents, cron entries, log redirection, and whether `crond` is active. |
| `verify-ec2.sh` | Checks the Section 6 EC2 deployment deliverables, including users, groups, directories, documentation, scripts, cron configuration, and cleanup behaviour. |

`verify-ec2.sh` is intended for the EC2 environment. It expects an EC2-style repository path and checks for an EC2 cron path. It should not be treated as the normal Vagrant self-check.

**Why this matters:** Keeping the scripts inventory makes it clear which tasks are automated, which are manual, and which checks can be used to verify the server configuration.

## 5. Scheduled jobs

Scheduled tasks are configured in the root user's crontab. The cron daemon `crond` is enabled and active.

| Schedule | Command | Log file | Purpose |
| :--- | :--- | :--- | :--- |
| Daily at 02:00 | `/vagrant/scripts/backup-shared.sh` | `/var/log/cloudbyte-backup.log` | Creates a compressed backup of `/shared` |
| Every Sunday at 03:00 | `/vagrant/scripts/cleanup-backups.sh` | `/var/log/cloudbyte-cleanup.log` | Removes backup archives older than seven days |

The actual root crontab entries are:

```cron
0 2 * * * /vagrant/scripts/backup-shared.sh >> /var/log/cloudbyte-backup.log 2>&1
0 3 * * 0 /vagrant/scripts/cleanup-backups.sh >> /var/log/cloudbyte-cleanup.log 2>&1
```
```cron in EC2 has a different path - be aware
0 2 * * * /home/ec2-user/cloud-course/linux-project/scripts/backup-shared.sh >> /var/log/cloudbyte-backup.log 2>&1
0 3 * * 0 /home/ec2-user/cloud-course/linux-project/scripts/cleanup-backups.sh >> /var/log/cloudbyte-cleanup.log 2>&1
```

The output redirection appends standard output and error messages to the corresponding log files.

**Why this matters:** Cron automates recurring maintenance tasks, while log files provide a record that can be inspected when troubleshooting.

## 6. Common operations

The following commands cover common administrative tasks in the Vagrant environment.

### Run a backup manually

```bash
sudo bash /vagrant/scripts/backup-shared.sh
```

### Preview old backups before deletion

```bash
sudo bash /vagrant/scripts/cleanup-backups.sh --preview
```

### Remove backups older than seven days

```bash
sudo bash /vagrant/scripts/cleanup-backups.sh
```

### Run the user onboarding script

```bash
sudo bash /vagrant/scripts/onboard-user.sh
```

### Run onboarding from a CSV file

```bash
sudo bash /vagrant/scripts/onboard-user.sh --csv /vagrant/data/new-hires.csv
```

### Test onboarding without creating users

```bash
sudo bash /vagrant/scripts/onboard-user.sh --csv /vagrant/data/new-hires.csv --dry-run
```

### Inspect root's scheduled jobs

```bash
sudo crontab -l
```

### Check the cron service

```bash
sudo systemctl status crond
```

### Inspect backup logs

```bash
sudo tail -n 50 /var/log/cloudbyte-backup.log
```

### Inspect cleanup logs

```bash
sudo tail -n 50 /var/log/cloudbyte-cleanup.log
```

### Check directory permissions

```bash
sudo ls -ld /shared/*
sudo ls -ld /logs /logs/reports
```

### Test the EC2 deployment without transferring files

Run this from the project root:

```bash
cd /vagrant
bash scripts/deploy-to-ec2.sh --dry-run
```

The dry run prints the SSH and SCP commands but does not transfer files.

**Why this matters:** Documented one-line commands make routine administration easier and reduce the risk of mistakes during maintenance.

## 7. Self-checks

The verification scripts are located in the project root directory `/vagrant`. They can be executed from the Vagrant shell.

| Command | What it verifies |
| :--- | :--- |
| `bash /vagrant/verify-foundations.sh` | Server foundations, groups, memberships, directory permissions, and setup log |
| `sudo bash /vagrant/verify-permissions.sh` | Team folder permissions, group inheritance, dropbox configuration, and file checks |
| `sudo bash /vagrant/verify-onboarding.sh` | User onboarding script, CSV processing, dry-run behaviour, and idempotency |
| `bash /vagrant/verify-backup.sh` | Backup configuration, archive contents, cron jobs, log redirection, and cron service |
| `bash /vagrant/verify-ec2.sh` | EC2 deployment configuration and Section 6 deliverables; intended for EC2 |

Each verification script reports successful checks as `PASS` and unsuccessful checks as `FAIL`. The final line displays the number of passed and failed checks.

Some verification scripts perform temporary test operations. For example, `verify-onboarding.sh` creates test users and removes them again. `verify-ec2.sh` creates an old test archive and runs the cleanup script. Run these checks only in the intended test environment.

**Why this matters:** Regular self-checks help detect configuration problems early and confirm that the server setup and automation behave as expected.