# Complete Server Setup Workflow

**End-to-End Guide: From New Server to Fully Deployed**

---

## 🎯 Complete Workflow (DNS → SSH → Deploy)

### **Method 1: One Command for Everything** (Recommended)

```bash
./init_server.sh [hostname] [ip]
```

**Example:**
```bash
./init_server.sh staging 192.168.1.100
```

**What it does:**
1. ✅ Creates DNS record (staging.example.com)
2. ✅ Waits for DNS propagation
3. ✅ Adds SSH key to server
4. ✅ Optionally deploys software
5. ✅ Saves configuration files

**One command does EVERYTHING!**

---

### **Method 2: Step-by-Step Manual** (More Control)

#### Step 1: Create DNS Record

```bash
# Edit the hostname and IP in the script, then run:
./config_dns_do.sh
```

Or manually update these values in the script:
```bash
SUBDOMAIN="your-hostname"
IP_ADDRESS="your-server-ip"
```

#### Step 2: Add SSH Key

```bash
# Wait 5 minutes for DNS, then:
./add_ssh_key_to_[hostname].sh
```

#### Step 3: Deploy Software

```bash
./deploy_remote_wrapper.sh --install-all
```

#### Step 4: Verify

```bash
./verify_server.sh
```

---

## 📋 Workflow Patterns

### Pattern 1: Brand New Server

```bash
# You have: hostname, IP address, root password

# Run one command:
./init_server.sh myserver 10.0.0.50

# Prompts:
# - Proceed with setup? y
# - Enter server password: ****
# - Deploy software now? y

# Done! Server is fully configured.
```

---

### Pattern 2: Existing Server (Need DNS Only)

```bash
# Edit config_dns_do.sh
nano config_dns_do.sh
# Change: SUBDOMAIN="myhost"
#         IP_ADDRESS="10.0.0.50"

# Run:
./config_dns_do.sh
```

---

### Pattern 3: Existing Server with DNS (Need SSH + Deploy)

```bash
# 1. Add SSH key
./add_ssh_key_to_server.sh  # or create specific script

# 2. Deploy
./deploy_remote_wrapper.sh --install-all

# 3. Verify
./verify_server.sh
```

---

## 🔄 Complete Automation Flow

```
┌─────────────────────────────────────────┐
│ START: New Server                       │
│ Input: hostname, IP, password           │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ STEP 1: Create DNS Record               │
│ - API call to DigitalOcean              │
│ - Create A record                       │
│ - hostname.example.com → IP            │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ STEP 2: Wait for DNS Propagation        │
│ - Check with dig/nslookup               │
│ - Verify DNS resolves correctly         │
│ - Max wait: 30 seconds                  │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ STEP 3: Add SSH Key                     │
│ - Connect with password (one time)      │
│ - Add public key to authorized_keys     │
│ - Test passwordless login               │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ STEP 4: Deploy Software (Optional)      │
│ - Copy setup scripts                    │
│ - Install Java, MySQL, Tomcat           │
│ - Configure services                    │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ STEP 5: Verify & Save Config            │
│ - Test all services                     │
│ - Create credentials file               │
│ - Generate helper scripts               │
└────────────────┬────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────┐
│ DONE: Server Ready                      │
│ - DNS working                           │
│ - SSH configured                        │
│ - Software installed                    │
│ - Ready for use                         │
└─────────────────────────────────────────┘
```

---

## 🛠️ Available Scripts

### **Complete Automation**
| Script | What It Does | When to Use |
|--------|--------------|-------------|
| `init_server.sh` | DNS + SSH + Deploy | **New server from scratch** |
| `deploy_remote_wrapper.sh` | SSH + Deploy + Verify | **Server with DNS already** |

### **Individual Components**
| Script | What It Does |
|--------|--------------|
| `config_dns_do.sh` | Create/update DNS record |
| `add_ssh_key_to_*.sh` | Add SSH key to specific server |
| `verify_server.sh` | Check server status |
| `uninstall_all.sh` | Clean removal |

### **Helper Scripts**
| Script | What It Does |
|--------|--------------|
| `menu.sh` | Interactive menu |
| `check_config.sh` | Validate JSON config |

---

## 📝 Examples

### Example 1: Setup Development Server

```bash
./init_server.sh dev 37.27.197.56
```

**Output:**
```
==========================================
  New Server Setup: dev.example.com
==========================================

Configuration:
  Hostname: dev
  Full Domain: dev.example.com
  IP Address: 37.27.197.56

Proceed with setup? (y/n): y

[Step 1/5] Creating DNS record...
✓ DNS record created successfully

[Step 2/5] Waiting for DNS propagation...
✓ DNS is propagating! (37.27.197.56)

[Step 3/5] Adding SSH key to server...
Enter password: ****
✓ SSH key added
✓ SSH connection verified

[Step 4/5] Software deployment (optional)
Deploy software now? (y/n): y
✓ Software deployed

[Step 5/5] Saving server configuration...
✓ Configuration saved

==========================================
  Setup Complete!
==========================================

Server Details:
  Domain: dev.example.com
  IP: 37.27.197.56
  SSH: Configured

Files Created:
  .dev_server_credentials
  add_ssh_key_to_dev.sh

✓ All done! Server dev.example.com is ready to use.
```

---

### Example 2: Setup Staging Server (Without Software)

```bash
./init_server.sh staging 192.168.1.100
# When asked: Deploy software now? n
```

Then deploy later:
```bash
IP=192.168.1.100 ./deploy_remote_wrapper.sh --install-all
```

---

### Example 3: Just Create DNS

```bash
# Edit script first
nano config_dns_do.sh
# Change SUBDOMAIN and IP_ADDRESS

# Run
./config_dns_do.sh
```

---

## 🎯 Decision Tree

**Choose your starting point:**

```
Do you have a new server?
│
├─ Yes, brand new server
│  └─ Run: ./init_server.sh [hostname] [ip]
│
├─ Server exists, has DNS, no SSH key
│  └─ Run: ./add_ssh_key_to_[hostname].sh
│         ./deploy_remote_wrapper.sh --install-all
│
├─ Server exists, has SSH, need software
│  └─ Run: ./deploy_remote_wrapper.sh --install-all
│
├─ Just need DNS record
│  └─ Edit & run: ./config_dns_do.sh
│
└─ Everything setup, just verify
   └─ Run: ./verify_server.sh
```

---

## ✅ Checklist

### Before Starting
- [ ] Have server IP address
- [ ] Have root password
- [ ] Know desired hostname
- [ ] DigitalOcean API key is valid

### After Running init_server.sh
- [ ] DNS record created
- [ ] DNS resolves correctly
- [ ] SSH key added
- [ ] Can connect without password
- [ ] Software installed (if selected)
- [ ] Configuration files saved

### Verification
- [ ] `dig hostname.example.com` shows correct IP
- [ ] `ssh root@hostname.example.com` works without password
- [ ] `./verify_server.sh` shows all services running

---

## 🔧 Troubleshooting

### Problem: DNS not creating

**Check:**
```bash
# Test API key
curl -X GET -H "Authorization: Bearer YOUR_API_KEY" \
  "https://api.digitalocean.com/v2/domains/example.com/records"
```

**Solution:** Update API key in `config_dns_do.sh`

---

### Problem: SSH key won't add

**Check:**
```bash
# Can you connect with password?
ssh root@IP_ADDRESS
```

**Solution:** Ensure firewall allows SSH (port 22)

---

### Problem: Software deployment fails

**Check:**
```bash
# Is SSH working?
ssh root@IP_ADDRESS "echo OK"
```

**Solution:** Run `./verify_server.sh --detailed` to see errors

---

## 📚 Related Documentation

- **[START_HERE.md](START_HERE.md)** - Quick start guide
- **[AUTOMATION_GUIDE.md](AUTOMATION_GUIDE.md)** - Detailed automation docs
- **[SERVERS_SUMMARY.md](SERVERS_SUMMARY.md)** - Current servers overview
- **[README.md](README.md)** - Technical documentation

---

## 🚀 Quick Reference

```bash
# Complete new server setup
./init_server.sh [hostname] [ip]

# Just DNS
./config_dns_do.sh

# Just SSH
./add_ssh_key_to_[hostname].sh

# Just Deploy
./deploy_remote_wrapper.sh --install-all

# Verify
./verify_server.sh
```

---

**The complete workflow is now integrated! DNS → SSH → Deploy → Verify**

---

**Last Updated:** 2025-11-13
