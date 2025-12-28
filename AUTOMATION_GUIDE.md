# Server Setup Automation Guide

**Complete automation for remote server installation and management**

---

## Table of Contents

1. [Quick Start](#quick-start)
2. [Automation Pattern](#automation-pattern)
3. [Available Scripts](#available-scripts)
4. [Step-by-Step Workflows](#step-by-step-workflows)
5. [Troubleshooting](#troubleshooting)

---

## Quick Start

### First Time Setup

```bash
# 1. Add SSH key to server (one time only)
./add_ssh_key_to_server.sh

# 2. Deploy and install everything
./deploy_remote_wrapper.sh --install-all

# 3. Verify installation
./verify_server.sh
```

### That's it! Your server is ready.

---

## Automation Pattern

All scripts follow this consistent 5-step pattern:

```
┌─────────────────────────────────────┐
│ 1. Check SSH Connection            │  ← Automated check
├─────────────────────────────────────┤
│ 2. Verify Prerequisites             │  ← Automated check
├─────────────────────────────────────┤
│ 3. Execute Installation             │  ← Automated execution
├─────────────────────────────────────┤
│ 4. Verify Installation              │  ← Automated verification
├─────────────────────────────────────┤
│ 5. Report Status                    │  ← Clear status report
└─────────────────────────────────────┘
```

---

## Available Scripts

### Core Automation Scripts

| Script | Purpose | When to Use |
|--------|---------|-------------|
| `add_ssh_key_to_server.sh` | Setup SSH key authentication | **First time only** |
| `deploy_remote_wrapper.sh` | Deploy and install software | **Main deployment script** |
| `verify_server.sh` | Verify all services | **After installation or anytime** |
| `uninstall_all.sh` | Remove all software | **Clean reinstall** |

### Helper Scripts

| Script | Purpose |
|--------|---------|
| `menu.sh` | Interactive menu for local setup |
| `check_config.sh` | Validate configuration files |
| `auto_deploy.sh` | Core installation engine |

---

## Step-by-Step Workflows

### Workflow 1: New Server Setup (First Time)

```bash
# Step 1: Configure server details
nano .server_credentials
# Set: IP=1.2.3.4
#      USER=root

# Step 2: Add SSH key
./add_ssh_key_to_server.sh
# ✓ Prompts for password once
# ✓ Sets up passwordless SSH
# ✓ Tests connection

# Step 3: Deploy everything
./deploy_remote_wrapper.sh --install-all
# ✓ Checks SSH automatically
# ✓ Copies all files
# ✓ Installs Java, MySQL, Tomcat
# ✓ Verifies installation
# ✓ Reports status

# Step 4: Verify (optional)
./verify_server.sh
# ✓ Shows all service status
# ✓ Displays ports
# ✓ Checks disk/memory

# Done! ✓
```

**Expected output:**
```
✓ SSH connection successful
✓ Files deployed successfully
✓ Software installed successfully
✓ Java installed
✓ Tomcat running
✓ MySQL running
```

---

### Workflow 2: Minimal Installation (Java + Tomcat Only)

```bash
# If SSH key already added:
./deploy_remote_wrapper.sh --minimal

# First time (no SSH key):
./add_ssh_key_to_server.sh
./deploy_remote_wrapper.sh --minimal
```

**Installs:**
- ✓ Java 17
- ✓ Tomcat 9
- ✗ MySQL (skipped)
- ✗ SSL (skipped)

---

### Workflow 3: Individual Components

```bash
# Install only Java
./deploy_remote_wrapper.sh --install-java

# Install only MySQL
./deploy_remote_wrapper.sh --install-mysql

# Install only Tomcat
./deploy_remote_wrapper.sh --install-tomcat

# Install only SSL
./deploy_remote_wrapper.sh --install-ssl
```

---

### Workflow 4: Clean Reinstall

```bash
# 1. Remove everything
scp uninstall_all.sh root@1.2.3.4:/tmp/
ssh root@1.2.3.4 "bash /tmp/uninstall_all.sh --confirm"

# 2. Fresh install
./deploy_remote_wrapper.sh --install-all

# 3. Verify
./verify_server.sh
```

---

### Workflow 5: Verify Server Status

```bash
# Quick verification
./verify_server.sh

# Detailed verification (includes logs)
./verify_server.sh --detailed
```

**Shows:**
- ✓ Java version
- ✓ MySQL status
- ✓ Tomcat status
- ✓ Listening ports
- ✓ JAR files count
- ✓ SSL certificates
- ✓ Disk usage
- ✓ Memory usage

---

## Configuration

### Server Credentials File

Edit `.server_credentials`:

```bash
HOST=drivelocal.example.com
IP=1.2.3.4
USER=root
SSH_PORT=22
```

All scripts automatically use this file.

---

## Automation Features

### Smart SSH Checking

**Before** running any operation:
```
[1/5] Checking SSH connection to root@1.2.3.4
✓ SSH connection successful
```

**If SSH fails:**
```
✗ SSH connection failed
⚠ SSH key not configured or connection refused

Run this command to add SSH key:
  ./add_ssh_key_to_server.sh
```

### Automatic Verification

After installation, scripts automatically verify:
- ✓ Services are running
- ✓ Ports are listening
- ✓ Files are deployed
- ✓ Configuration is correct

### Clear Status Reports

Every script provides:
- Step-by-step progress
- Success/failure indicators
- Next steps suggestions
- Troubleshooting hints

---

## Installation Options

### Full Stack

```bash
./deploy_remote_wrapper.sh --install-all
```

**Installs:**
- Java 17
- MySQL 8.0
- Tomcat 9
- SSL (if DNS configured)
- Tomcat JARs
- System utilities

---

### Minimal (Recommended for Development)

```bash
./deploy_remote_wrapper.sh --minimal
```

**Installs:**
- Java 17
- Tomcat 9
- Tomcat JARs

---

### Individual Components

```bash
# Java only
./deploy_remote_wrapper.sh --install-java

# MySQL only
./deploy_remote_wrapper.sh --install-mysql

# Tomcat only
./deploy_remote_wrapper.sh --install-tomcat

# SSL only (requires DNS)
./deploy_remote_wrapper.sh --install-ssl
```

---

## Troubleshooting

### Problem: SSH Connection Failed

**Error:**
```
✗ SSH connection failed
```

**Solution:**
```bash
# Add SSH key
./add_ssh_key_to_server.sh

# Or manually add key
ssh-copy-id root@1.2.3.4
```

---

### Problem: Installation Failed

**Solution:**
```bash
# 1. Check what went wrong
./verify_server.sh --detailed

# 2. View server logs
ssh root@1.2.3.4
tail -f /opt/tomcat/latest/logs/catalina.out

# 3. Try clean reinstall
./uninstall_all.sh --confirm
./deploy_remote_wrapper.sh --install-all
```

---

### Problem: Services Not Running

**Solution:**
```bash
# SSH to server
ssh root@1.2.3.4

# Check service status
systemctl status tomcat mysql

# Restart services
systemctl restart tomcat
systemctl restart mysql

# Check logs
journalctl -u tomcat -n 50
journalctl -u mysql -n 50
```

---

### Problem: Can't Verify Server

**Solution:**
```bash
# Test SSH first
ssh root@1.2.3.4 "echo OK"

# If OK, run verification
./verify_server.sh

# Check specific service
ssh root@1.2.3.4 "systemctl status tomcat"
```

---

## Best Practices

### 1. Always Use Automation Scripts

**Good:**
```bash
./deploy_remote_wrapper.sh --install-all
```

**Avoid:**
```bash
ssh root@server
cd /tmp
wget ...
./install.sh
```

### 2. Verify After Every Installation

```bash
./deploy_remote_wrapper.sh --install-all
./verify_server.sh  # ← Always do this!
```

### 3. Use SSH Keys (Not Passwords)

```bash
# One time setup
./add_ssh_key_to_server.sh

# Then all scripts work automatically (no password prompts)
```

### 4. Keep Credentials File Updated

```bash
# Update when server changes
nano .server_credentials

# All scripts automatically use new settings
```

---

## Quick Reference

### Most Common Commands

```bash
# First time setup
./add_ssh_key_to_server.sh

# Install everything
./deploy_remote_wrapper.sh --install-all

# Verify server
./verify_server.sh

# Clean reinstall
./uninstall_all.sh --confirm && ./deploy_remote_wrapper.sh --install-all
```

### Get Help

```bash
# Show deployment options
./deploy_remote_wrapper.sh --help

# Show verification options
./verify_server.sh --help

# Show uninstall options
./uninstall_all.sh --help
```

---

## Advanced Usage

### Custom Configuration

```bash
# 1. Edit server config
nano server_config.json

# 2. Validate config
./check_config.sh server_config.json

# 3. Deploy with custom config
./deploy_remote_wrapper.sh --install-all
```

### Multiple Servers

```bash
# Server 1
IP=192.168.1.100 ./deploy_remote_wrapper.sh --install-all

# Server 2
IP=192.168.1.101 ./deploy_remote_wrapper.sh --install-all

# Verify both
IP=192.168.1.100 ./verify_server.sh
IP=192.168.1.101 ./verify_server.sh
```

---

## Summary

### The Pattern

```
1. Configure → .server_credentials
2. SSH Setup → ./add_ssh_key_to_server.sh
3. Deploy    → ./deploy_remote_wrapper.sh --install-all
4. Verify    → ./verify_server.sh
```

### Key Features

- ✓ **Automated** - No manual steps
- ✓ **Smart** - Checks SSH before running
- ✓ **Safe** - Verifies after installation
- ✓ **Clear** - Shows status at every step
- ✓ **Fast** - Optimized for speed
- ✓ **Flexible** - Install what you need

---

**Last Updated:** 2025-11-13
