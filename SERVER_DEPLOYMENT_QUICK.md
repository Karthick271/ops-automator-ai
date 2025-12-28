# Server Deployment - Super Quick Guide

## 🚀 Fastest Way to Deploy and Setup Java

### Method 1: Automatic Deployment (Easiest!)

```bash
# === ON YOUR LOCAL MACHINE ===
cd /home/my_server_setup/Documents/my_server_setup/Development/server_setup

# Deploy everything to server automatically
./deploy_remote.sh user@your-server-ip

# Then SSH and run
ssh user@your-server-ip
cd /opt/server_setup
./init_java.sh
```

That's it! Java will be installed! ✅

---

### Method 2: Manual SCP (Also Easy)

```bash
# === ON YOUR LOCAL MACHINE ===
cd /home/my_server_setup/Documents/my_server_setup/Development

# Copy files to server
scp -r server_setup/ user@your-server-ip:/tmp/

# === SSH INTO SERVER ===
ssh user@your-server-ip

# Move to /opt and setup
sudo mv /tmp/server_setup /opt/server_setup
cd /opt/server_setup
chmod +x *.sh
sudo apt-get install -y jq

# Install Java
./init_java.sh
```

Done! ✅

---

### Method 3: Using Git (If Already in Git)

```bash
# === ON YOUR LOCAL MACHINE ===
cd /home/my_server_setup/Documents/my_server_setup/Development/server_setup
git add .
git commit -m "Add flexible setup"
git push origin production

# === ON SERVER ===
ssh user@your-server-ip
cd /path/to/server_setup
git pull origin production
chmod +x *.sh
sudo apt-get install -y jq

# Install Java
./init_java.sh
```

Done! ✅

---

## 📋 All Available One-Line Setups on Server

After deploying files to server:

```bash
cd /opt/server_setup

# Java only
./init_java.sh

# Tomcat only
./init_tomcat.sh

# SSL renewal only
./setup_ssl_renew.sh

# SSL full (certificates + renewal)
./setup_ssl_full.sh

# Or use interactive menu
./menu.sh
```

---

## 🎯 Complete Example

### Example 1: Deploy and Setup Java

```bash
# LOCAL: Deploy
cd /home/my_server_setup/Documents/my_server_setup/Development/server_setup
./deploy_remote.sh root@192.168.1.100

# SERVER: Install Java
ssh root@192.168.1.100
cd /opt/server_setup
./init_java.sh
```

### Example 2: Deploy and Setup Everything

```bash
# LOCAL: Deploy
./deploy_remote.sh root@192.168.1.100

# SERVER: Install everything
ssh root@192.168.1.100
cd /opt/server_setup
./menu.sh full
```

### Example 3: Deploy and Choose What to Install

```bash
# LOCAL: Deploy
./deploy_remote.sh root@192.168.1.100

# SERVER: Interactive menu
ssh root@192.168.1.100
cd /opt/server_setup
./menu.sh
# Then choose from menu
```

---

## 📝 Quick Commands Reference

### On Local Machine (Deploy)
```bash
./deploy_remote.sh user@server-ip
```

### On Server (After Deploy)
```bash
cd /opt/server_setup

./init_java.sh              # Java only
./init_tomcat.sh            # Tomcat only
./setup_ssl_renew.sh       # SSL renewal only
./setup_ssl_full.sh               # SSL full

./menu.sh             # Interactive menu
./menu.sh java        # Java directly
./menu.sh minimal     # Java + Tomcat
./menu.sh full        # Everything
```

---

## ✅ Checklist

After deploying to server:

- [ ] Files copied to server
- [ ] Located at `/opt/server_setup`
- [ ] Scripts are executable (`chmod +x *.sh`)
- [ ] jq is installed (`sudo apt-get install -y jq`)
- [ ] Ready to run setup

---

## 🔧 Common Issues

### Issue: Permission denied
```bash
# Solution
chmod +x *.sh
```

### Issue: jq not found
```bash
# Solution
sudo apt-get update
sudo apt-get install -y jq
```

### Issue: Files not found
```bash
# Check location
ls -la /opt/server_setup

# Or search for it
sudo find / -name "menu.sh" 2>/dev/null
```

---

## 💡 Pro Tips

1. **Use deploy_remote.sh** - Fastest way, does everything automatically
2. **Files go to /opt/server_setup** - Standard location
3. **Always chmod +x *.sh** after copying
4. **Install jq first** - Required for JSON configs
5. **Use ./menu.sh** for interactive menu

---

## Summary

### Deploy (Local Machine)
```bash
./deploy_remote.sh user@server-ip
```

### Setup Java (On Server)
```bash
cd /opt/server_setup
./init_java.sh
```

**That's it!** Super simple! 🎉
