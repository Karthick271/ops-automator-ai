# SSL Automation - Quick Reference

## 🚀 Quick Setup (3 Commands)

```bash
# 1. Edit domain
nano ssl_config.env  # Change DOMAIN="your-domain.example.com"

# 2. Dry run (verify)
bash ssl_certbot_config.sh --dry-run

# 3. Install
bash ssl_certbot_config.sh
```

---

## 📝 Configuration File

**Location:** `ssl_config.env`

**Change per server:**
```bash
DOMAIN="local.example.com"        # ← CHANGE THIS
EMAIL="admin@example.com"
EMAIL_RECIPIENTS="admin@example.com"
```

**Standard (same for all servers):**
```bash
CERT_DIR="/opt/tomcat/latest/conf"
CERT_OWNER="tomcat"
SERVICES="tomcat"
```

---

## 🔧 Common Commands

### Setup
```bash
# Normal installation
bash ssl_certbot_config.sh

# With custom domain
bash ssl_certbot_config.sh mydomain.example.com

# Dry run (verify only)
bash ssl_certbot_config.sh --dry-run
```

### Certificate Management
```bash
# Check certificates
sudo certbot certificates

# Test renewal
sudo certbot renew --dry-run

# Force renewal
sudo certbot renew --force-renewal

# View expiry
sudo certbot certificates | grep -A5 "your-domain.example.com"
```

### Troubleshooting
```bash
# View deployment log
sudo tail -f /var/log/ssl_deployment.log

# View certbot log
sudo tail -f /var/log/letsencrypt/letsencrypt.log

# Check cron job
sudo crontab -l | grep certbot

# Test deploy hook
sudo /usr/local/bin/restart_tomcat_after_ssl.sh

# Check certificate files
ls -la /opt/tomcat/latest/conf/*.pem
```

---

## 📂 File Locations

| Item | Location |
|------|----------|
| Config file | `./ssl_config.env` |
| Certificates (Let's Encrypt) | `/etc/letsencrypt/live/DOMAIN/` |
| Deployed certificates | `/opt/tomcat/latest/conf/` |
| Deploy hook script | `/usr/local/bin/restart_tomcat_after_ssl.sh` |
| Renewal config | `/etc/letsencrypt/renewal/DOMAIN.conf` |
| Deployment log | `/var/log/ssl_deployment.log` |
| Certbot log | `/var/log/letsencrypt/letsencrypt.log` |

---

## ⚡ Using with main_setup.sh

```bash
# 1. Edit ssl_config.env
nano ssl_config.env  # Set your domain

# 2. Edit main_setup.sh
nano main_setup.sh
# Set: SSL=true
# Set: SSL_RENEWAL=true

# 3. Run
bash main_setup.sh
```

---

## 🔄 Auto-Renewal

**Schedule:** Twice daily (2:00 AM, 2:00 PM)
**Threshold:** 30 days before expiry
**Action:** Auto-renew + deploy + restart services + email notification

**Cron entry:**
```bash
0 2,14 * * * certbot renew --quiet --deploy-hook /usr/local/bin/restart_tomcat_after_ssl.sh
```

---

## 📧 Email Notifications

Sent automatically when:
- ✅ Certificate renewed
- ✅ Certificate deployed
- ✅ Services restarted

Configure in `ssl_config.env`:
```bash
EMAIL_RECIPIENTS="admin1@example.com admin2@example.com"
EMAIL_FROM="team@example.com"
```

---

## 🐍 Python Server Support

Enable in `ssl_config.env`:
```bash
ENABLE_PYTHON="true"
PYTHON_CERT_DIR="/opt/python"
PYTHON_SERVICES="drive_python.service"
```

Certificates will be deployed to both Tomcat and Python servers automatically.

---

## ⚠️ Common Issues

### Port 80 in use
```bash
sudo systemctl stop tomcat
bash ssl_certbot_config.sh
sudo systemctl start tomcat
```

### Certificate not deploying
```bash
# Check deploy hook
ls -la /usr/local/bin/restart_tomcat_after_ssl.sh

# Check renewal config
cat /etc/letsencrypt/renewal/DOMAIN.conf | grep deploy_hook
```

### Wrong domain
```bash
# Delete old certificate
sudo certbot delete --cert-name wrong-domain.example.com

# Create new one
bash ssl_certbot_config.sh correct-domain.example.com
```

---

## 📊 Verification Checklist

After setup, verify:

- [ ] Certificate created: `sudo certbot certificates`
- [ ] Deploy hook installed: `ls /usr/local/bin/restart_tomcat_after_ssl.sh`
- [ ] Cron job configured: `sudo crontab -l | grep certbot`
- [ ] Renewal config has deploy_hook: `cat /etc/letsencrypt/renewal/DOMAIN.conf`
- [ ] Certificates deployed: `ls /opt/tomcat/latest/conf/*.pem`
- [ ] Tomcat using certificate: Check HTTPS access
- [ ] Test renewal: `sudo certbot renew --dry-run`

---

## 💡 Pro Tips

1. **Always dry-run first**: `bash ssl_certbot_config.sh --dry-run`
2. **Test renewal after setup**: `sudo certbot renew --dry-run`
3. **Monitor first renewal**: Check logs and email notification
4. **Document your domain**: Add comment in ssl_config.env
5. **Keep recipients updated**: Update EMAIL_RECIPIENTS in ssl_config.env

---

## 🎯 Multiple Servers

Same process for all servers, just change domain:

**Server 1 (Local):**
```bash
DOMAIN="local.example.com"
bash ssl_certbot_config.sh
```

**Server 2 (Production):**
```bash
DOMAIN="production.example.com"
bash ssl_certbot_config.sh
```

**Server 3 (Staging):**
```bash
DOMAIN="staging.example.com"
bash ssl_certbot_config.sh
```

All other configs are identical! 🎉

---

## 📞 Need Help?

1. Check logs: `/var/log/ssl_deployment.log`
2. Run dry-run: `bash ssl_certbot_config.sh --dry-run`
3. Test renewal: `sudo certbot renew --dry-run`
4. Read full guide: [SSL_SETUP_GUIDE.md](SSL_SETUP_GUIDE.md)
