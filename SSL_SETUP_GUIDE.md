# SSL Automation Setup Guide

## Overview
This guide explains how to easily configure SSL certificates for multiple servers with different domains. All paths and configurations are the same across servers - **only the domain changes**.

---

## Quick Start (3 Steps)

### 1. Edit Configuration File
Edit the domain in [ssl_config.env](ssl_config.env):
```bash
nano ssl_config.env
```

Change only this line:
```bash
DOMAIN="your-domain.example.com"
```

### 2. Verify Before Installation (Dry Run)
```bash
bash ssl_certbot_config.sh --dry-run
```

This shows you:
- What domain will be used
- What dependencies will be installed
- Where certificates will be stored
- Current certificate status (if exists)

### 3. Install SSL Certificate
```bash
bash ssl_certbot_config.sh
```

That's it! SSL certificate will be installed and auto-renewal configured automatically.

---

## File Structure

```
server_setup/
├── ssl_config.env                      # Configuration file (edit domain here)
├── ssl_certbot_config.sh               # SSL certificate installation
├── run_ssl_renew.sh                      # Auto-renewal setup
└── static/
    └── restart_tomcat_after_ssl.sh     # Certificate deployment hook
```

---

## Configuration File (ssl_config.env)

### What You Need to Change (Per Server)
```bash
# CHANGE THIS FOR EACH SERVER
DOMAIN="local.example.com"              # Your domain
EMAIL="admin@example.com"               # Let's Encrypt email
EMAIL_RECIPIENTS="admin@example.com"     # Notification recipients
```

### What Stays the Same (All Servers)
```bash
# STANDARD CONFIGURATION (DON'T CHANGE)
CERT_DIR="/opt/tomcat/latest/conf"       # Certificate location
CERT_OWNER="tomcat"                      # Owner
CERT_GROUP="tomcat"                      # Group
CERT_PERMISSIONS="640"                   # Permissions
SERVICES="tomcat"                        # Services to restart
```

### Optional: Python Server Support
If you have Python servers that need SSL:
```bash
ENABLE_PYTHON="true"
PYTHON_CERT_DIR="/opt/python"
PYTHON_SERVICES="drive_python.service"
```

---

## Usage Examples

### Example 1: Local Server
```bash
# Edit ssl_config.env
DOMAIN="local.example.com"

# Verify configuration
bash ssl_certbot_config.sh --dry-run

# Install
bash ssl_certbot_config.sh
```

### Example 2: Production Server
```bash
# Edit ssl_config.env
DOMAIN="production.example.com"

# Verify configuration
bash ssl_certbot_config.sh --dry-run

# Install
bash ssl_certbot_config.sh
```

### Example 3: Override Domain via Command Line
```bash
# Without editing config file
bash ssl_certbot_config.sh staging.example.com --dry-run
bash ssl_certbot_config.sh staging.example.com
```

---

## Using with main_setup.sh

### Step 1: Edit ssl_config.env
```bash
nano ssl_config.env
# Set DOMAIN="your-domain.example.com"
```

### Step 2: Enable SSL in main_setup.sh
```bash
nano main_setup.sh
```

Set these flags:
```bash
SSL=true              # Enable SSL certificate installation
SSL_RENEWAL=true      # Enable auto-renewal setup
```

### Step 3: Run main setup
```bash
bash main_setup.sh
```

---

## Certificate Management

### Check Certificate Status
```bash
sudo certbot certificates
```

### Test Certificate Renewal (Dry Run)
```bash
sudo certbot renew --dry-run
```

### Force Certificate Renewal
```bash
sudo certbot renew --force-renewal
```

### View Renewal Configuration
```bash
cat /etc/letsencrypt/renewal/your-domain.example.com.conf
```

### Check Deployment Hook
```bash
cat /usr/local/bin/restart_tomcat_after_ssl.sh
```

---

## Auto-Renewal Details

### Cron Schedule
Certificates are automatically checked for renewal **twice daily**:
- 2:00 AM
- 2:00 PM

### View Cron Job
```bash
sudo crontab -l | grep certbot
```

### Manual Trigger
```bash
sudo certbot renew --deploy-hook /usr/local/bin/restart_tomcat_after_ssl.sh
```

---

## What Happens During Renewal

1. **Certbot checks** if certificate needs renewal (< 30 days to expiry)
2. **If renewal needed:**
   - New certificate is obtained from Let's Encrypt
   - Deploy hook is triggered automatically
3. **Deploy hook runs** (`restart_tomcat_after_ssl.sh`):
   - Copies certificates to `/opt/tomcat/latest/conf`
   - Sets correct ownership and permissions
   - Restarts Tomcat service
   - Optionally deploys to Python services
   - Sends email notification
4. **Done** - service continues with new certificate

---

## Troubleshooting

### Certificate Not Generated
```bash
# Check if port 80 is available
sudo netstat -tlnp | grep :80

# Stop service using port 80 temporarily
sudo systemctl stop tomcat
bash ssl_certbot_config.sh
sudo systemctl start tomcat
```

### Deploy Hook Not Working
```bash
# Check if hook script exists
ls -la /usr/local/bin/restart_tomcat_after_ssl.sh

# Test hook manually
sudo /usr/local/bin/restart_tomcat_after_ssl.sh

# Check logs
sudo tail -f /var/log/ssl_deployment.log
```

### Certificate Expired
```bash
# Force renewal immediately
sudo certbot renew --force-renewal
```

### Wrong Domain in Certificate
```bash
# Update domain in ssl_config.env
nano ssl_config.env

# Delete old certificate
sudo certbot delete --cert-name old-domain.example.com

# Create new certificate
bash ssl_certbot_config.sh
```

---

## Multiple Servers Setup

### Server 1 (Local)
```bash
# On local server
cd /path/to/server_setup
nano ssl_config.env
# Set: DOMAIN="local.example.com"
bash ssl_certbot_config.sh
```

### Server 2 (Production)
```bash
# On production server
cd /path/to/server_setup
nano ssl_config.env
# Set: DOMAIN="production.example.com"
bash ssl_certbot_config.sh
```

### Server 3 (Staging)
```bash
# On staging server
cd /path/to/server_setup
nano ssl_config.env
# Set: DOMAIN="staging.example.com"
bash ssl_certbot_config.sh
```

**That's it!** All servers use the same configuration, just different domains.

---

## Email Notifications

Email notifications are sent when:
- Certificate is renewed successfully
- Certificate deployment completes
- Services are restarted

### Configure Email Recipients
Edit [ssl_config.env](ssl_config.env):
```bash
EMAIL_RECIPIENTS="admin@example.com engineer@example.com"
EMAIL_FROM="team@example.com"
```

---

## Logs

### SSL Deployment Log
```bash
sudo tail -f /var/log/ssl_deployment.log
```

### Certbot Log
```bash
sudo tail -f /var/log/letsencrypt/letsencrypt.log
```

### Cron Log (for scheduled renewals)
```bash
sudo grep CRON /var/log/syslog | grep certbot
```

---

## Best Practices

1. **Always run dry-run first** before actual installation
2. **One config file per server** - keep it simple
3. **Test renewal** after initial setup:
   ```bash
   sudo certbot renew --dry-run
   ```
4. **Monitor email notifications** to ensure renewals work
5. **Keep email recipients updated** in ssl_config.env
6. **Check certificates monthly** to ensure auto-renewal is working
7. **Document your domain** in ssl_config.env comments

---

## Security Notes

- Certificates are stored in `/etc/letsencrypt/live/` (root only)
- Deployed certificates have `640` permissions (owner and group only)
- Private keys are never sent via email
- Auto-renewal runs with minimal privileges
- Deploy hook only copies required files

---

## Support

For issues or questions:
1. Check [Troubleshooting](#troubleshooting) section
2. Review logs in `/var/log/ssl_deployment.log`
3. Test with `--dry-run` flag
4. Check Certbot documentation: https://certbot.eff.org/docs/

---

## Summary

**Old Way (Manual):**
- Edit multiple scripts for each server
- Hard-coded domain in restart_tomcat_after_ssl.sh
- Manual configuration of cron jobs
- No dry-run verification

**New Way (Automated):**
- ✅ Edit only `DOMAIN` in ssl_config.env
- ✅ Auto-detects domain from config or hostname
- ✅ Dry-run to verify before installation
- ✅ Automatic renewal setup
- ✅ Email notifications
- ✅ Logging for troubleshooting
- ✅ Works for unlimited servers

**Setup Time:** ~2 minutes per server 🚀
