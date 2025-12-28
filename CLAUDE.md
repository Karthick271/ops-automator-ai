# MyServerSetup Server Setup - Claude AI Instructions

## Project Overview

This is a server automation toolkit for deploying web applications with SSL certificates on Ubuntu servers. The project automates server provisioning, SSL setup, and deployment workflows for the MyServerSetup platform.

**Supports two types of servers:**
1. **Java/Tomcat servers** - For Java web applications (account, drive, sign, seobot)
2. **Python/FastAPI servers** - For Python utilities with nginx reverse proxy (utility servers)

## Key Technologies

### Java Servers (Tomcat)
- **OS**: Ubuntu 24.04 LTS
- **Web Server**: Apache Tomcat 9 (with native SSL on port 8443)
- **Java**: OpenJDK 17
- **SSL**: Direct Tomcat SSL + iptables port forwarding (443→8443)
- **Database**: MySQL 8.0 (optional)

### Python Servers (FastAPI)
- **OS**: Ubuntu 24.04 LTS
- **Web Server**: nginx (reverse proxy with SSL termination)
- **Python**: Python 3.12 with venv
- **App Server**: Uvicorn (ASGI server for FastAPI)
- **SSL**: nginx handles SSL on port 443, proxies to app on port 8000

### Common
- **SSL**: Let's Encrypt (via Certbot with DigitalOcean DNS-01 challenge)
- **Automation**: Bash scripts

## Project Structure

```
server_setup/
├── CLAUDE.md                    # This file - AI assistant instructions
├── server_config.json           # Central configuration file
├── auto_deploy.sh           # Main orchestration script
├── setup_ssl_universal.sh      # Universal SSL setup (use this for new servers!)
├── setup_*.sh                  # Individual component setup scripts
├── deploy_*.sh                 # Deployment scripts
├── add_ssh_key_to_*.sh         # SSH key management
├── .dev_server_credentials     # Server credentials (gitignored)
├── .server_credentials         # Production credentials (gitignored)
└── static/                     # Static config files
```

## Servers in Use

### Java/Tomcat Servers
- **drivelocal.example.com** (1.2.3.4) - Local environment
- **dev.example.com** (37.27.197.56) - Development server
- **seobot.example.com** - SEO bot service
- **sign.example.com** - Digital signature service

### Python/FastAPI Servers
- **utilitylocal.example.com** (1.2.3.4) - Python utility server
  - FastAPI with Uvicorn (4 workers)
  - nginx reverse proxy
  - Port 8000 (app) → 443 (nginx SSL)

### Credentials Location
Each server has a `.{server}_server_credentials` file with:
- HOST, IP, USER, SSH_PORT

## Common Tasks

### 0. FIRST STEP: Check SSH Access (ALWAYS START HERE)

**Before doing ANYTHING on a server, check if you can SSH without password:**

```bash
# Test SSH connection
ssh root@<server_ip> 'echo "Connected successfully"'
```

**If it asks for password or connection fails:**

1. **Create SSH key script from template:**
   ```bash
   # Copy example template
   cp add_ssh_key_to_example.sh add_ssh_key_to_<server_name>.sh

   # Edit the file and replace:
   # SERVER_IP="YOUR_SERVER_IP"    → SERVER_IP="37.27.197.56"
   # SERVER_HOST="YOUR_SERVER_HOST" → SERVER_HOST="dev.example.com"
   ```

2. **Run the script (will ask for server password):**
   ```bash
   ./add_ssh_key_to_<server_name>.sh
   # Enter server password when prompted
   ```

3. **Script will automatically:**
   - Copy your SSH public key to server
   - Test the connection
   - Confirm passwordless access works

**Why this is important:**
- All automation scripts require passwordless SSH
- SSL setup will fail without it
- Deployment scripts need it
- Avoids password prompts during automation

**Note:** Server-specific SSH scripts are gitignored. Only `add_ssh_key_to_example.sh` is committed as template.

### 1. Setup SSL on New Server

#### For Java/Tomcat Servers

**IMPORTANT**: Use `setup_ssl_universal.sh` - it fixes all known issues automatically!

```bash
./setup_ssl_universal.sh <domain> <server_ip> [email]

# Example:
./setup_ssl_universal.sh dev.example.com 37.27.197.56 team@example.com
```

**What it does (automatically):**
1. Obtains Let's Encrypt SSL certificate via DNS challenge
2. **Fixes certificate permissions** (chmod 755/644) - critical fix!
3. Creates clean Tomcat server.xml with SSL connector on port 8443
4. **Sets up iptables port forwarding**: 443→8443, 80→443
5. Configures auto-renewal with Tomcat restart hook
6. Enables HTTP/2 support

**Why this script is better:**
- Old scripts had permission issues causing SSL handshake failures
- Old scripts didn't setup port forwarding (browser couldn't connect on port 443)
- Old scripts had XML formatting bugs in server.xml
- This script fixes ALL these issues in one run

#### For Python/FastAPI Servers

**See [FASTAPI_SSL_SETUP.md](FASTAPI_SSL_SETUP.md) for complete guide**

**Quick steps:**
1. Add SSH key: `./add_ssh_key_to_<server>.sh`
2. Install nginx: `apt-get install nginx`
3. Configure nginx reverse proxy with SSL
4. Configure renewal hook to restart nginx + app service
5. Fix Python dependencies if needed
6. Test: `curl -I https://<domain>`

**Key difference from Tomcat:**
- nginx handles SSL on port 443 (not iptables forwarding)
- nginx proxies to Python app on port 8000
- Renewal hook must restart both nginx AND app service

### 2. Add SSH Key to Server

```bash
./add_ssh_key_to_<server>.sh

# Example:
./add_ssh_key_to_dev.sh
```

### 3. Deploy Application

```bash
./deploy_remote.sh
```

## Critical SSL Setup Issues & Fixes

### Issue 1: Certificate Permission Error
**Symptom**: "cannot create new ssl" or "SSL_ERROR_SYSCALL"

**Root Cause**: `/etc/letsencrypt/archive/` has 700 permissions by default, Tomcat can't read certificates

**Fix** (automatically applied in setup_ssl_universal.sh):
```bash
chmod 755 /etc/letsencrypt/archive
chmod 755 /etc/letsencrypt/archive/$DOMAIN
chmod 644 /etc/letsencrypt/archive/$DOMAIN/*.pem
```

### Issue 2: Port 443 Connection Refused
**Symptom**: Browser shows "ERR_CONNECTION_REFUSED" or "can't reach this page"

**Root Cause**: Tomcat listens on 8443, but browsers expect 443. No port forwarding configured.

**Fix** (automatically applied in setup_ssl_universal.sh):
```bash
iptables -t nat -A PREROUTING -p tcp --dport 443 -j REDIRECT --to-port 8443
iptables -t nat -A PREROUTING -p tcp --dport 80 -j REDIRECT --to-port 443
netfilter-persistent save
```

### Issue 3: Duplicate SSLHostConfig Error
**Symptom**: "Multiple SSLHostConfig elements were provided for the host name [_default_]"

**Root Cause**: Old server.xml had commented-out SSL connectors that got uncommented multiple times

**Fix**: Use the clean server.xml template in setup_ssl_universal.sh (lines 42-64)

## Configuration Files

### server_config.json
Central configuration for which components to install. Supports presets:
- `full_stack` - Everything
- `web_server_only` - Java + Tomcat + SSL
- `ssl_only` - Just SSL setup
- `tomcat_only` - Just Tomcat

### Tomcat SSL Connector (Correct Configuration)
```xml
<Connector port="8443" protocol="HTTP/1.1" maxThreads="150" SSLEnabled="true">
    <UpgradeProtocol className="org.apache.coyote.http2.Http2Protocol" />
    <SSLHostConfig>
        <Certificate certificateFile="/etc/letsencrypt/archive/$DOMAIN/fullchain1.pem"
                     certificateKeyFile="/etc/letsencrypt/archive/$DOMAIN/privkey1.pem"
                     type="RSA" />
    </SSLHostConfig>
</Connector>
```

**Key points:**
- Use `/etc/letsencrypt/archive/$DOMAIN/fullchain1.pem` NOT `/etc/letsencrypt/live/` (symlink issues)
- Protocol must be `HTTP/1.1` (not `org.apache.coyote.http11.Http11NioProtocol`)
- Only ONE SSLHostConfig per connector

### SSL Auto-Renewal Hook
Location: `/etc/letsencrypt/renewal-hooks/deploy/restart-tomcat.sh`

```bash
#!/bin/bash
systemctl restart tomcat 2>/dev/null || systemctl restart tomcat9 2>/dev/null
logger "SSL certificate renewed for $(hostname), Tomcat restarted"
```

This automatically restarts Tomcat after certificate renewal.

## DigitalOcean DNS API

SSL certificates use DNS-01 challenge with DigitalOcean API.

**API Token**: `dop_v1_tmptestggggggggggggggjjjjjiyiydryt68tig`

Token is stored on server at: `/root/.secrets/digitalocean_token`

## Debugging Commands

### Check SSL Certificate
```bash
ssh root@<server_ip> 'certbot certificates'
```

### Test Auto-Renewal
```bash
ssh root@<server_ip> 'certbot renew --dry-run'
```

### Check Tomcat Logs
```bash
ssh root@<server_ip> 'tail -100 /opt/tomcat/latest/logs/catalina.out'
```

### Verify Port Forwarding
```bash
ssh root@<server_ip> 'iptables -t nat -L PREROUTING -n -v'
```

### Check Listening Ports
```bash
ssh root@<server_ip> 'netstat -tulpn | grep -E "8080|8443"'
```

### Test SSL Connection
```bash
# Local (on server)
ssh root@<server_ip> 'curl -k -I https://localhost:8443'

# External
curl -I https://<domain>
```

## Git Workflow

Current branch: `production`

**Files to COMMIT (examples/templates only):**
- ✓ `add_ssh_key_to_example.sh` - Template for SSH key setup
- ✓ `setup_ssl_universal.sh` - Universal SSL setup script
- ✓ `CLAUDE.md` - Master instructions
- ✓ `BACKUP_GUIDE.md` - Backup procedures
- ✓ `TOMCAT_TROUBLESHOOTING.md` - Troubleshooting guide
- ✓ `.gitignore` - Ignore rules

**Files to NEVER commit (gitignored):**
- ✗ `add_ssh_key_to_*.sh` (except example.sh) - Server-specific
- ✗ `setup_ssl_for_*.sh` - Server-specific SSL scripts
- ✗ `.dev_server_credentials` - Credentials
- ✗ `.server_credentials` - Credentials
- ✗ `.*_server_credentials` - All credential files
- ✗ `*.backup*` - Backup files
- ✗ `tomcat-backup-*.tar.gz` - Backup archives
- ✗ `*.log` - Log files

**Why gitignore server-specific files:**
1. Avoid duplicate scripts with hardcoded IPs
2. Keep repository clean and generic
3. Prevent credential leaks
4. Use templates instead (add_ssh_key_to_example.sh)

**To create server-specific scripts:**
```bash
# Copy template
cp add_ssh_key_to_example.sh add_ssh_key_to_newserver.sh

# Edit with server details
nano add_ssh_key_to_newserver.sh

# Use it (gitignored automatically)
./add_ssh_key_to_newserver.sh
```

## When Working on This Project

### For SSL Issues:
1. **Always check certificate permissions first** - this is the #1 cause of failures
2. **Verify port forwarding** - browsers expect port 443, not 8443
3. **Check server.xml for duplicates** - only one SSL connector allowed
4. **Use setup_ssl_universal.sh** for new servers - it handles all edge cases

### For New Server Setup:
1. Add SSH key: `./add_ssh_key_to_<server>.sh`
2. Run SSL setup: `./setup_ssl_universal.sh <domain> <ip>`
3. Verify: `curl -I https://<domain>`

### For Troubleshooting Server Issues:

**Step 0: Check SSH Access FIRST**
```bash
# Can you connect to server?
ssh root@<server> 'echo "Connected"'
```
- If password prompt → Run `./add_ssh_key_to_<server>.sh` or create from `add_ssh_key_to_example.sh`
- If connection refused → Check server IP, firewall, server is running
- If works → Proceed to Tomcat troubleshooting

**Tomcat Troubleshooting (ALWAYS follow this order):**

1. **Check Tomcat Status FIRST**
   ```bash
   ssh root@<server> 'systemctl status tomcat'
   ```
   - Is it running? Stopped? Failed?
   - If stopped/failed, proceed to step 2

2. **Check Tomcat Logs (MOST COMMON ISSUES HERE)**
   ```bash
   ssh root@<server> 'tail -100 /opt/tomcat/latest/logs/catalina.out'
   ```
   - Look for errors, exceptions, stack traces
   - 90% of issues show here

3. **Check Tomcat User Permissions (VERY COMMON)**
   ```bash
   ssh root@<server> 'ls -la /opt/tomcat/latest/conf/server.xml'
   ssh root@<server> 'ls -la /opt/tomcat/latest/webapps/'
   ```
   - Files should be owned by tomcat user
   - Common fix: `chown -R tomcat:tomcat /opt/tomcat/latest/`

4. **Check Journal Logs (RARE - only if catalina.out is empty)**
   ```bash
   ssh root@<server> 'journalctl -u tomcat -n 100 --no-pager'
   ```
   - System-level startup failures
   - Service configuration issues

5. **Webapp Crash Issues**
   - **Solution**: Deploy new build/WAR file
   - Backup old WAR first: `cp app.war app.war.backup-$(date +%Y%m%d-%H%M%S)`
   - Deploy fresh build
   - Restart Tomcat

6. **Last Resort: Kill Java Process (VERY RARE)**
   ```bash
   ssh root@<server> 'killall -9 java'
   ssh root@<server> 'systemctl start tomcat'
   ```
   - **WARNING**: Only use if Tomcat won't stop normally
   - Can cause data corruption
   - Use only in emergency

### For SSL Issues:
1. Verify certificate permissions (755/644)
2. Check iptables rules
3. Test ports with `netstat`

## Best Practices

### 1. BACKUP EVERYTHING - NEVER Delete or Modify Without Backup!

**Critical Rule**: Before modifying or deleting ANY file, create timestamped backup first!

```bash
# ALWAYS do this before modifying
cp file.xml file.xml.backup-$(date +%Y%m%d-%H%M%S)

# Examples:
cp server.xml server.xml.backup-20251201-143022
cp system.properties system.properties.bak-20251201-143022
cp tomcat-users.xml tomcat-users.xml.backup-$(date +%Y%m%d-%H%M%S)
```

**Why timestamped backups?**
- Multiple backups preserved (20251201-120000, 20251201-130000, etc.)
- Easy to identify when backup was created
- Can rollback to specific point in time
- Never overwrites old backups

**What to backup:**
- `server.xml` - before ANY Tomcat config change
- `setenv.sh` - before changing JVM options, memory settings
- `*.properties` - before modifying any properties file
- `web.xml`, `context.xml` - before webapp changes
- Database config files
- SSL certificates (though Let's Encrypt auto-renews)
- WAR files - before deploying new build

**Scripts automatically create backups:**
- `setup_ssl_universal.sh` creates `server.xml.backup-YYYYMMDD-HHMMSS`
- Always check backup exists before proceeding

### 2. Test on Dev Server First
Use dev.example.com for testing before production

### 3. Use Universal Script
`setup_ssl_universal.sh` has all fixes built-in

### 4. Verify After Deployment
Always test HTTPS connection: `curl -I https://<domain>`

### 5. Check Renewal Hooks
Ensure Tomcat restarts after certificate renewal

### 6. Keep Multiple Backups
Don't delete old backups - disk space is cheap, downtime is expensive

### 7. Document Changes
Note what was changed and why in commit messages or logs

## Recent Fixes Applied

### dev.example.com (2025-12-01)
- ✓ Fixed certificate permissions (755/644)
- ✓ Added port forwarding (443→8443)
- ✓ Fixed server.xml duplicate SSLHostConfig
- ✓ Verified auto-renewal working
- ✓ HTTP/2 enabled

### utilitylocal.example.com (2025-12-01)
- ✓ Configured nginx reverse proxy with SSL
- ✓ Fixed Python dependencies (werkzeug, flask, texttoimage, tiktoken)
- ✓ Fixed permission issues (/home/my_server_setup log directory)
- ✓ Configured auto-renewal hook for nginx + utility.service
- ✓ Verified HTTPS working with FastAPI

## Documentation

### Critical Guides (Read First)
- **`BACKUP_GUIDE.md`** - **READ THIS FIRST!** Critical backup procedures
- **`TOMCAT_TROUBLESHOOTING.md`** - Complete Tomcat debugging guide (step-by-step)

### Setup Guides
- **`FASTAPI_SSL_SETUP.md`** - **Python/FastAPI SSL setup with nginx** (for utility servers)
- `CLAUDE.md` - This file - Master AI instructions
- `SSL_SETUP_DEV.md` - SSL setup guide for dev server (Tomcat)
- `PYTHON_SETUP_MANUAL.md` - Python application setup guide

### Reference Docs
- `SSL_FIX_SUMMARY.md` - Summary of all fixes applied
- `DEPLOYMENT_STATUS.md` - Deployment status tracking
- `QUICK_REFERENCE.md` - Quick command reference

## Contact

**Team Email**: team@example.com
**SSL Certificate Email**: team@example.com

---

## For Claude AI: Key Reminders

### CRITICAL: ALWAYS BACKUP BEFORE MODIFYING OR DELETING

**⚠️ NEVER modify or delete files without creating backups first!**

**Backup Naming Convention (use timestamped backups):**
```bash
# Good - timestamped backup
cp server.xml server.xml.backup-$(date +%Y%m%d-%H%M%S)
cp server.xml server.xml.backup-20251201-143022

# Also acceptable
cp server.xml server.xml.bak
cp config.properties config.properties.backup

# For Tomcat
cp /opt/tomcat/latest/conf/server.xml /opt/tomcat/latest/conf/server.xml.backup-$(date +%Y%m%d-%H%M%S)
```

**Before ANY modification, ALWAYS:**
1. Create timestamped backup: `file.backup-YYYYMMDD-HHMMSS`
2. Verify backup exists: `ls -la file.backup-*`
3. Then modify/delete the original
4. Keep multiple backups (don't overwrite old backups)

**Examples:**
```bash
# Modifying server.xml
cp /opt/tomcat/latest/conf/server.xml /opt/tomcat/latest/conf/server.xml.backup-$(date +%Y%m%d-%H%M%S)
# Now safe to modify server.xml

# Modifying system.properties
cp system.properties system.properties.backup-$(date +%Y%m%d-%H%M%S)
# Now safe to modify system.properties

# Deleting old files
cp old_config.xml old_config.xml.backup-$(date +%Y%m%d-%H%M%S)
# Now safe to delete old_config.xml
```

**The `setup_ssl_universal.sh` script does this automatically:**
```bash
cp server.xml server.xml.backup-$(date +%Y%m%d-%H%M%S)
```

### SSL Setup Reminders

1. **SSL Setup**: ALWAYS use `setup_ssl_universal.sh` - it has ALL fixes
2. **Certificate Permissions**: CRITICAL - must be 755/644 or SSL fails
3. **Port Forwarding**: Required for browser access on port 443
4. **server.xml**: Use clean template, avoid duplicates, **BACKUP FIRST**
5. **Backups**: ALWAYS create timestamped backups before modifying ANY file
6. **Testing**: Always verify with `curl -I https://<domain>` after setup
7. **Tokens**: Keep responses concise to minimize token usage
8. **Documentation**: Create brief, actionable markdown docs

### SSH Access Reminders

**BEFORE doing ANY server work, check SSH access:**
1. Test connection: `ssh root@<server> 'echo "OK"'`
2. If password prompt or failure:
   - Copy template: `cp add_ssh_key_to_example.sh add_ssh_key_to_newserver.sh`
   - Edit SERVER_IP and SERVER_HOST
   - Run script: `./add_ssh_key_to_newserver.sh` (will ask password once)
3. Script automatically adds key and tests connection
4. All automation requires passwordless SSH access

**Important:**
- Server-specific SSH scripts are gitignored
- Only commit `add_ssh_key_to_example.sh` as template
- Never commit `*_server_credentials` files

### Tomcat Troubleshooting Reminders

**Step 0: Check SSH first** (see above)

**ALWAYS follow this order (see TOMCAT_TROUBLESHOOTING.md for details):**
1. Check Tomcat status: `systemctl status tomcat`
2. Check Tomcat logs: `tail -100 /opt/tomcat/latest/logs/catalina.out` (90% of issues here)
3. Check permissions: `chown -R tomcat:tomcat /opt/tomcat/latest/`
4. Check journal logs: `journalctl -u tomcat -n 100` (rare - only if catalina.out empty)
5. Deploy new WAR: For webapp crashes (backup old WAR first!)
6. Kill Java: `killall -9 java` (VERY RARE - last resort only!)

**Important files to backup:**
- `server.xml` - before ANY config change
- `setenv.sh` - before changing JVM memory/options
- WAR files - before deploying new build
