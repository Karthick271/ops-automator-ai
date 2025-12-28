# DNS Setup Guide - dev.example.com

**Quick Manual Setup via DigitalOcean Dashboard**

---

## Option 1: DigitalOcean Dashboard (Easiest)

### Step 1: Login to DigitalOcean

Go to: https://cloud.digitalocean.com/

### Step 2: Navigate to Networking

1. Click on **"Networking"** in the left sidebar
2. Click on **"Domains"**
3. Find and click on **"example.com"**

### Step 3: Add DNS Record

Click **"Add Record"** and enter:

```
Type: A
Hostname: dev
Will Direct To: 37.27.197.56
TTL: 3600 (or default)
```

Click **"Create Record"**

### Step 4: Verify

Wait 5-10 minutes, then test:

```bash
dig dev.example.com
nslookup dev.example.com
ping dev.example.com
```

---

## Option 2: Get New API Token

If you want to use the automated script:

### Step 1: Create API Token

1. Go to: https://cloud.digitalocean.com/account/api/tokens
2. Click **"Generate New Token"**
3. Name: `dns-automation`
4. Scopes: Enable **Read** and **Write** (both checkboxes)
5. Copy the token (you'll only see it once!)

### Step 2: Update Script

Edit the script with the new token:

```bash
nano config_dns_do.sh
# Update the DO_API_KEY line with your new token
```

### Step 3: Run Script

```bash
./config_dns_do.sh
```

---

## Current DNS Records Needed

| Hostname | Type | Points To | Purpose |
|----------|------|-----------|---------|
| dev | A | 37.27.197.56 | Development server |
| drivelocal | A | 1.2.3.4 | Drive local server |
| sign | A | 159.89.48.22 | Sign server |

---

## After DNS is Created

Once DNS is working, proceed with:

```bash
# 1. Add SSH key
./add_ssh_key_to_dev.sh

# 2. Deploy software
./deploy_remote_wrapper.sh --install-all

# 3. Verify
./verify_server.sh
```

---

## Troubleshooting

### Problem: API Unauthorized Error

**Causes:**
- Token is invalid
- Token doesn't have Write permission
- Token was revoked

**Solution:**
- Create a new API token with Read + Write permissions
- Or use the manual dashboard method above

### Problem: DNS Not Propagating

**Wait Time:** DNS can take 5-30 minutes to propagate globally

**Check Propagation:**
```bash
# Check DigitalOcean DNS
dig @ns1.digitalocean.com dev.example.com

# Check Google DNS
dig @8.8.8.8 dev.example.com

# Check multiple locations
https://dnschecker.org/#A/dev.example.com
```

---

## Quick Reference

```bash
# Create DNS (manual method recommended)
# Go to: https://cloud.digitalocean.com/networking/domains/example.com
# Add: dev → 37.27.197.56

# Verify DNS
dig dev.example.com
nslookup dev.example.com

# Once DNS works
./add_ssh_key_to_dev.sh
./deploy_remote_wrapper.sh --install-all
```

---

**Recommended:** Use the DigitalOcean dashboard method - it's faster and more reliable!
