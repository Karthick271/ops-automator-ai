# Utility Server SSL Setup Summary

## Server: utilitylocal.example.com

**Completed:** 2025-12-01

### Server Details
- **Domain:** utilitylocal.example.com
- **IP:** 1.2.3.4
- **App Type:** FastAPI with Uvicorn
- **Workers:** 4 Uvicorn processes
- **App Port:** 8000
- **SSL Port:** 443 (nginx)
- **User:** python
- **App Path:** /opt/python/utility
- **Service:** utility.service

---

## What Was Done

### 1. SSH Key Setup ✓
```bash
./add_ssh_key_to_utilitylocal.sh
```
- Added SSH key for passwordless access
- Tested connection successfully

### 2. nginx Installation & Configuration ✓
```bash
apt-get install nginx
```

**nginx config:** `/etc/nginx/sites-available/utility`
- HTTP (80) redirects to HTTPS (443)
- HTTPS (443) terminates SSL and proxies to port 8000
- Security headers configured (HSTS, X-Frame-Options, etc.)
- HTTP/2 enabled

### 3. Python Dependencies Fixed ✓

**Missing dependencies installed:**
- `werkzeug` - Flask utilities
- `flask` - Web framework components
- `texttoimage` - Text to image conversion
- `setuptools` - pkg_resources support
- `tiktoken` - OpenAI tokenizer
- `anthropic` (already installed)

**Installation:**
```bash
cd /opt/python/utility
.venv/bin/pip install werkzeug flask texttoimage setuptools tiktoken
```

### 4. Permission Issues Fixed ✓

**Problem:** App couldn't create log directory at `/home/my_server_setup`

**Solution:**
```bash
mkdir -p /home/my_server_setup
chown python:python /home/my_server_setup
```

### 5. SSL Auto-Renewal Configured ✓

**Renewal hook:** `/etc/letsencrypt/renewal-hooks/deploy/restart-services.sh`

```bash
#!/bin/bash
systemctl restart nginx
systemctl restart utility.service
logger "SSL certificate renewed for utilitylocal.example.com, services restarted"
```

**Tested successfully:**
```bash
certbot renew --dry-run
# Result: Congratulations, all simulated renewals succeeded
```

### 6. Service Restart ✓
```bash
systemctl restart utility.service
```

All workers started successfully with no errors.

---

## Current Status

### SSL Certificate
- ✓ **Valid until:** 2026-02-01 (62 days remaining)
- ✓ **Type:** ECDSA
- ✓ **Domain:** utilitylocal.example.com
- ✓ **Auto-renewal:** Enabled

### Services Running
```
nginx                   Active (running)
utility.service         Active (running) - 4 workers
```

### Ports
```
Port 80   → Redirect to 443 (nginx)
Port 443  → nginx (SSL termination) → Port 8000 (FastAPI)
Port 8000 → FastAPI/Uvicorn (4 workers)
```

### HTTPS Working ✓
```bash
$ curl https://utilitylocal.example.com
{"message":"Welcome to Utility API","version":"1.0.0","docs":"/docs","openapi":"/openapi.json","health":"/health"}
```

### API Endpoints Available
- `/` - Welcome message
- `/docs` - Swagger UI documentation
- `/openapi.json` - OpenAPI schema
- `/health` - Health check endpoint

---

## Verification Commands

### Check Services
```bash
ssh root@1.2.3.4 'systemctl status nginx'
ssh root@1.2.3.4 'systemctl status utility.service'
```

### Check Ports
```bash
ssh root@1.2.3.4 'ss -tlnp | grep -E "80|443|8000"'
```

### Test HTTPS
```bash
curl -I https://utilitylocal.example.com
curl https://utilitylocal.example.com
```

### View Logs
```bash
# nginx logs
ssh root@1.2.3.4 'tail -f /var/log/nginx/error.log'

# App logs
ssh root@1.2.3.4 'journalctl -u utility.service -f'
```

### Check SSL Certificate
```bash
ssh root@1.2.3.4 'certbot certificates'
ssh root@1.2.3.4 'certbot renew --dry-run'
```

---

## Issues Encountered & Solutions

### Issue 1: Missing Python Dependencies
**Symptom:** `ModuleNotFoundError: No module named 'werkzeug'`

**Solution:** Installed missing modules one by one as they appeared:
```bash
.venv/bin/pip install werkzeug
.venv/bin/pip install flask
.venv/bin/pip install texttoimage
.venv/bin/pip install setuptools
.venv/bin/pip install tiktoken
```

### Issue 2: Permission Denied on Log Directory
**Symptom:** `PermissionError: [Errno 13] Permission denied: '/home/my_server_setup'`

**Solution:** Created directory with proper ownership:
```bash
mkdir -p /home/my_server_setup
chown python:python /home/my_server_setup
```

### Issue 3: 502 Bad Gateway During Startup
**Symptom:** nginx returned 502 while app was starting

**Solution:** Waited for all workers to complete startup (takes ~10 seconds)

---

## Architecture

```
┌─────────────┐
│   Browser   │
└──────┬──────┘
       │ HTTPS (443)
       │
┌──────▼──────────────────────┐
│   nginx (SSL Termination)   │
│   - Port 443 (HTTPS)        │
│   - Port 80 → 443 redirect  │
│   - SSL certificates        │
│   - Security headers        │
└──────┬──────────────────────┘
       │ HTTP (8000)
       │
┌──────▼──────────────────────┐
│  FastAPI/Uvicorn            │
│  - Port 8000                │
│  - 4 worker processes       │
│  - User: python             │
│  - Virtual environment      │
└─────────────────────────────┘
```

---

## Files Created/Modified

### Created
- `/etc/nginx/sites-available/utility` - nginx config
- `/etc/nginx/sites-enabled/utility` - symlink
- `/etc/letsencrypt/renewal-hooks/deploy/restart-services.sh` - renewal hook
- `/home/my_server_setup/` - log directory
- `add_ssh_key_to_utilitylocal.sh` - SSH key script (gitignored)

### Modified
- Python venv packages (installed new dependencies)
- systemd service restarted

---

## Documentation Created

- **[FASTAPI_SSL_SETUP.md](FASTAPI_SSL_SETUP.md)** - Complete FastAPI SSL guide
- **[UTILITY_SERVER_SETUP.md](UTILITY_SERVER_SETUP.md)** - This file
- **[CLAUDE.md](CLAUDE.md)** - Updated with Python server info

---

## Next Steps (If Adding More Python Servers)

1. Follow [FASTAPI_SSL_SETUP.md](FASTAPI_SSL_SETUP.md)
2. Copy nginx config and adjust domain/app port
3. Ensure Python dependencies are installed
4. Create renewal hook with correct service name
5. Test thoroughly before going live

---

## Maintenance

### Regular Checks
- Monitor certificate expiry: `certbot certificates`
- Check app logs: `journalctl -u utility.service -n 50`
- Monitor nginx logs: `tail -f /var/log/nginx/error.log`
- Verify HTTPS working: `curl -I https://utilitylocal.example.com`

### When Certificate Renews
Auto-renewal will:
1. Renew certificate via certbot (automatic, runs twice daily)
2. Run deployment hook
3. Restart nginx
4. Restart utility.service
5. Log renewal to syslog

### If App Crashes
```bash
# Check logs
journalctl -u utility.service -n 100

# Restart service
systemctl restart utility.service

# Check for missing dependencies
journalctl -u utility.service | grep ModuleNotFoundError
```

---

## Contact

**Team:** team@example.com

For issues, see:
- [FASTAPI_SSL_SETUP.md](FASTAPI_SSL_SETUP.md) - Troubleshooting guide
- [CLAUDE.md](CLAUDE.md) - Master instructions
