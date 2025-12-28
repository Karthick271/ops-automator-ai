# Deploy to Server - Simple Guide

## Method 1: Using Git (Recommended)

### Step 1: Commit Your Changes (On Local Machine)
```bash
cd /home/my_server_setup/Documents/my_server_setup/Development/server_setup

# Add all new files
git add .

# Commit
git commit -m "Add flexible server setup with presets"

# Push to your repository
git push origin production
```

### Step 2: Pull on Server
```bash
# SSH into your server
ssh user@your-server-ip

# Navigate to server_setup directory
cd /path/to/server_setup

# Pull latest changes
git pull origin production

# Make scripts executable
chmod +x *.sh

# Install jq (if not installed)
sudo apt-get update
sudo apt-get install -y jq
```

### Step 3: Run Setup on Server
```bash
# For Java setup only
./menu.sh java

# Or use preset directly
./auto_deploy.sh --preset java_only

# Or interactive menu
./menu.sh
# Then choose option 6 (Install Java only)
```

---

## Method 2: Using SCP (Copy Files Directly)

### Step 1: Copy Files to Server
```bash
# From your local machine
cd /home/my_server_setup/Documents/my_server_setup/Development

# Copy entire server_setup directory to server
scp -r server_setup/ user@your-server-ip:/tmp/

# Or use rsync (better for large transfers)
rsync -avz --progress server_setup/ user@your-server-ip:/tmp/server_setup/
```

### Step 2: Setup on Server
```bash
# SSH into server
ssh user@your-server-ip

# Move to desired location (optional)
sudo mv /tmp/server_setup /opt/server_setup
cd /opt/server_setup

# Make scripts executable
chmod +x *.sh

# Install jq
sudo apt-get update
sudo apt-get install -y jq
```

### Step 3: Run Java Setup
```bash
# Simple way
./menu.sh java

# Or
./auto_deploy.sh --preset java_only
```

---

## Method 3: Using Tar Archive (For Multiple Servers)

### Step 1: Create Archive (Local Machine)
```bash
cd /home/my_server_setup/Documents/my_server_setup/Development

# Create compressed archive
tar -czf server_setup_package.tar.gz server_setup/

# Copy to server
scp server_setup_package.tar.gz user@your-server-ip:/tmp/
```

### Step 2: Extract and Setup (On Server)
```bash
# SSH into server
ssh user@your-server-ip

# Extract archive
cd /opt
sudo tar -xzf /tmp/server_setup_package.tar.gz

# Go to directory
cd server_setup

# Make executable
chmod +x *.sh

# Install jq
sudo apt-get update
sudo apt-get install -y jq

# Run Java setup
./menu.sh java
```

---

## Quick Commands for Java Setup

Once files are on the server, run ONE of these:

```bash
# Method 1: Super simple
./menu.sh java

# Method 2: Using preset
./auto_deploy.sh --preset java_only

# Method 3: Interactive menu
./menu.sh
# Then press 6 for Java only
```

---

## Complete Example: Git Method

```bash
# === ON LOCAL MACHINE ===
cd /home/my_server_setup/Documents/my_server_setup/Development/server_setup
git add .
git commit -m "Add flexible setup system"
git push origin production

# === ON SERVER ===
ssh user@your-server-ip
cd /path/to/server_setup
git pull origin production
chmod +x *.sh
sudo apt-get install -y jq
./menu.sh java
```

---

## Complete Example: SCP Method

```bash
# === ON LOCAL MACHINE ===
cd /home/my_server_setup/Documents/my_server_setup/Development
scp -r server_setup/ user@your-server-ip:/tmp/

# === ON SERVER ===
ssh user@your-server-ip
sudo mv /tmp/server_setup /opt/server_setup
cd /opt/server_setup
chmod +x *.sh
sudo apt-get install -y jq
./menu.sh java
```

---

## After Transfer Checklist

On the server, verify everything:

```bash
# Check files are present
ls -la *.sh *.json *.md

# Validate config
./check_config.sh server_config.json

# Test help
./menu.sh --help

# Run Java setup
./menu.sh java
```

---

## Common Issues

### Issue 1: Permission Denied
```bash
# Solution: Make scripts executable
chmod +x *.sh
```

### Issue 2: jq not found
```bash
# Solution: Install jq
sudo apt-get update
sudo apt-get install -y jq
```

### Issue 3: Git not syncing
```bash
# Check git status
git status

# Pull latest
git pull origin production

# Force sync if needed
git fetch --all
git reset --hard origin/production
```

---

## Different Setups After Transfer

### Java Only
```bash
./menu.sh java
```

### Java + Tomcat
```bash
./menu.sh minimal
```

### Full Web Server (Java + Tomcat + SSL)
```bash
./menu.sh web
```

### Everything
```bash
./menu.sh full
```

---

## Tips

1. **Use Git if possible** - Easier to update in the future
2. **Always run chmod +x *.sh** after transfer
3. **Install jq first** - Required for JSON parsing
4. **Test with --help** before running actual setup
5. **Use check_config.sh** to check your configuration

---

## Quick Reference

| Task | Command |
|------|---------|
| Copy to server | `scp -r server_setup/ user@server:/tmp/` |
| Make executable | `chmod +x *.sh` |
| Install jq | `sudo apt-get install -y jq` |
| Setup Java | `./menu.sh java` |
| Setup Java + Tomcat | `./menu.sh minimal` |
| Interactive menu | `./menu.sh` |
