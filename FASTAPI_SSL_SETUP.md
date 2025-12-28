# FastAPI SSL Setup Guide

## Overview

This guide covers SSL setup for Python FastAPI applications using nginx as a reverse proxy. This setup is used for Python utility servers.

**Architecture:**
```
Browser (HTTPS:443) → nginx (SSL termination) → FastAPI/Uvicorn (HTTP:8000)
```

**Why nginx is needed:**
- SSL/TLS termination (handles HTTPS)
- Reverse proxy to Python app
- Better performance for static files
- HTTP/2 support
- Automatic HTTP→HTTPS redirect
- Production-grade security headers

---

## Quick Setup Script

For utilitylocal.example.com (or similar Python servers):

```bash
# 1. Add SSH key first (if not already done)
./add_ssh_key_to_utilitylocal.sh

# 2. Setup SSL (certificate should already exist)
# Manual steps below, or create automated script
```

---

## Manual Setup Steps

### Prerequisites

1. **SSL Certificate exists** (obtained via certbot)
2. **FastAPI app running** on port 8000 as systemd service
3. **SSH access** configured
4. **Python dependencies** installed

### Step 1: Install nginx

```bash
ssh root@<server> 'apt-get update && apt-get install -y nginx'
```

### Step 2: Configure nginx as Reverse Proxy

Create nginx config:

```bash
ssh root@<server> 'cat > /etc/nginx/sites-available/utility << '\''EOF'\''
server {
    listen 80;
    server_name <domain>;

    # Redirect HTTP to HTTPS
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name <domain>;

    # SSL Certificate paths
    ssl_certificate /etc/letsencrypt/live/<domain>/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/<domain>/privkey.pem;

    # SSL Configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    # Security Headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;

    # Reverse Proxy to FastAPI
    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # WebSocket support (if needed)
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";

        # Timeouts
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }
}
EOF'
```

### Step 3: Enable Site and Test Config

```bash
# Create symlink to enable site
ssh root@<server> 'ln -sf /etc/nginx/sites-available/utility /etc/nginx/sites-enabled/'

# Remove default site (optional)
ssh root@<server> 'rm -f /etc/nginx/sites-enabled/default'

# Test nginx configuration
ssh root@<server> 'nginx -t'

# Restart nginx
ssh root@<server> 'systemctl restart nginx'
```

### Step 4: Configure SSL Auto-Renewal Hook

Create deployment hook to restart services after SSL renewal:

```bash
ssh root@<server> 'cat > /etc/letsencrypt/renewal-hooks/deploy/restart-services.sh << '\''EOF'\''
#!/bin/bash
# Restart services after SSL renewal
systemctl restart nginx
systemctl restart utility.service
logger "SSL certificate renewed for $(hostname), services restarted"
EOF'

# Make executable
ssh root@<server> 'chmod +x /etc/letsencrypt/renewal-hooks/deploy/restart-services.sh'
```

### Step 5: Test SSL Renewal

```bash
# Dry run test
ssh root@<server> 'certbot renew --dry-run'

# Check certificate details
ssh root@<server> 'certbot certificates'
```

### Step 6: Verify HTTPS Access

```bash
# Test from local machine
curl -I https://<domain>

# Should return: HTTP/2 200 (or 405 if HEAD not allowed on root)
```

---

## FastAPI Application Setup

### Service Configuration

The Python app should run as a systemd service:

**Location:** `/etc/systemd/system/utility.service`

```ini
[Unit]
Description=FastAPI Utility - PAA Scraper Service
After=network.target

[Service]
Type=notify
User=python
Group=python
WorkingDirectory=/opt/python/utility
Environment="PATH=/opt/python/utility/.venv/bin"
ExecStart=/opt/python/utility/.venv/bin/uvicorn app:app --host 0.0.0.0 --port 8000 --workers 4
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

### Managing the Service

```bash
# Start service
ssh root@<server> 'systemctl start utility.service'

# Stop service
ssh root@<server> 'systemctl stop utility.service'

# Restart service
ssh root@<server> 'systemctl restart utility.service'

# Check status
ssh root@<server> 'systemctl status utility.service'

# View logs
ssh root@<server> 'journalctl -u utility.service -n 50 --no-pager'

# Follow logs
ssh root@<server> 'journalctl -u utility.service -f'
```

---

## Troubleshooting

### Issue 1: 502 Bad Gateway

**Symptoms:** nginx returns 502 when accessing HTTPS

**Causes:**
1. Python app not running
2. Python app crashed on startup
3. Port 8000 not listening

**Solution:**
```bash
# Check if Python app is running
ssh root@<server> 'systemctl status utility.service'

# Check if port 8000 is listening
ssh root@<server> 'ss -tlnp | grep 8000'

# Check app logs for errors
ssh root@<server> 'journalctl -u utility.service -n 50 --no-pager'

# Restart app
ssh root@<server> 'systemctl restart utility.service'
```

### Issue 2: Missing Python Dependencies

**Symptoms:** App crashes with `ModuleNotFoundError`

**Solution:**
```bash
# Install missing module
ssh root@<server> 'cd /opt/python/utility && .venv/bin/pip install <module_name>'

# Or install all requirements
ssh root@<server> 'cd /opt/python/utility && .venv/bin/pip install -r requirements.txt'

# Restart service
ssh root@<server> 'systemctl restart utility.service'
```

**Common missing dependencies:**
- `werkzeug` - Flask utilities
- `flask` - Web framework components
- `texttoimage` - Text to image conversion
- `setuptools` - Python packaging tools
- `tiktoken` - OpenAI tokenizer
- `anthropic` - Anthropic API client

### Issue 3: Permission Denied Errors

**Symptoms:** `PermissionError: [Errno 13] Permission denied: /home/my_server_setup`

**Cause:** App trying to create log directories without permissions

**Solution:**
```bash
# Create log directory with proper ownership
ssh root@<server> 'mkdir -p /home/my_server_setup && chown python:python /home/my_server_setup'

# Restart service
ssh root@<server> 'systemctl restart utility.service'
```

### Issue 4: nginx Configuration Errors

**Symptoms:** `nginx -t` shows errors

**Solution:**
```bash
# Check configuration
ssh root@<server> 'nginx -t'

# View error details
ssh root@<server> 'tail -50 /var/log/nginx/error.log'

# Fix syntax errors in config file
ssh root@<server> 'nano /etc/nginx/sites-available/utility'

# Test again
ssh root@<server> 'nginx -t'
```

### Issue 5: SSL Certificate Errors

**Symptoms:** Certificate not found or permission denied

**Solution:**
```bash
# Verify certificate exists
ssh root@<server> 'certbot certificates'

# Check certificate file permissions
ssh root@<server> 'ls -la /etc/letsencrypt/live/<domain>/'

# Ensure nginx can read certificates
ssh root@<server> 'chmod 755 /etc/letsencrypt/live /etc/letsencrypt/archive'
```

---

## Verification Commands

```bash
# 1. Check nginx status
ssh root@<server> 'systemctl status nginx'

# 2. Check Python app status
ssh root@<server> 'systemctl status utility.service'

# 3. Check listening ports
ssh root@<server> 'ss -tlnp | grep -E "80|443|8000"'

# 4. Test HTTPS externally
curl -I https://<domain>

# 5. Test HTTP redirect
curl -I http://<domain>

# 6. Check SSL certificate
curl -vI https://<domain> 2>&1 | grep -E "SSL|TLS|certificate"

# 7. View nginx logs
ssh root@<server> 'tail -50 /var/log/nginx/error.log'
ssh root@<server> 'tail -50 /var/log/nginx/access.log'

# 8. View app logs
ssh root@<server> 'journalctl -u utility.service -n 50 --no-pager'
```

---

## Example: utilitylocal.example.com

### Server Details
- **Domain:** utilitylocal.example.com
- **IP:** 1.2.3.4
- **App:** FastAPI with Uvicorn (4 workers)
- **Port:** 8000
- **User:** python
- **App Path:** /opt/python/utility

### Setup Commands Used

```bash
# 1. Added SSH key
./add_ssh_key_to_utilitylocal.sh

# 2. Installed nginx
ssh root@1.2.3.4 'apt-get update && apt-get install -y nginx'

# 3. Configured nginx site
# (See Step 2 above for config)

# 4. Enabled site
ssh root@1.2.3.4 'ln -sf /etc/nginx/sites-available/utility /etc/nginx/sites-enabled/'
ssh root@1.2.3.4 'nginx -t && systemctl restart nginx'

# 5. Fixed Python dependencies
ssh root@1.2.3.4 'cd /opt/python/utility && .venv/bin/pip install werkzeug flask texttoimage setuptools tiktoken'

# 6. Fixed permissions
ssh root@1.2.3.4 'mkdir -p /home/my_server_setup && chown python:python /home/my_server_setup'

# 7. Configured renewal hook
ssh root@1.2.3.4 'cat > /etc/letsencrypt/renewal-hooks/deploy/restart-services.sh << EOF
#!/bin/bash
systemctl restart nginx
systemctl restart utility.service
logger "SSL certificate renewed for utilitylocal.example.com, services restarted"
EOF'
ssh root@1.2.3.4 'chmod +x /etc/letsencrypt/renewal-hooks/deploy/restart-services.sh'

# 8. Tested renewal
ssh root@1.2.3.4 'certbot renew --dry-run'

# 9. Verified HTTPS
curl -I https://utilitylocal.example.com
# Result: HTTP/2 405 (app working, HEAD method not allowed on root)

curl https://utilitylocal.example.com
# Result: {"message":"Welcome to Utility API","version":"1.0.0"}
```

### Current Status
- ✓ SSL Certificate: Valid until 2026-02-01 (62 days)
- ✓ nginx: Running, reverse proxy configured
- ✓ Python App: Running with 4 workers
- ✓ HTTPS: Working on port 443
- ✓ Auto-renewal: Configured with service restart hook

---

## Differences from Tomcat Setup

| Feature | Tomcat (Java) | FastAPI (Python) |
|---------|---------------|------------------|
| **SSL Handling** | Tomcat directly (port 8443) | nginx reverse proxy (port 443) |
| **Port Forwarding** | iptables (443→8443) | nginx handles 443 directly |
| **Configuration** | server.xml | nginx config |
| **Certificate Path** | /etc/letsencrypt/archive/ | /etc/letsencrypt/live/ |
| **Service Name** | tomcat | utility.service |
| **Log Location** | /opt/tomcat/latest/logs/ | journalctl -u utility.service |
| **User** | tomcat | python |
| **Restart Hook** | systemctl restart tomcat | systemctl restart nginx + utility.service |

---

## Best Practices

### 1. Always Use nginx for Python Apps
- Don't expose Uvicorn/Gunicorn directly to internet
- nginx provides SSL termination, security headers, rate limiting
- Better performance and security

### 2. Install Dependencies Properly
- Use virtual environment (venv)
- Install from requirements.txt when possible
- Test app startup before configuring nginx

### 3. Configure Service Auto-Restart
- Use `Restart=always` in systemd service
- Set `RestartSec=10` to avoid rapid restart loops

### 4. Set Up Logging
- Ensure log directories exist with proper permissions
- Configure log rotation
- Monitor logs regularly

### 5. Test Renewal Before Expiry
- Run `certbot renew --dry-run` monthly
- Verify renewal hook restarts services correctly
- Check certificate expiry: `certbot certificates`

### 6. Security Headers
- Enable HSTS (Strict-Transport-Security)
- Set X-Frame-Options, X-Content-Type-Options
- Configure rate limiting if needed

### 7. Backup Configuration
```bash
# Backup nginx config before changes
cp /etc/nginx/sites-available/utility /etc/nginx/sites-available/utility.backup-$(date +%Y%m%d-%H%M%S)

# Backup systemd service
cp /etc/systemd/system/utility.service /etc/systemd/system/utility.service.backup-$(date +%Y%m%d-%H%M%S)
```

---

## Quick Reference

### nginx Commands
```bash
# Test config
nginx -t

# Reload config (no downtime)
systemctl reload nginx

# Restart nginx
systemctl restart nginx

# Check status
systemctl status nginx

# View error log
tail -f /var/log/nginx/error.log
```

### Python Service Commands
```bash
# Restart app
systemctl restart utility.service

# Check status
systemctl status utility.service

# View logs
journalctl -u utility.service -f

# Check port
ss -tlnp | grep 8000
```

### SSL Commands
```bash
# List certificates
certbot certificates

# Test renewal
certbot renew --dry-run

# Manual renewal (rare)
certbot renew

# Force renewal (rare)
certbot renew --force-renewal
```

---

## Contact

**Team Email:** team@example.com

For issues, check:
1. [CLAUDE.md](CLAUDE.md) - Master instructions
2. [PYTHON_SETUP_MANUAL.md](PYTHON_SETUP_MANUAL.md) - Python app setup
3. [SSL_WORKFLOW.md](SSL_WORKFLOW.md) - General SSL workflow
