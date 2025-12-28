# START HERE - Simplest Way to Use Server Setup

## 📦 Deploy to Server First (If Needed)

If you need to move this to your server:

```bash
# One command - deploys everything automatically
./deploy_remote.sh user@your-server-ip

# Then SSH and run
ssh user@your-server-ip
cd /opt/server_setup
./init_java.sh
```

See [SERVER_DEPLOYMENT_QUICK.md](SERVER_DEPLOYMENT_QUICK.md) for more details.

---

## 🚀 Super Simple - Just Run These Commands!

### Need Java Only?
```bash
./init_java.sh
```

### Need Tomcat Only?
```bash
./init_tomcat.sh
```

### Need SSL Renewal Only?
```bash
./setup_ssl_renew.sh
```

### Need SSL (Certificates + Renewal)?
```bash
./setup_ssl_full.sh
```

### Want to Choose From a Menu?
```bash
./menu.sh
```

That's it! **Really!**

The script will:
1. Show you what it's going to install
2. Ask you to confirm (y/n)
3. Install only what you need
4. Show you a summary when done

---

## 📋 More Options (If You Need Them)

### One-Line Commands for Common Tasks

```bash
./menu.sh ssl-renewal    # SSL renewal only
./menu.sh tomcat          # Tomcat only
./menu.sh ssl-full        # SSL certificates + renewal
./menu.sh mysql           # MySQL only
./menu.sh java            # Java only
./menu.sh monitoring      # Monitoring only
./menu.sh full            # Everything
./menu.sh web             # Web server setup
./menu.sh minimal         # Just Java + Tomcat
```

---

## ⚙️ Before First Use

1. **Install jq** (one-time only):
   ```bash
   sudo apt-get install jq
   ```

2. **Configure your domain** (edit `server_config.json`):
   ```json
   "ssl_config": {
     "domains": [
       {
         "name": "yourdomain.com",
         "email": "admin@yourdomain.com",
         "renewal_email_notifications": false
       }
     ]
   }
   ```

3. **Run your setup**:
   ```bash
   ./setup_ssl_renew.sh
   ```

---

## 📖 Documentation

- **[EASY_COMMANDS.md](EASY_COMMANDS.md)** - All the simple commands
- **[README.md](README.md)** - Main documentation
- **[SETUP_GUIDE.md](SETUP_GUIDE.md)** - Complete guide
- **[QUICK_REFERENCE.md](QUICK_REFERENCE.md)** - Quick reference

---

## 💡 Common Scenarios

### "I just installed a new server and need SSL renewal"
```bash
./setup_ssl_renew.sh
```

### "I need to reinstall Tomcat"
```bash
./init_tomcat.sh
```

### "I need to setup a complete new server"
```bash
./menu.sh full
```

### "I'm not sure what I need"
```bash
./menu.sh
# Then choose from the menu
```

---

## ❓ Need Help?

```bash
# Show available commands
./menu.sh --help

# Validate your config
./check_config.sh server_config.json

# Show all options
./auto_deploy.sh --help
```

---

## 🎯 Remember

**Most common tasks are just ONE command:**
- `./setup_ssl_renew.sh` - SSL renewal
- `./init_tomcat.sh` - Tomcat
- `./setup_ssl_full.sh` - SSL full
- `./menu.sh` - Interactive menu

**That's all you need to know to get started!**
